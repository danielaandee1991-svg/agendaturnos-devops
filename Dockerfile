# Imagen del servicio AgendaTurnos: contenido estático servido por Nginx.
FROM nginx:alpine

# Copia los archivos de src/ a la carpeta pública de Nginx.
COPY src/ /usr/share/nginx/html/

EXPOSE 80

# Comprueba cada 10 s que verificacion.html responda. Si falla 3 veces, el contenedor queda "unhealthy".
HEALTHCHECK --interval=10s --timeout=3s --start-period=5s --retries=3 \
  CMD wget -qO- http://127.0.0.1/verificacion.html > /dev/null || exit 1
