FROM node:20-alpine AS builder
WORKDIR /app
COPY package*.json ./
RUN npm ci
COPY tsconfig*.json vite.config.ts index.html ./
COPY src ./src
COPY public ./public
RUN npm run build

FROM mcr.microsoft.com/azurelinux/base/nginx:1.30.6-2-azl3.0.20261120
RUN set -eu; \
    NGINX_EVR="$(rpm -qf "$(command -v nginx)" --qf '%{VERSION}-%{RELEASE}')"; \
    export NGINX_EVR; \
    nginx -v; \
    test "$(rpm --eval '%{lua:print(rpm.vercmp(os.getenv("NGINX_EVR"), "1.30.6-2"))}')" -ge 0; \
    ln -sf /dev/stdout /var/log/nginx/access.log; \
    ln -sf /dev/stderr /var/log/nginx/error.log
COPY --from=builder /app/dist /usr/share/nginx/html
COPY nginx.conf /tmp/default.conf.template
EXPOSE 80
ENV API_BACKEND_URL=http://speech-service-api:3001
CMD ["sh", "-c", "sed \"s|\\${API_BACKEND_URL}|$(printf '%s' \"$API_BACKEND_URL\" | sed 's/[\\\\&|]/\\\\&/g')|g\" /tmp/default.conf.template > /etc/nginx/nginx.conf.default && exec nginx -g 'daemon off;'"]
