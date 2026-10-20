FROM nginx:1.27-alpine

LABEL maintainer="Equipo SMAPA <contacto@smapa.local>"
LABEL description="Nginx API Gateway para enrutamiento de microservicios SMAPA"

COPY default.conf /etc/nginx/conf.d/default.conf

EXPOSE 80

HEALTHCHECK --interval=15s --timeout=3s --retries=3 \
    CMD wget --quiet --tries=1 --spider http://127.0.0.1:80/ || exit 1

CMD ["nginx", "-g", "daemon off;"]