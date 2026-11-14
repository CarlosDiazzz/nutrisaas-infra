# Respaldos y restauración (HU-33)

La base de datos guarda información de salud de pacientes. Perderla, o que un respaldo caiga en manos ajenas, son los dos riesgos que esto cubre: los respaldos se **cifran antes de salir de la base** y se guardan en **dos lugares**.

## 1. Qué, cuándo, dónde y cuánto tiempo

| | |
|---|---|
| **Qué** | Toda la base PostgreSQL (`pg_dump -Fc`: esquema, datos y el historial de Flyway). No se respaldan el `.env.prod` ni los certificados de Caddy (se regeneran). |
| **Cuándo** | Todos los días a las **03:00, hora de México** (`HORA_RESPALDO`). |
| **Cifrado** | [`age`](https://age-encryption.org) con una **llave pública**. El texto sin cifrar nunca toca el disco: `pg_dump \| age`. |
| **Dónde** | 1) Volumen Docker `respaldos` del servidor. 2) Destino externo con `rclone`: **Backblaze B2** (bucket privado, plan gratuito de 10 GB). |
| **Cuánto tiempo** | **7 diarios + 4 semanales + 6 mensuales**: se conserva el respaldo más reciente de cada uno de los últimos 7 días, 4 semanas y 6 meses que tengan respaldo (≈ 11 a 17 archivos). Se aplica igual en local y en B2. |
| **Archivos** | `nutrisaas-AAAAMMDD-HHMMSS.dump.age` + `.dump.age.sha256` (suma de verificación) + `.manifiesto.txt` (versión de Flyway y número de filas por tabla, **sin datos de pacientes**). |
| **Monitoreo** | Con `RESPALDO_PING_URL` (tipo healthchecks.io) se avisa en cada respaldo (`/start`, éxito, `/fail`). Si **no llega** el aviso diario, el servicio de monitoreo alerta: así se detecta incluso que el contenedor haya muerto. |
| **Fallos** | `respaldar.sh` termina con código ≠ 0 si falla `pg_dump`, el cifrado, la subida o la verificación de la copia externa, y no deja un archivo "bueno" a medias. Un respaldo vacío o sospechosamente pequeño se rechaza. |

Los archivos del repositorio: `respaldo/` (`Dockerfile`, `respaldar.sh`, `rotar.sh`, `restaurar.sh`, `restaurar-interno.sh`, `planificador.sh`, `probar-rotacion.sh`).

## 2. La llave privada

- Se genera **una sola vez, en el equipo de una persona del equipo (no en el servidor)**:

  ```bash
  age-keygen -o nutrisaas-respaldos.txt     # imprime: Public key: age1...
  ```
- La línea `age1…` (pública) va en `AGE_LLAVE_PUBLICA` del `.env.prod`. Es seguro que esté en el servidor: solo permite **cifrar**.
- El archivo con la llave **privada** (`AGE-SECRET-KEY-…`) se guarda **en el gestor de contraseñas del equipo**, compartido por al menos **dos personas**, y se borra del equipo donde se generó. **Nunca** va al servidor, a Git, a un chat ni al correo.
- **Si se pierde la llave privada, todos los respaldos son ilegibles para siempre** (no existe forma de recuperarlos). Si se roba la llave **y** el bucket, quien la tenga puede leer los respaldos: hay que rotar (sección 6).

## 3. Puesta en marcha (una vez, en el servidor)

1. **Backblaze B2**: crear la cuenta (plan gratuito), un bucket **privado** (`nutrisaas-respaldos`) y una **clave de aplicación limitada a ese bucket** (lectura, escritura y borrado). No usar la clave maestra.
2. En `.env.prod` (ver `.env.prod.example`): `RESPALDO_TAG`, `AGE_LLAVE_PUBLICA`, `RESPALDO_DESTINO=b2:nutrisaas-respaldos/produccion`, `B2_KEY_ID`, `B2_APPLICATION_KEY` y, opcional, `RESPALDO_PING_URL`.
3. `docker compose --env-file .env.prod -f docker-compose.prod.yml up -d` levanta el servicio `respaldo`. Revisar `docker compose logs respaldo`: debe decir `Próximo respaldo: … 03:00 CST`.
4. **Primer respaldo manual y prueba de restauración** (no se confía en un respaldo que no se ha restaurado):

   ```bash
   docker compose --env-file .env.prod -f docker-compose.prod.yml exec respaldo respaldar.sh
   ```

   y luego la sección 4, modo de verificación.

## 4. Restaurar paso a paso

`respaldo/restaurar.sh` necesita Docker y la imagen `nutrisaas-respaldo` (la misma que corre en producción). La llave privada se pasa **solo en ese momento**, por archivo o por la entrada estándar, y vive únicamente en memoria (`/dev/shm`) mientras dura el proceso.

### 4.1 Verificar un respaldo sin tocar nada (recomendado cada mes)

```bash
# 1. Bajar el respaldo (y su .sha256 y .manifiesto.txt) a una carpeta: del servidor o de B2
rclone copy b2:nutrisaas-respaldos/produccion ./bajados --include "nutrisaas-20261111-*"
# 2. Sacar la llave privada del gestor de contraseñas a un archivo temporal (o pegarla por la entrada estándar)
# 3. Restaurar en un PostgreSQL TEMPORAL y verificar
IMAGEN_RESPALDO=ghcr.io/carlosdiazzz/nutrisaas-respaldo:v1.0.0 \
  ./respaldo/restaurar.sh bajados/nutrisaas-20261111-030000.dump.age --llave /ruta/llave-temporal.txt
# 4. Borrar el archivo temporal de la llave
shred -u /ruta/llave-temporal.txt
```

Qué verifica: la suma SHA-256 del archivo; que se pueda descifrar con la llave; que `pg_restore` termine sin errores; que Flyway no tenga migraciones fallidas; que no haya llaves foráneas sin validar; y que **el número de filas de cada tabla coincida con el manifiesto** del respaldo. El contenedor temporal no tiene puertos ni salida a internet, y se borra al terminar (`--conservar` lo deja para inspeccionarlo).

### 4.2 Recuperarse de una pérdida de datos (restaurar sobre producción)

1. Decidir **a qué respaldo** volver (normalmente el último). Se pierden los cambios posteriores a él.
2. Detener el backend para que nadie escriba: `docker compose --env-file .env.prod -f docker-compose.prod.yml stop backend respaldo`.
3. Si el volumen de la base se perdió o está dañado: `docker compose … rm -sf db`, `docker volume rm nutrisaas_nutrisaas_db_data` y `docker compose … up -d db` (la base nueva queda vacía).
4. Restaurar (pedirá escribir `RESTAURAR`):

   ```bash
   ./respaldo/restaurar.sh nutrisaas-AAAAMMDD-HHMMSS.dump.age --llave /ruta/llave-temporal.txt --sobre-produccion
   ```
5. Arrancar: `docker compose … up -d backend respaldo`. Comprobar `https://DOMINIO/api/actuator/health` y entrar con una cuenta.
6. Borrar la llave temporal con `shred -u` y anotar el incidente.

Servidor completamente perdido: nueva máquina → Docker → `.env.prod` desde el gestor de contraseñas → `up -d db` → paso 4 con el respaldo bajado de B2 → resto del `up -d`.

## 5. Simulacro de restauración (local, 2026-11-11)

Hecho en el ensayo local de producción (`produccion/docker-compose.prod.yml` + `docker-compose.ensayo.yml`), con la base de demostración: **686 pacientes, 15 usuarios, 8 suscripciones, 32 tablas**.

| Paso | Resultado |
|---|---|
| Datos de demostración | Ana López (id 15) con sus planes (`PlAnita`, `Plan de demostración`) y los periodos de suscripción del consultorio 15 (prueba + dos periodos pagados). |
| `respaldar.sh` | **2 s**, 138 KB cifrados; copia local y externa idénticas (`rclone check`). |
| Verificación con llave **equivocada** | Falla (código 4): `no identity matched any of the recipients`. |
| Verificación con el archivo **alterado** | Falla (código 3) por la suma de verificación. |
| Verificación con la llave correcta | **5 s** en un PostgreSQL temporal; los conteos de las 32 tablas coinciden con el manifiesto. |
| **Siniestro**: se borra el volumen de la base | `docker volume rm nutrisaas_nutrisaas_db_data` |
| Restauración sobre la base nueva y vacía | **2 s** de restauración y verificación. |
| Comparación antes/después | Idéntico: Ana, sus planes, los 8 periodos de suscripción y los totales; las secuencias continúan (el siguiente id no choca). |
| Aplicación | Backend sano 17 s después; login real del nutriólogo demo por HTTPS: 200; `/api/actuator/health`: UP. |
| **Tiempo total desde el volumen borrado hasta la app funcionando** | **30 s** (11 s base nueva lista + 2 s restauración + 17 s arranque del backend). |

Otras pruebas hechas:

- **Backblaze B2 real (2026-11-14)**: con un bucket privado y una clave limitada a ese bucket, `respaldar.sh` cifró con la llave pública definitiva y subió los 3 archivos (138 KB, 6 s); `rclone check` coincidió y la limpieza dejó el bucket vacío. La restauración desde B2 con la llave privada real queda como primer ejercicio mensual (sección 4.1).
- **Rotación** con fechas simuladas (`docker run --rm --entrypoint probar-rotacion.sh nutrisaas-respaldo:local`): 400 días de respaldos diarios se reducen a 14 archivos; los 7 más recientes siempre están; ≥ 6 meses distintos; dos respaldos el mismo día conservan el más reciente; nunca propone borrar archivos ajenos.
- **Monitoreo**: éxito → `/start` y `/`; fallo → `/start` y `/fail`, con código de salida 1.
- **Planificador**: programado un minuto adelante, ejecutó a las 12:49:00 en punto.
- **Defecto encontrado y corregido durante el simulacro**: con una contraseña incorrecta, la primera versión de `respaldar.sh` terminaba con éxito dejando un archivo vacío de 200 bytes (el fallo de `pg_dump` dentro de la tubería se perdía). Ahora el script usa `pipefail`, consulta la base y construye el manifiesto **antes** de volcar, y rechaza respaldos menores de 2 KB.

## 6. RPO, RTO y límites

- **RPO (cuántos datos se pueden perder): hasta 24 horas** (un respaldo diario a las 03:00). Si el negocio lo exige menor, se puede ejecutar `respaldar.sh` más seguido (basta cambiar `HORA_RESPALDO` por un cron externo); no está hecho porque la historia pide un respaldo diario.
- **RTO (cuánto tarda volver a operar): 30 s medidos** con la base de demostración (cientos de pacientes). Con datos reales la restauración crece de forma casi lineal con el tamaño del respaldo. Para la planeación se debe contar además el tiempo humano: conseguir la llave privada y, si el servidor se perdió, crear uno nuevo (**estimación: menos de 2 horas**, sin medir).
- **Límites conocidos**: no hay recuperación a un punto en el tiempo (PITR) ni replicación; entre respaldos se pierden cambios. Los respaldos locales y B2 comparten la misma llave: si se pierde, se pierden ambos.
- **Rotar la llave** (sospecha de robo o salida de una persona con acceso): generar una nueva con `age-keygen`, cambiar `AGE_LLAVE_PUBLICA`, reiniciar el servicio `respaldo`, hacer un respaldo y comprobar que se restaura con la llave nueva. Los respaldos viejos siguen necesitando la llave vieja: guardarla hasta que caduquen por rotación.
- **Recomendado**: restaurar en modo de verificación una vez al mes y tras cada cambio de versión mayor de PostgreSQL (la imagen de respaldo usa `pg_dump` 18, igual que la base).
