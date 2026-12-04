# syntax=docker/dockerfile:1

# --- Development stage (Vite HMR, non-root) ---
FROM node:22-alpine AS dev

WORKDIR /app

COPY --chown=node:node package.json package-lock.json ./
RUN npm ci

COPY --chown=node:node . .

USER node

EXPOSE 5173

CMD ["npm", "run", "dev"]

# --- Build stage ---
FROM node:22-alpine AS build

WORKDIR /app

COPY package.json package-lock.json ./
RUN npm ci

COPY . .
RUN npm run build

# --- Production stage (Unprivileged Non-Root Nginx + Static SPA + API Gateway) ---
FROM nginxinc/nginx-unprivileged:1.27-alpine AS prod

USER root
RUN mkdir -p /etc/nginx/snippets
COPY nginx-security-headers.conf /etc/nginx/snippets/security-headers.conf
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build --chown=101:101 /app/dist /usr/share/nginx/html
RUN chown -R 101:101 /etc/nginx/snippets /etc/nginx/conf.d/default.conf

USER 101

EXPOSE 8080

CMD ["nginx", "-g", "daemon off;"]
