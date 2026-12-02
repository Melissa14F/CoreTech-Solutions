# SPA de CoreTech para docker-compose.yml: compila con Node y la sirve con Nginx por HTTP, con proxy inverso a /api/v1/.
# Producción (HTTPS en Azure) usa nginx/Dockerfile; este es para levantar toda la pila en un equipo con un solo comando.

# Etapa 1: compilación de los archivos estáticos
FROM node:22-alpine AS compilar
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci
COPY . .
RUN npm run build

# Etapa 2: solo Nginx y el build (sin Node ni las dependencias)
FROM nginx:1.27-alpine
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=compilar /app/dist /usr/share/nginx/html
EXPOSE 80
