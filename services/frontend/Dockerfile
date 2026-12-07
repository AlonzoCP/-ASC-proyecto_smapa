# =============================================================
# SMAPA - Frontend Angular 19
#
# Build multi-stage:
#   Etapa 1 (compilacion): Node + pnpm compilan Angular a archivos
#                          estáticos (HTML, JS y CSS).
#   Etapa 2 (final):       solo Nginx sirviendo esos archivos.
#   Node, pnpm, node_modules y el código fuente NO quedan en la
#   imagen final.
# =============================================================

# -------------------------------------------------------------
# ETAPA 1: compilación
# -------------------------------------------------------------
FROM node:22-alpine AS compilacion

# pnpm con versión fija: la misma que generó pnpm-lock.yaml.
# (@latest instalaría hoy pnpm 12, una versión mayor distinta)
RUN npm install -g pnpm@10.28.0

WORKDIR /app

# Primero solo los archivos de dependencias: si no cambian, Docker
# reutiliza esta capa y no reinstala node_modules en cada build.
# pnpm-workspace.yaml contiene los paquetes autorizados a ejecutar
# scripts de instalación (esbuild, lmdb...).
COPY package.json pnpm-lock.yaml pnpm-workspace.yaml ./

# --frozen-lockfile: instala exactamente las versiones del lockfile;
# si el lockfile no coincide con package.json, falla en vez de cambiarlo.
RUN pnpm install --frozen-lockfile

# Código fuente (el .dockerignore excluye node_modules, .angular y dist)
COPY . .

# Compilación de producción: usa environment.prod.ts (apiUrl: '/api').
# Nota: Angular descarga las fuentes de Google Fonts para incrustarlas,
# así que este paso necesita acceso a internet.
RUN pnpm run build --configuration=production


# -------------------------------------------------------------
# ETAPA 2: servidor de archivos estáticos
# -------------------------------------------------------------
FROM nginx:1.27-alpine

# Unidad 3 (Parte B, Trivy): parches de seguridad del sistema base al construir
RUN apk upgrade --no-cache

LABEL maintainer="Equipo SMAPA <contacto@smapa.local>" \
      description="Frontend Angular 19 de SMAPA (Sucursal Virtual y Panel Interno) servido por Nginx" \
      version="1.1"

# Configuración del proyecto en lugar de la que trae la imagen
RUN rm -f /etc/nginx/conf.d/default.conf
COPY nginx.conf /etc/nginx/conf.d/smapa-frontend.conf

# Solo los archivos compilados, desde la etapa 1
RUN rm -rf /usr/share/nginx/html/*
COPY --from=compilacion /app/dist/smapa-angular/browser /usr/share/nginx/html

# Preparar la ejecución sin root (igual que el gateway):
#  - la directiva "user" solo tiene sentido si Nginx arranca como root;
#  - el usuario nginx necesita escribir el PID, la caché y los registros;
#  - los archivos del sitio quedan de solo lectura para nginx.
RUN sed -i '/^user /d' /etc/nginx/nginx.conf \
    && touch /var/run/nginx.pid \
    && chown -R nginx:nginx /var/run/nginx.pid /var/cache/nginx /var/log/nginx \
    && chmod -R a=rX /usr/share/nginx/html

USER nginx

# Puerto no privilegiado (>1024), posible sin root.
# Solo es accesible dentro de la red de Docker: el usuario entra por el gateway.
EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD wget -q --spider http://127.0.0.1:8080/health || exit 1

CMD ["nginx", "-g", "daemon off;"]
