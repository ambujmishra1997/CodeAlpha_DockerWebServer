FROM nginx:alpine

LABEL maintainer="Ambuj Mishra"
LABEL project="CodeAlpha Docker Web Server"

COPY website/ /usr/share/nginx/html/

EXPOSE 80

HEALTHCHECK --interval=30s --timeout=5s --start-period=5s --retries=3 \
    CMD wget -q --spider http://127.0.0.1:80/ || exit 1

CMD ["nginx", "-g", "daemon off;"]
