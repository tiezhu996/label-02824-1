# Stage 1: Build
FROM --platform=$BUILDPLATFORM node:20-alpine AS builder
WORKDIR /app
ARG USE_MOCK=true
ARG API_BASE_URL=/api
COPY package.json ./
RUN npm install --registry=https://registry.npmmirror.com
COPY . .
RUN printf "VITE_USE_MOCK=%s\nVITE_API_BASE_URL=%s\n" "$USE_MOCK" "$API_BASE_URL" > .env
RUN npm run build

# Stage 2: Serve
FROM --platform=$TARGETPLATFORM nginx:1.25-alpine
COPY --from=builder /app/dist /usr/share/nginx/html
COPY nginx.conf /etc/nginx/conf.d/default.conf
EXPOSE 80
CMD ["nginx", "-g", "daemon off;"]
