# =============================================================
# ETAPA 1: Compilación (Build Stage)
# =============================================================
FROM node:22-alpine AS build-stage

LABEL maintainer="Equipo SMAPA <contacto@smapa.local>"
LABEL description="Compilación multi-stage de Frontend Angular 19"

# Habilitar pnpm mediante corepack
RUN corepack enable && corepack prepare pnpm@latest --activate

WORKDIR /app

# Copiar archivos de dependencias para aprovechar la caché de Docker
COPY package.json pnpm-lock.yaml ./

# Instalación de dependencias
RUN pnpm install --frozen-lockfile

# Copiar el código fuente del frontend
COPY . .

# Compilar la aplicación para producción
RUN pnpm run build --configuration=production

# =============================================================
# ETAPA 2: Servidor de Producción (Production Stage)
# =============================================================
FROM nginx:1.27-alpine

LABEL maintainer="Equipo SMAPA <contacto@smapa.local>"
LABEL description="Servidor Nginx optimizado para archivos estáticos Angular"

# Copiar configuración personalizada de Nginx
COPY nginx.conf /etc/nginx/conf.d/default.conf

# Copiar los estáticos compilados desde la ETAPA 1
COPY --from=build-stage /app/dist/smapa-angular/browser /usr/share/nginx/html

# Configurar permisos para usuario no root de Nginx
RUN chown -R nginx:nginx /usr/share/nginx/html && \
    chmod -R 755 /usr/share/nginx/html && \
    touch /var/run/nginx.pid && \
    chown -R nginx:nginx /var/run/nginx.pid /var/cache/nginx /var/log/nginx

# Cambiar a usuario no root
USER nginx

EXPOSE 80

# Chequeo de Salud consultando la raíz web
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD wget --quiet --tries=1 --spider http://127.0.0.1:80/ || exit 1

CMD ["nginx", "-g", "daemon off;"]