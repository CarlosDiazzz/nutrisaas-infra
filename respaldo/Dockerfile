# Imagen de respaldos: pg_dump (misma versión mayor que la base de datos: 18), age, rclone y un planificador.
FROM postgres:18-alpine

RUN apk add --no-cache age rclone tzdata \
 && mkdir -p /respaldos /externo \
 && chown postgres:postgres /respaldos /externo

COPY --chmod=0755 probar-rotacion.sh respaldar.sh rotar.sh restaurar-interno.sh planificador.sh /usr/local/bin/

ENV TZ=America/Mexico_City
# Usuario sin privilegios (el que ya trae la imagen de PostgreSQL).
USER postgres
VOLUME ["/respaldos"]
ENTRYPOINT []
CMD ["planificador.sh"]
