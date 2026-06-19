#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

usage() {
    echo ""
    echo "青光眼数据可视化系统 - 一键启动脚本"
    echo ""
    echo "用法: ./start.sh [命令] [选项]"
    echo ""
    echo "命令:"
    echo "  mock              启动前端 Mock 模式 (Docker, 无需后端/数据库)"
    echo "  full              启动完整系统 (Docker: MySQL + Backend + Frontend)"
    echo "  backend           仅启动后端和数据库 (Docker, 供本地前端连接)"
    echo "  connect <url>     启动前端连接外部后端 (Docker: 前端 + 代理到指定地址)"
    echo "  dev               本地开发模式 (需本地安装 Node 20+ 和 JDK 17+)"
    echo "  dev-mock          本地前端 Mock 开发模式"
    echo "  stop              停止所有 Docker 服务"
    echo "  status            查看服务状态"
    echo "  logs [服务名]     查看服务日志 (mysql/backend/frontend)"
    echo "  rebuild           重新构建镜像"
    echo "  clean             停止服务并清理数据卷"
    echo ""
    echo "示例:"
    echo "  ./start.sh mock                         # Mock 模式快速预览"
    echo "  ./start.sh full                         # 完整前后端联调"
    echo "  ./start.sh connect http://192.168.1.100:8080  # 连接远程后端"
    echo "  ./start.sh dev                          # 本地开发 (后端+前端)"
    echo "  ./start.sh stop                         # 停止所有服务"
    echo ""
}

cmd_mock() {
    echo -e "${GREEN}启动 Mock 模式前端...${NC}"
    echo -e "${BLUE}访问地址: http://localhost:8081${NC}"
    docker compose --profile mock up -d --build
    echo -e "${GREEN}服务启动中，可运行 ./start.sh logs frontend-mock 查看日志${NC}"
}

cmd_full() {
    echo -e "${GREEN}启动完整系统 (MySQL + Backend + Frontend)...${NC}"
    echo -e "${BLUE}前端访问: http://localhost:8081${NC}"
    echo -e "${BLUE}后端接口: http://localhost:8080/api/patients${NC}"
    docker compose --profile full up -d --build
    echo -e "${YELLOW}等待服务健康检查通过...${NC}"
    echo -e "${GREEN}启动完成!${NC}"
}

cmd_backend() {
    echo -e "${GREEN}启动后端和数据库...${NC}"
    echo -e "${BLUE}后端接口: http://localhost:8080/api/patients${NC}"
    echo -e "${BLUE}本地前端可连接 http://localhost:8080${NC}"
    docker compose --profile backend up -d --build
}

cmd_connect() {
    local BACKEND_URL="$1"
    if [ -z "$BACKEND_URL" ]; then
        echo -e "${RED}错误: 请指定后端地址${NC}"
        echo "用法: ./start.sh connect http://后端IP:端口"
        exit 1
    fi

    echo -e "${GREEN}启动前端并连接到: $BACKEND_URL${NC}"

    CONNECT_PROXY_FILE="$(mktemp)"
    cat > "$CONNECT_PROXY_FILE" <<EOF
server {
    listen 80;
    server_name localhost;
    root /usr/share/nginx/html;
    index index.html;

    location / {
        try_files \$uri \$uri/ /index.html;
    }

    location /app-config.js {
        alias /usr/share/nginx/html/app-config.js;
        add_header Cache-Control "no-cache, no-store, must-revalidate";
    }

    location /api/ {
        proxy_pass ${BACKEND_URL}/api/;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
    }
}
EOF

    CONFIG_DIR="$(mktemp -d)"
    cat > "$CONFIG_DIR/app-config.js" <<EOF
window.APP_CONFIG = {
  USE_MOCK: false,
  API_BASE_URL: "/api"
};
EOF

    docker rm -f glaucoma-connect 2>/dev/null || true
    docker build -t glaucoma-frontend:latest ./frontend-user
    docker run -d --name glaucoma-connect \
        -p 8081:80 \
        -e USE_MOCK=false \
        -e API_BASE_URL=/api \
        -e BACKEND_URL="$BACKEND_URL" \
        glaucoma-frontend:latest

    rm -rf "$CONFIG_DIR" "$CONNECT_PROXY_FILE"
    echo -e "${BLUE}前端访问: http://localhost:8081${NC}"
    echo -e "${GREEN}启动完成!${NC}"
}

wait_for_backend() {
    local max_wait=60
    local waited=0
    echo -n "等待后端启动 "
    until curl -s http://localhost:8080/api/patients/health > /dev/null 2>&1; do
        if [ $waited -ge $max_wait ]; then
            echo ""
            echo -e "${RED}后端启动超时!${NC}"
            return 1
        fi
        echo -n "."
        sleep 2
        waited=$((waited+2))
    done
    echo ""
    echo -e "${GREEN}后端已就绪!${NC}"
}

cmd_dev() {
    echo -e "${GREEN}启动本地开发模式...${NC}"

    if ! command -v java >/dev/null 2>&1; then
        echo -e "${RED}错误: 未找到 Java，请安装 JDK 17+${NC}"
        exit 1
    fi
    if ! command -v npm >/dev/null 2>&1; then
        echo -e "${RED}错误: 未找到 npm，请安装 Node.js 20+${NC}"
        exit 1
    fi

    echo -e "${YELLOW}请确保 MySQL 已在 localhost:3306 启动，或先运行 ./start.sh backend${NC}"
    echo ""

    echo -e "${BLUE}启动后端服务...${NC}"
    cd backend

    if [ ! -d "target" ] || [ ! -f "target/glaucoma-0.0.1-SNAPSHOT.jar" ]; then
        echo "首次运行，构建后端..."
        mvn package -DskipTests -B
    fi

    MYSQL_HOST=localhost MYSQL_PORT=3306 MYSQL_DB=glaucoma_viz MYSQL_USER=root MYSQL_PASSWORD=root123 \
        java -jar target/*.jar > ../backend.log 2>&1 &
    BACKEND_PID=$!
    echo "后端 PID: $BACKEND_PID (日志: backend.log)"
    cd ..

    wait_for_backend

    echo -e "${BLUE}启动前端开发服务器...${NC}"
    cd frontend-user

    cat > public/app-config.js <<EOF
window.APP_CONFIG = {
  USE_MOCK: false,
  API_BASE_URL: "/api"
};
EOF

    if [ ! -d "node_modules" ]; then
        echo "首次运行，安装前端依赖..."
        npm install
    fi

    echo ""
    echo -e "${GREEN}服务启动中!${NC}"
    echo -e "${BLUE}前端开发地址: http://localhost:5173${NC}"
    echo -e "${BLUE}后端接口: http://localhost:8080/api/patients${NC}"
    echo ""
    echo -e "${YELLOW}按 Ctrl+C 停止前端，后端 PID: $BACKEND_PID (可用 kill $BACKEND_PID 停止)${NC}"

    npm run dev

    kill $BACKEND_PID 2>/dev/null || true
}

cmd_dev_mock() {
    echo -e "${GREEN}启动本地前端 Mock 开发模式...${NC}"
    cd frontend-user

    cat > public/app-config.js <<EOF
window.APP_CONFIG = {
  USE_MOCK: true,
  API_BASE_URL: "/api"
};
EOF

    if [ ! -d "node_modules" ]; then
        npm install
    fi

    echo ""
    echo -e "${BLUE}前端开发地址: http://localhost:5173 (Mock 模式)${NC}"
    npm run dev
}

cmd_stop() {
    echo -e "${YELLOW}停止所有 Docker 服务...${NC}"
    docker compose --profile mock --profile full --profile backend down 2>/dev/null || true
    docker rm -f glaucoma-connect 2>/dev/null || true
    echo -e "${GREEN}已停止所有服务${NC}"
}

cmd_status() {
    echo -e "${BLUE}=== 服务状态 ===${NC}"
    docker compose ps 2>/dev/null
    docker ps --filter "name=glaucoma-connect" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}" 2>/dev/null || true
}

cmd_logs() {
    local SVC="$1"
    if [ -z "$SVC" ]; then
        docker compose --profile mock --profile full --profile backend logs -f --tail=100
    else
        case "$SVC" in
            mysql|backend|frontend-mock|frontend-full)
                docker compose logs -f --tail=100 "$SVC"
                ;;
            *)
                echo -e "${RED}未知服务: $SVC${NC}"
                echo "可用服务: mysql, backend, frontend-mock, frontend-full"
                exit 1
                ;;
        esac
    fi
}

cmd_rebuild() {
    echo -e "${YELLOW}重新构建镜像...${NC}"
    docker compose build --no-cache
    echo -e "${GREEN}构建完成${NC}"
}

cmd_clean() {
    echo -e "${RED}停止服务并清理数据卷 (此操作将删除数据库数据)...${NC}"
    read -p "确认? (y/N): " confirm
    if [ "$confirm" = "y" ] || [ "$confirm" = "Y" ]; then
        docker compose --profile mock --profile full --profile backend down -v 2>/dev/null || true
        docker rm -f glaucoma-connect 2>/dev/null || true
        echo -e "${GREEN}已清理${NC}"
    else
        echo "已取消"
    fi
}

case "${1:-}" in
    mock)
        cmd_mock
        ;;
    full)
        cmd_full
        ;;
    backend)
        cmd_backend
        ;;
    connect)
        cmd_connect "$2"
        ;;
    dev)
        cmd_dev
        ;;
    dev-mock)
        cmd_dev_mock
        ;;
    stop)
        cmd_stop
        ;;
    status)
        cmd_status
        ;;
    logs)
        cmd_logs "$2"
        ;;
    rebuild)
        cmd_rebuild
        ;;
    clean)
        cmd_clean
        ;;
    *)
        usage
        exit 1
        ;;
esac
