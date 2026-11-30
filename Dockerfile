# Stage 1: Build React application
FROM node:26-alpine AS build

WORKDIR /app

COPY package*.json ./

RUN npm ci

COPY . .

RUN npm run build

# Stage 2: Serve application using non-root Nginx
FROM nginxinc/nginx-unprivileged:alpine

# Temporarily switch to root for security updates
USER root

RUN apk upgrade --no-cache

COPY --from=build /app/dist /usr/share/nginx/html

# Run application as non-root user
USER 101

EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD wget -q -O /dev/null http://127.0.0.1:8080/ || exit 1
