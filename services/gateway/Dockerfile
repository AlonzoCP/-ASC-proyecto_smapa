# =============================================================
# SMAPA - API Gateway (Nginx)
# =============================================================

# Imagen base con versión fija (nunca :latest), la misma del frontend
FROM nginx:1.27-alpine

# Unidad 3 (Parte B, Trivy): parches de seguridad del sistema base al construir
RUN apk upgrade --no-cache

LABEL maintainer="Equipo SMAPA <contacto@smapa.local>" \
      description="API Gateway Nginx: único punto de entrada y enrutamiento a los microservicios SMAPA" \
      version="1.3"

# Reemplazar la configuración por defecto de la imagen por la del proyecto
RUN rm -f /etc/nginx/conf.d/default.conf
COPY default.conf /etc/nginx/conf.d/smapa-gateway.conf
COPY snippets/ /etc/nginx/snippets/

# Preparar la ejecución sin root:
#  - la directiva "user" solo tiene sentido si Nginx arranca como root;
#  - el usuario nginx necesita escribir el PID, la caché y los registros.
RUN sed -i '/^user /d' /etc/nginx/nginx.conf \
    && touch /var/run/nginx.pid \
    && chown -R nginx:nginx /var/run/nginx.pid /var/cache/nginx /var/log/nginx

# Usuario no privilegiado: si el gateway (el único contenedor expuesto)
# fuera comprometido, el atacante no tendría privilegios de root.
USER nginx

# Puertos no privilegiados (>1024), posibles sin root:
#   8080 -> tráfico de usuarios (publicado en el equipo como el 80)
#   8443 -> HTTPS (publicado como el 443; Unidad 3)
#   8081 -> monitoreo interno (no se publica)
EXPOSE 8080 8443 8081

# Verifica al propio gateway, no al frontend ni a la API
HEALTHCHECK --interval=15s --timeout=3s --start-period=5s --retries=3 \
    CMD wget -q --spider http://127.0.0.1:8080/health || exit 1

CMD ["nginx", "-g", "daemon off;"]
