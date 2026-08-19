# Calendrier stratégique — site statique servi par Nginx
FROM nginx:1.27-alpine

LABEL org.opencontainers.image.title="Calendrier stratégique 2026-2027"
LABEL org.opencontainers.image.description="Calendrier des événements défense, sécurité, technologie et risque géopolitique"

COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY index.html /usr/share/nginx/html/index.html

EXPOSE 80

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD wget --quiet --tries=1 --spider http://localhost/ || exit 1
