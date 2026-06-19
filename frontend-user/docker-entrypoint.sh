#!/bin/sh
set -e

USE_MOCK="${USE_MOCK:-true}"
API_BASE_URL="${API_BASE_URL:-/api}"
BACKEND_URL="${BACKEND_URL:-http://backend:8080}"

echo "=== 青光眼可视化系统 启动配置 ==="
echo "USE_MOCK: $USE_MOCK"
echo "API_BASE_URL: $API_BASE_URL"
echo "BACKEND_URL: $BACKEND_URL"
echo "=================================="

cat > /usr/share/nginx/html/app-config.js <<EOF
window.APP_CONFIG = {
  USE_MOCK: ${USE_MOCK},
  API_BASE_URL: "${API_BASE_URL}"
};
EOF

if [ "$USE_MOCK" != "true" ]; then
  echo "等待后端服务就绪..."
  BACKEND_HOST=$(echo "$BACKEND_URL" | sed -e 's|^[^/]*//||' -e 's|[:/].*||')
  BACKEND_PORT=$(echo "$BACKEND_URL" | sed -e 's|^[^:]*://[^:]*:||' -e 's|/.*||' -e 's|^.*$||')
  if [ -z "$BACKEND_PORT" ]; then
    BACKEND_PORT=80
    if echo "$BACKEND_URL" | grep -q "https://"; then
      BACKEND_PORT=443
    fi
  fi

  RETRIES=0
  MAX_RETRIES=30
  until wget --spider -q "${BACKEND_URL}/api/patients/health" 2>/dev/null || [ $RETRIES -ge $MAX_RETRIES ]; do
    RETRIES=$((RETRIES+1))
    echo "  尝试 $RETRIES/$MAX_RETRIES ..."
    sleep 2
  done

  if [ $RETRIES -ge $MAX_RETRIES ]; then
    echo "警告: 后端服务未就绪，但将继续启动前端 (API请求可能失败)"
  else
    echo "后端服务就绪!"
  fi

  envsubst '${BACKEND_URL}' < /etc/nginx/templates/nginx.conf.template > /etc/nginx/conf.d/default.conf
else
  echo "Mock模式: 跳过后端连接，使用内置模拟数据"
  cat > /etc/nginx/conf.d/default.conf <<'NGINXEOF'
server {
    listen 80;
    server_name localhost;
    root /usr/share/nginx/html;
    index index.html;

    location / {
        try_files $uri $uri/ /index.html;
    }

    location /app-config.js {
        alias /usr/share/nginx/html/app-config.js;
        add_header Cache-Control "no-cache, no-store, must-revalidate";
    }
}
NGINXEOF
fi

echo "启动 Nginx..."
exec nginx -g 'daemon off;'
