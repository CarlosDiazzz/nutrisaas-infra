# Modelo de datos de NutriSaaS (HU-02)

Modelo multi-tenant en PostgreSQL, normalizado a 3FN. Léelo en este orden:

1. [`ANALISIS_NORMALIZACION.md`](ANALISIS_NORMALIZACION.md): decisiones, dependencias funcionales, ACID, escalabilidad y guía de mapeo JPA (sección 8). Las preguntas abiertas para el equipo están en la sección 12.
2. [`modelo.dbml`](modelo.dbml): pégalo en <https://dbdiagram.io> para ver el diagrama.
3. [`diagramas/`](diagramas): diagramas relacionales por módulo. El de V4 (`relacional_v4_operacion_suscripciones`) está hecho con Mermaid porque en la máquina de desarrollo no hay Graphviz; los de V1 a V3 salen de `herramientas/diagramas.py`.
4. [`migraciones/`](migraciones): migraciones Flyway. **V1** (Sprint 1), **V2** (Sprint 2), **V3** (Sprints 3 y 4) y **V4** y **V4_1** (Sprint 4: operación de suscripciones y detalle de la bitácora). Cada migración se copia a `nutrisaas-backend` en el Sprint que la necesita; esta carpeta es la referencia.

## Correr las pruebas

Son 41 pruebas de integridad y una de concurrencia. Cada regla del análisis se intenta violar y debe fallar con el SQLSTATE esperado.

**Contra el contenedor `db` de Docker** (desde `nutrisaas-infra`, con `.env` configurado):

```bash
docker compose up -d db
USAR_DOCKER=1 docs/modelo-datos/pruebas/ejecutar_pruebas.sh
```

**Contra un PostgreSQL local** (requiere `psql`):

```bash
PGHOST=localhost PGPORT=5432 PGUSER=postgres PGPASSWORD=... docs/modelo-datos/pruebas/ejecutar_pruebas.sh
```

El script crea (o recrea) la base `nutrisaas_pruebas`, aplica V1–V4_1 y ejecuta las pruebas. No toca otras bases. Cambia el nombre con `DB=otra_base`.

## Regenerar el DBML y los diagramas

Requieren Python 3 y [Graphviz](https://graphviz.org) (`dot`) y una base ya migrada (por ejemplo, la que deja `ejecutar_pruebas.sh`).

```bash
cd docs/modelo-datos
# Comando psql que apunta a la base migrada (sirve también "docker compose exec -T db psql -U <usuario>")
export PSQL="psql -h localhost -U postgres -d nutrisaas_pruebas"
python3 herramientas/catalogo.py .      # genera tablas.json y modelo.dbml
python3 herramientas/diagramas.py .     # genera diagramas/relacional_*.png
```

`tablas.json` es un archivo intermedio; no se versiona.
