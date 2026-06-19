# Stage 1: Build
ARG VITE_USE_MOCK=true
FROM --platform=$BUILDPLATFORM node:20-alpine AS builder
ARG VITE_USE_MOCK
WORKDIR /app
COPY package.json ./
RUN npm install --registry=https://registry.npmmirror.com
COPY . .
ENV VITE_USE_MOCK=${VITE_USE_MOCK}
RUN echo "Building frontend with VITE_USE_MOCK=${VITE_USE_MOCK}"
RUN npm run build

# Stage 2: Serve
FROM --platform=$TARGETPLATFORM nginx:1.25-alpine
RUN apk add --no-cache wget
COPY --from=builder /app/dist /usr/share/nginx/html
COPY docker-entrypoint.sh /docker-entrypoint.sh
RUN chmod +x /docker-entrypoint.sh
EXPOSE 80
ENTRYPOINT ["/docker-entrypoint.sh"]
