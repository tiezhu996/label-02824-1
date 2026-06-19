#!/bin/sh
set -e

USE_MOCK=${USE_MOCK:-true}
BACKEND_HOST=${BACKEND_HOST:-backend}
BACKEND_PORT=${BACKEND_PORT:-8080}

if [ "$USE_MOCK" = "false" ]; then
  echo "Waiting for backend to be ready at ${BACKEND_HOST}:${BACKEND_PORT}..."
  until wget -qO- "http://${BACKEND_HOST}:${BACKEND_PORT}/actuator/health" 2>/dev/null | grep -q '"status":"UP"'; do
    echo "Backend not ready yet, waiting..."
    sleep 3
  done
  echo "Backend is ready!"

  echo "Generating nginx config with proxy..."
  cat > /etc/nginx/conf.d/default.conf <<EOF
server {
    listen 80;
    server_name localhost;
    root /usr/share/nginx/html;
    index index.html;

    location / {
        try_files \$uri \$uri/ /index.html;
    }

    location /api/ {
        proxy_pass http://${BACKEND_HOST}:${BACKEND_PORT}/api/;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
    }
}
EOF
else
  echo "Running in MOCK mode (no backend proxy)"
  cat > /etc/nginx/conf.d/default.conf <<EOF
server {
    listen 80;
    server_name localhost;
    root /usr/share/nginx/html;
    index index.html;

    location / {
        try_files \$uri \$uri/ /index.html;
    }
}
EOF
fi

echo "Starting nginx..."
exec nginx -g "daemon off;"
