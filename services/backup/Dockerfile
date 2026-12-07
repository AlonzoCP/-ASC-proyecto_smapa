# =============================================================
# SMAPA - Contenedor de respaldos de MySQL
# Reemplaza a los scripts y al cron de vm-lb de la Unidad 1.
#
# Usa MySQL 8.0.40, la MISMA versión del servidor: así mysqldump y
# mysqlbinlog leen sin problemas sus binlogs.
# Se usa la variante Debian de la imagen oficial porque la variante por
# defecto (Oracle Linux, la del servicio mysql) no incluye mysqlbinlog desde
# la 8.0.30 (docker-library/mysql, issues 847, 901 y 903).
# =============================================================
FROM mysql:8.0.40-debian

# Unidad 3 (Parte B, Trivy): parches de seguridad del sistema base al construir
# Solo los repositorios de Debian: el repositorio de MySQL de la imagen base
# falla al actualizarse (su llave de firma ya no es valida), y las versiones
# de MySQL se mantienen fijas (8.0.40) a proposito.
RUN mkdir -p /tmp/apt-mysql \
    && (mv /etc/apt/sources.list.d/mysql* /tmp/apt-mysql/ 2>/dev/null || true) \
    && apt-get update && apt-get upgrade -y && rm -rf /var/lib/apt/lists/* \
    && (mv /tmp/apt-mysql/* /etc/apt/sources.list.d/ 2>/dev/null || true)

LABEL maintainer="Equipo SMAPA <contacto@smapa.local>" \
      description="Respaldos de MySQL: completo semanal, incremental (binlogs) cada hora y restauración a un punto en el tiempo" \
      version="1.0"

# Se instala solo lo que falte (normalmente nada: así no depende de
# internet ni de los repositorios) y luego se verifica que estén todas las
# herramientas que usan los scripts, para fallar aquí y no al respaldar.
RUN set -eu; faltan=""; \
    command -v flock >/dev/null || faltan="$faltan util-linux"; \
    command -v awk   >/dev/null || faltan="$faltan mawk"; \
    [ -e /usr/share/zoneinfo/America/Santiago ] || faltan="$faltan tzdata"; \
    if [ -n "$faltan" ]; then \
        apt-get update && apt-get install -y --no-install-recommends $faltan \
        && rm -rf /var/lib/apt/lists/*; \
    fi; \
    for c in bash awk sed grep find gzip gunzip sha256sum date du seq sort tee flock touch \
             gosu mysql mysqldump mysqlbinlog mysqladmin; do \
        command -v "$c" >/dev/null || { echo "Falta la herramienta $c" >&2; exit 1; }; \
    done; \
    mysqlbinlog --version

COPY scripts/comun.sh /usr/local/lib/smapa/comun.sh
COPY scripts/respaldo.sh scripts/respaldo-completo.sh scripts/respaldo-incremental.sh \
     scripts/preparar-restore.sh scripts/contar.sh scripts/bucle.sh scripts/inicio.sh \
     /usr/local/bin/

# Quita los saltos de línea de Windows (por si los archivos se editaron ahí)
# y prepara la carpeta de respaldos para el usuario sin privilegios
RUN sed -i 's/\r$//' /usr/local/lib/smapa/comun.sh /usr/local/bin/*.sh \
    && chmod 755 /usr/local/bin/*.sh \
    && chmod 644 /usr/local/lib/smapa/comun.sh \
    && mkdir -p /respaldos /respaldos-externo \
    && chown mysql:mysql /respaldos /respaldos-externo

# Hora de Chile: nombres de archivo y fechas de restauración en hora local
ENV TZ=America/Santiago \
    DIR_RESPALDOS=/respaldos \
    DIR_EXTERNO=/respaldos-externo

# Sano si el último ciclo correcto fue hace menos de 2 horas
HEALTHCHECK --interval=30s --timeout=10s --start-period=10m --retries=3 \
    CMD find /respaldos/.ultimo_ok -mmin -125 | grep -q . || exit 1

# Sin "USER": inicio.sh arranca como root solo para ajustar el dueño del
# volumen y de inmediato cede los privilegios al usuario "mysql" (gosu).
# ENTRYPOINT reemplaza el arranque de la imagen, que iniciaría un servidor MySQL.
ENTRYPOINT ["inicio.sh"]
