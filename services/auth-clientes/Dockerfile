# syntax=docker/dockerfile:1.7
# =============================================================
# SMAPA - Microservicio Laravel 12 sobre PHP 8.3-FPM
# El mismo Dockerfile se usa en auth-clientes, reclamos y lecturas.
# Compose indica a cada uno su nombre con el argumento SERVICIO.
#
# Build multi-stage:
#   Etapa 1 (dependencias): Composer descarga las librerías PHP.
#   Etapa 2 (final): solo PHP-FPM, las extensiones y el código.
#   Composer y sus archivos temporales NO quedan en la imagen final.
# =============================================================

# -------------------------------------------------------------
# ETAPA 1: dependencias con Composer
# -------------------------------------------------------------
FROM composer:2.8 AS dependencias

WORKDIR /app

# Primero solo composer.json y composer.lock: si no cambian, Docker
# reutiliza esta capa y no vuelve a descargar las dependencias.
# --ignore-platform-reqs: esta imagen de Composer no tiene las
# extensiones de la imagen final; se verifican en la etapa 2.
COPY composer.json composer.lock ./
RUN composer install --no-dev --no-scripts --no-autoloader \
        --prefer-dist --no-interaction --no-progress --ignore-platform-reqs

# Luego el código (el .dockerignore excluye .env, vendor/, cachés, etc.)
COPY . .
RUN composer dump-autoload --optimize --no-dev --no-scripts


# -------------------------------------------------------------
# ETAPA 2: imagen final de ejecución
# -------------------------------------------------------------
FROM php:8.3-fpm-alpine

# Unidad 3 (Parte B, Trivy): parches de seguridad del sistema base al construir
RUN apk upgrade --no-cache

ARG SERVICIO=microservicio

LABEL maintainer="Equipo SMAPA <contacto@smapa.local>" \
      description="Microservicio ${SERVICIO} - Laravel 12 sobre PHP 8.3-FPM (SMAPA)" \
      servicio="${SERVICIO}" \
      version="1.1"

# Extensiones PHP.
#  - Las librerías de ejecución (libpng, icu-libs...) se quedan.
#  - Las de compilación (-dev y $PHPIZE_DEPS) van en el grupo virtual
#    .build-deps y se borran en el mismo RUN: no ocupan espacio final.
#  - fcgi aporta cgi-fcgi, que usa el HEALTHCHECK.
#  - pdo y mbstring ya vienen incluidos en la imagen oficial.
RUN apk add --no-cache \
        fcgi \
        freetype \
        icu-libs \
        libjpeg-turbo \
        libpng \
        libzip \
    && apk add --no-cache --virtual .build-deps \
        $PHPIZE_DEPS \
        freetype-dev \
        icu-dev \
        libjpeg-turbo-dev \
        libpng-dev \
        libzip-dev \
    && docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-install -j"$(nproc)" \
        bcmath \
        exif \
        gd \
        intl \
        opcache \
        pcntl \
        pdo_mysql \
        zip \
    && pecl install redis \
    && docker-php-ext-enable redis \
    && apk del .build-deps \
    && rm -rf /tmp/pear

# Si falta alguna extensión, la construcción falla aquí con un mensaje
# claro, en lugar de fallar después con la aplicación corriendo.
RUN php -r 'foreach (["pdo_mysql","mbstring","bcmath","gd","intl","zip","Zend OPcache","redis","pcntl","exif"] as $e) { if (!extension_loaded($e)) { fwrite(STDERR, "Falta la extension $e\n"); exit(1); } } echo "Extensiones OK\n";'

# Configuración de PHP para producción (sin editar los archivos de la imagen)
COPY <<EOF /usr/local/etc/php/conf.d/zz-smapa.ini
; No revelar la versión de PHP en las respuestas (RS 05)
expose_php = Off
memory_limit = 256M
upload_max_filesize = 20M
post_max_size = 20M

; OPcache: PHP compila cada archivo una sola vez y lo guarda en memoria.
; validate_timestamps=0: no revisa si el código cambió. Es correcto en
; una imagen, porque el código solo cambia al construir una imagen nueva.
opcache.enable = 1
opcache.memory_consumption = 64
opcache.max_accelerated_files = 10000
opcache.validate_timestamps = 0
EOF

# Configuración de PHP-FPM (se carga después de la de la imagen)
COPY <<EOF /usr/local/etc/php-fpm.d/zz-smapa.conf
[www]
; Ruta que responde "pong" sin pasar por Laravel. La usa el HEALTHCHECK.
ping.path = /ping
ping.response = pong

; Pocos procesos: el equipo anfitrión tiene RAM limitada.
pm = dynamic
pm.max_children = 8
pm.start_servers = 2
pm.min_spare_servers = 1
pm.max_spare_servers = 3

; PHP-FPM borra las variables de entorno por defecto. Sin esta línea,
; Laravel no vería DB_HOST, DB_PASSWORD, etc. definidas en Compose.
clear_env = no

; Los errores de PHP y de Laravel salen por la salida estándar del
; contenedor: se ven con "docker compose logs <servicio>".
catch_workers_output = yes
decorate_workers_output = no

; Sin registro de cada petición: el gateway ya las registra
access.log = /dev/null
EOF

# Registros de Laravel hacia la salida estándar del contenedor
ENV LOG_CHANNEL=stderr \
    LOG_LEVEL=info

WORKDIR /var/www/html

# Código y dependencias desde la etapa 1. Pertenecen a root: el
# usuario que ejecuta PHP puede leerlos, pero no modificarlos.
COPY --from=dependencias /app /var/www/html

# - Crea las carpetas que Laravel necesita escribir (el .dockerignore
#   excluye su contenido, así que pueden no venir en el código).
# - package:discover registra los paquetes instalados (lo que Composer
#   haría con sus scripts, que se omitieron en la etapa 1).
# - Solo storage y bootstrap/cache quedan con permiso de escritura.
RUN mkdir -p storage/app/public storage/framework/cache/data \
        storage/framework/sessions storage/framework/views \
        storage/logs bootstrap/cache \
    && php artisan package:discover --ansi \
    && chown -R www-data:www-data storage bootstrap/cache \
    && chmod -R 775 storage bootstrap/cache

# Usuario no privilegiado: si el servicio fuera comprometido, el
# atacante no tendría privilegios de root dentro del contenedor.
USER www-data

EXPOSE 9000

# Comprueba que PHP-FPM acepte y procese peticiones FastCGI: pide la
# ruta /ping configurada arriba y espera la respuesta "pong".
#  - env -i: envía solo los 3 parámetros necesarios. Sin él, cgi-fcgi
#    enviaría TODAS las variables del contenedor (incluidas contraseñas).
#  - No consulta la base de datos: si MySQL cae, el servicio no debe
#    aparecer "unhealthy". El estado de la BD lo informa /api/health.
HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
    CMD env -i SCRIPT_NAME=/ping SCRIPT_FILENAME=/ping REQUEST_METHOD=GET \
        cgi-fcgi -bind -connect 127.0.0.1:9000 | grep -q pong || exit 1

CMD ["php-fpm"]
