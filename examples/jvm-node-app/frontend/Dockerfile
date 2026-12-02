# Static files only: the sample has no build step. Runs as nginx's unprivileged user.
FROM nginxinc/nginx-unprivileged:alpine
COPY index.html /usr/share/nginx/html/
COPY src/greeting.js /usr/share/nginx/html/src/
EXPOSE 8080
