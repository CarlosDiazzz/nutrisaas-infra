# Imagen de respaldos: pg_dump (misma versión mayor que la base de datos: 18), age, rclone y un planificador.
FROM postgres:18-alpine

# apk upgrade: parches de seguridad de Alpine posteriores a la imagen base. gosu solo sirve para arrancar PostgreSQL
# (aquí el entrypoint es otro) y trae una versión vieja de Go con CVE: se elimina.
RUN apk upgrade --no-cache \
 && apk add --no-cache age rclone tzdata \
 && rm -f /usr/local/bin/gosu \
 && mkdir -p /respaldos /externo \
 && chown postgres:postgres /respaldos /externo

COPY --chmod=0755 probar-rotacion.sh respaldar.sh rotar.sh restaurar-interno.sh planificador.sh /usr/local/bin/

ENV TZ=America/Mexico_City
# Usuario sin privilegios (el que ya trae la imagen de PostgreSQL).
USER postgres
VOLUME ["/respaldos"]
ENTRYPOINT []
CMD ["planificador.sh"]
