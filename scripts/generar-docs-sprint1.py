"""Genera docs/sprint-1/{codificacion,pruebas-automatizadas}.md a partir del código real."""
import re, sys, pathlib

RAIZ = pathlib.Path('/home/charlitosog/Documentos/nutrisaas')
BACK = RAIZ / 'nutrisaas-backend'
WEB = RAIZ / 'nutrisaas-web'
SALIDA = RAIZ / 'nutrisaas-infra' / 'docs' / 'sprint-1'


def metodo(ruta, firma, antes=0):
    """Devuelve (texto, línea_inicial, línea_final) del método cuya firma contiene `firma`, con llaves balanceadas."""
    lineas = (BACK / ruta).read_text().split('\n')
    inicio = next(i for i, l in enumerate(lineas) if firma in l)
    # Incluye las anotaciones y comentarios inmediatamente anteriores.
    i0 = inicio
    while i0 - 1 >= 0 and (lineas[i0 - 1].strip().startswith(('@', '//', '/**', '*', '*/'))):
        i0 -= 1
    prof, fin = 0, inicio
    abierto = False
    for j in range(inicio, len(lineas)):
        prof += lineas[j].count('{') - lineas[j].count('}')
        if '{' in lineas[j]:
            abierto = True
        if abierto and prof == 0:
            fin = j
            break
    return '\n'.join(lineas[i0:fin + 1]), i0 + 1, fin + 1


def bloque(ruta, firma):
    texto, a, b = metodo(ruta, firma)
    return f"`{ruta}` (líneas {a}–{b}):\n\n```java\n{texto}\n```\n"


def archivo_entero(ruta, maximo=None):
    texto = (BACK / ruta).read_text()
    return f"`{ruta}`:\n\n```java\n{texto.strip()}\n```\n"


FRAGMENTOS = [
    ("Registro transaccional (HU-05)",
     "Crear el consultorio, la cuenta y el nutriólogo responsable es una sola transacción: si algo falla (por ejemplo, el correo ya existe), no queda nada a medias. "
     "El correo repetido se detecta antes de crear el consultorio.",
     [bloque('src/main/java/mx/nutrisaas/auth/service/impl/AuthServiceImpl.java', 'public ResultadoSesion registrar('),
      bloque('src/main/java/mx/nutrisaas/usuario/service/impl/UsuarioServiceImpl.java', 'public Usuario crear(')]),
    ("Rotación del token de renovación (HU-06)",
     "Cada renovación marca el token usado y emite otro de la misma familia. Si llega un token que ya se usó, se asume robo: se revoca toda la familia. "
     "El `SELECT … FOR UPDATE` serializa dos renovaciones simultáneas del mismo token, y `noRollbackFor` conserva la revocación aunque se responda 401.",
     [bloque('src/main/java/mx/nutrisaas/auth/service/impl/AuthServiceImpl.java', 'public ResultadoSesion renovar('),
      bloque('src/main/java/mx/nutrisaas/auth/repository/RefreshTokenRepository.java', 'Optional<RefreshToken> buscarParaActualizar')]),
    ("`TenantContext` y filtro JWT (HU-06)",
     "El consultorio de la petición sale únicamente del JWT validado: el filtro deja al usuario en el `SecurityContext` y `TenantContext` lo lee de ahí. "
     "Ningún controlador ni servicio acepta un `consultorioId` de la petición.",
     [archivo_entero('src/main/java/mx/nutrisaas/shared/tenant/TenantContext.java'),
      bloque('src/main/java/mx/nutrisaas/auth/security/JwtAuthenticationFilter.java', 'protected void doFilterInternal(')]),
    ("Validación de empalme y transiciones de `Cita` (HU-11)",
     "Las transiciones de estado viven en la entidad (`EstadoCita` y `Cita.cambiarEstado`). El servicio valida el empalme para dar un mensaje con el paciente con el que choca; "
     "la restricción `citas_sin_empalme` de la base cubre las peticiones simultáneas.",
     [archivo_entero('src/main/java/mx/nutrisaas/agenda/domain/EstadoCita.java'),
      bloque('src/main/java/mx/nutrisaas/agenda/domain/Cita.java', 'public void cambiarEstado('),
      bloque('src/main/java/mx/nutrisaas/agenda/service/impl/AgendaServiceImpl.java', 'private void validarSinEmpalme(')]),
    ("Consulta desde una cita (HU-10, HU-11)",
     "Guardar la consulta, su medición y el cambio de la cita a ATENDIDA ocurre en una sola transacción. La cita se atiende primero: si está cancelada o es de otro paciente, no se crea nada.",
     [bloque('src/main/java/mx/nutrisaas/consulta/service/impl/ConsultaServiceImpl.java', 'public ConsultaResponse registrar(')]),
    ("Tarea de recordatorios con `SKIP LOCKED` (HU-12)",
     "Cada hora se seleccionan las citas de las próximas 24 horas que aún no tienen recordatorio. `FOR UPDATE … SKIP LOCKED` evita que dos ejecuciones (o dos instancias) tomen la misma cita; "
     "el correo se envía y la marca se guarda en la misma transacción.",
     [bloque('src/main/java/mx/nutrisaas/agenda/repository/RecordatorioRepository.java', 'private static final String SELECCIONAR_Y_BLOQUEAR'),
      bloque('src/main/java/mx/nutrisaas/agenda/service/impl/RecordatorioServiceImpl.java', 'public int enviarPendientes(')]),
]

if __name__ == '__main__':
    modo = sys.argv[1]
    if modo == 'fragmentos':
        partes = []
        for i, (titulo, explicacion, bloques) in enumerate(FRAGMENTOS, 1):
            partes.append(f"### {i}. {titulo}\n\n{explicacion}\n\n" + '\n'.join(bloques))
        sys.stdout.write('\n'.join(partes))


def humanizar(nombre):
    texto = re.sub(r'(?<=[a-záéíóúñ0-9])(?=[A-Z])', ' ', nombre)
    texto = re.sub(r'(?<=[A-Z])(?=[A-Z][a-z])', ' ', texto)
    texto = texto.lower()
    texto = texto.replace(' a l ', ' al ')
    return texto[0].upper() + texto[1:] + '.'


def tipo_backend(ruta, contenido):
    if 'PruebaDeIntegracion' in contenido:
        return 'Integración (Spring + PostgreSQL con Testcontainers)'
    if '@WebMvcTest' in contenido:
        return 'Controlador (@WebMvcTest)'
    return 'Unitaria'


def tabla_backend():
    filas, total_metodos, total_parametrizadas = [], 0, 0
    for ruta in sorted((BACK / 'src/test/java').rglob('*Test.java')):
        contenido = ruta.read_text()
        tipo = tipo_backend(ruta, contenido)
        clase = ruta.stem
        paquete = ruta.parent.name
        lineas = contenido.split('\n')
        for i, linea in enumerate(lineas):
            if linea.strip() in ('@Test', '@ParameterizedTest') or linea.strip().startswith('@ParameterizedTest('):
                parametrizada = 'Parameterized' in linea
                j = i + 1
                while 'void ' not in lineas[j]:
                    j += 1
                nombre = re.search(r'void (\w+)\(', lineas[j]).group(1)
                filas.append((clase, tipo, humanizar(nombre) + (' _(parametrizada)_' if parametrizada else '')))
                total_metodos += 1
    return filas, total_metodos


def tabla_web():
    filas = []
    for ruta in sorted((WEB / 'src').rglob('*.test.*')):
        contenido = ruta.read_text()
        rel = ruta.relative_to(WEB).as_posix()
        grupo = ''
        for linea in contenido.split('\n'):
            m = re.match(r"\s*describe\('([^']*)'", linea)
            if m:
                grupo = m.group(1)
            m = re.match(r"\s*it(?:\.each\([^)]*\))?\((?:'([^']*)'|`([^`]*)`)", linea)
            if m:
                filas.append((rel, grupo, m.group(1) or m.group(2)))
    return filas


if __name__ == '__main__' and sys.argv[1] == 'pruebas':
    filas_b, total_b = tabla_backend()
    filas_w = tabla_web()
    sys.stdout.write(f"BACKEND_TOTAL={total_b}\nWEB_TOTAL={len(filas_w)}\n")
    pathlib.Path('/tmp/claude-1000/-home-charlitosog-Documentos-nutrisaas/48d4376d-a3c5-4309-af95-4765366c4bc2/scratchpad/docs/pruebas.json').write_text(
        __import__('json').dumps({'backend': filas_b, 'web': filas_w}, ensure_ascii=False))
