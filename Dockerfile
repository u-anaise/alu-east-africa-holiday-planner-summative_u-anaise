FROM nginx:alpine
COPY index.html styles.css script.js config.example.js /usr/share/nginx/html/
EXPOSE 80