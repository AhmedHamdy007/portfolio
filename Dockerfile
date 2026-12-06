# syntax=docker/dockerfile:1

# =========================
# Build stage
# =========================
FROM node:24-alpine AS build

WORKDIR /app

COPY package.json package-lock.json ./

RUN --mount=type=cache,target=/root/.npm \
    npm ci

COPY . .


RUN npm run build \
    && node scripts/precompress.mjs


# =========================
# Runtime stage
# =========================
FROM nginx:stable-alpine AS runtime

# Our non-root-friendly nginx configuration
COPY nginx.conf /etc/nginx/nginx.conf

# Static frontend
COPY --from=build \
    --chown=nginx:nginx \
    /app/dist \
    /usr/share/nginx/html

# Nginx runs on an unprivileged port
EXPOSE 8080

# Healthcheck must use the same port nginx actually listens on
HEALTHCHECK --interval=30s \
            --timeout=3s \
            --start-period=10s \
            --retries=3 \
    CMD wget -q -O /dev/null http://127.0.0.1:8080/healthz || exit 1

# Run nginx completely unprivileged
USER nginx

ENTRYPOINT ["nginx"]
CMD ["-g", "daemon off;"]