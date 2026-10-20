# -------------------------------------------------------------
# 1. Imagen Base con Tag Específico (Evita :latest)
# -------------------------------------------------------------
FROM php:8.3-fpm-alpine

# -------------------------------------------------------------
# 2. Metadatos del Contenedor (LABEL)
# -------------------------------------------------------------
LABEL maintainer="Equipo SMAPA <contacto@smapa.local>"
LABEL description="Microservicio Laravel 12 sobre PHP 8.3-FPM para SMAPA"
LABEL version="1.0"

# -------------------------------------------------------------
# 3. Instalación de Dependencias del Sistema y Extensiones PHP
# -------------------------------------------------------------
RUN apk add --no-cache \
    bash \
    curl \
    libpng-dev \
    libjpeg-turbo-dev \
    freetype-dev \
    libzip-dev \
    zip \
    unzip \
    oniguruma-dev \
    icu-dev \
    $PHPIZE_DEPS \
    && docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-install -j$(nproc) \
        pdo \
        pdo_mysql \
        mbstring \
        exif \
        pcntl \
        bcmath \
        gd \
        zip \
        intl \
    && pecl install redis \
    && docker-php-ext-enable redis \
    && apk del $PHPIZE_DEPS

# -------------------------------------------------------------
# 4. Instalación de Composer (Copiado Multietapa)
# -------------------------------------------------------------
COPY --from=composer:2.8 /usr/bin/composer /usr/bin/composer

# -------------------------------------------------------------
# 5. Directorio de Trabajo
# -------------------------------------------------------------
WORKDIR /var/www/html

# -------------------------------------------------------------
# 6. Copia y Optimización de Dependencias con Composer
# -------------------------------------------------------------
COPY composer.json composer.lock ./
RUN composer install --no-dev --no-scripts --no-autoloader --prefer-dist

# -------------------------------------------------------------
# 7. Copia del Código Fuente de la Aplicación
# -------------------------------------------------------------
COPY . .

# -------------------------------------------------------------
# 8. Generación del Autoload Optimizado y Permisos de Directorio
# -------------------------------------------------------------
RUN composer dump-autoload --optimize --no-dev \
    && chown -R www-data:www-data /var/www/html/storage /var/www/html/bootstrap/cache \
    && chmod -R 775 /var/www/html/storage /var/www/html/bootstrap/cache

# -------------------------------------------------------------
# 9. Usuario No Privilegiado (Seguridad)
# -------------------------------------------------------------
USER www-data

# -------------------------------------------------------------
# 10. Puerto Expuesto
# -------------------------------------------------------------
EXPOSE 9000

# -------------------------------------------------------------
# 11. Chequeo de Salud (HEALTHCHECK)
# -------------------------------------------------------------
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD cgi-fcgi -bind -connect 127.0.0.1:9000 || exit 1

# -------------------------------------------------------------
# 12. Comando de Entrada (ENTRYPOINT/CMD)
# -------------------------------------------------------------
CMD ["php-fpm"]