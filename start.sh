#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# -----------------------------------------------------------------------------
# 帮助信息
# -----------------------------------------------------------------------------
show_help() {
    cat <<EOF
${BLUE}青光眼可视化项目 - 一键启动脚本${NC}

用法: ./start.sh [命令]

命令:
  ${GREEN}mock${NC}       启动 Mock 模式（仅前端，使用内置模拟数据）
  ${GREEN}full${NC}       启动完整模式（前后端 + MySQL，使用真实后端）
  ${GREEN}backend${NC}    仅启动后端 + MySQL（用于后端开发调试）
  ${GREEN}dev${NC}        本地开发模式（不使用 Docker，需手动启动前后端）
  ${GREEN}stop${NC}       停止所有服务
  ${GREEN}down${NC}       停止并删除容器、数据卷（会清空数据库数据）
  ${GREEN}restart${NC}    重启服务
  ${GREEN}logs${NC}       查看服务日志
  ${GREEN}status${NC}     查看服务状态
  ${GREEN}ps${NC}         同 status
  ${GREEN}help${NC}       显示此帮助信息

端口配置:
  前端: http://localhost:\${FRONTEND_PORT:-8081}
  后端: http://localhost:\${BACKEND_PORT:-8080}
  MySQL: localhost:\${MYSQL_PORT:-3306}

示例:
  ./start.sh mock       # 快速预览 UI，无需后端
  ./start.sh full       # 完整环境，连接真实后端
  ./start.sh backend    # 只启动后端供本地前端调试
EOF
}

# -----------------------------------------------------------------------------
# 加载 .env 文件
# -----------------------------------------------------------------------------
load_env() {
    if [ -f .env ]; then
        set -a
        source .env
        set +a
    fi
}

# -----------------------------------------------------------------------------
# 等待服务就绪
# -----------------------------------------------------------------------------
wait_for_url() {
    local url="$1"
    local name="$2"
    local max_retries="${3:-30}"
    local retry=0

    echo -e "${YELLOW}等待 $name 就绪...${NC}"
    while [ $retry -lt $max_retries ]; do
        if curl -sf "$url" > /dev/null 2>&1; then
            echo -e "${GREEN}$name 已就绪!${NC}"
            return 0
        fi
        retry=$((retry + 1))
        sleep 2
    done
    echo -e "${RED}$name 启动超时，请检查日志${NC}"
    return 1
}

# -----------------------------------------------------------------------------
# Mock 模式：仅前端
# -----------------------------------------------------------------------------
cmd_mock() {
    echo -e "${BLUE}=== 启动 Mock 模式（仅前端 + 模拟数据）===${NC}"
    export USE_MOCK=true
    docker compose --profile mock up -d --build
    echo ""
    echo -e "${GREEN}Mock 模式启动完成!${NC}"
    echo -e "访问地址: ${BLUE}http://localhost:${FRONTEND_PORT:-8081}${NC}"
    echo -e "${YELLOW}提示: 此模式使用前端内置模拟数据，无需启动后端${NC}"
}

# -----------------------------------------------------------------------------
# 完整模式：前后端 + 数据库
# -----------------------------------------------------------------------------
cmd_full() {
    echo -e "${BLUE}=== 启动完整模式（MySQL + 后端 + 前端）===${NC}"
    export USE_MOCK=false
    docker compose --profile full up -d --build
    echo ""
    wait_for_url "http://localhost:${BACKEND_PORT:-8080}/actuator/health" "后端服务" 40
    echo ""
    echo -e "${GREEN}完整模式启动完成!${NC}"
    echo -e "前端地址: ${BLUE}http://localhost:${FRONTEND_PORT:-8081}${NC}"
    echo -e "后端地址: ${BLUE}http://localhost:${BACKEND_PORT:-8080}${NC}"
    echo -e "健康检查: ${BLUE}http://localhost:${BACKEND_PORT:-8080}/actuator/health${NC}"
}

# -----------------------------------------------------------------------------
# 仅后端模式
# -----------------------------------------------------------------------------
cmd_backend() {
    echo -e "${BLUE}=== 启动后端服务（MySQL + 后端）===${NC}"
    docker compose --profile backend up -d --build
    echo ""
    wait_for_url "http://localhost:${BACKEND_PORT:-8080}/actuator/health" "后端服务" 40
    echo ""
    echo -e "${GREEN}后端服务启动完成!${NC}"
    echo -e "后端地址: ${BLUE}http://localhost:${BACKEND_PORT:-8080}${NC}"
    echo -e "健康检查: ${BLUE}http://localhost:${BACKEND_PORT:-8080}/actuator/health${NC}"
    echo -e "${YELLOW}提示: 可配合本地开发前端运行 'npm run dev' 使用${NC}"
}

# -----------------------------------------------------------------------------
# 停止服务
# -----------------------------------------------------------------------------
cmd_stop() {
    echo -e "${BLUE}=== 停止所有服务 ===${NC}"
    docker compose --profile mock --profile full --profile backend stop
    echo -e "${GREEN}所有服务已停止${NC}"
}

# -----------------------------------------------------------------------------
# 停止并删除
# -----------------------------------------------------------------------------
cmd_down() {
    echo -e "${YELLOW}=== 停止并删除所有容器、网络（数据卷保留）===${NC}"
    docker compose --profile mock --profile full --profile backend down
    echo -e "${GREEN}清理完成${NC}"
    echo -e "${YELLOW}如需清空数据库数据，手动执行: docker volume rm earth_mysql_data${NC}"
}

# -----------------------------------------------------------------------------
# 重启服务
# -----------------------------------------------------------------------------
cmd_restart() {
    echo -e "${BLUE}=== 重启服务 ===${NC}"
    cmd_stop
    echo ""
    sleep 2
    if [ -n "$2" ]; then
        case "$2" in
            mock|full|backend)
                "cmd_$2"
                ;;
            *)
                echo -e "${RED}未知模式: $2${NC}"
                exit 1
                ;;
        esac
    else
        echo -e "${YELLOW}请指定重启模式: ./start.sh restart [mock|full|backend]${NC}"
    fi
}

# -----------------------------------------------------------------------------
# 查看日志
# -----------------------------------------------------------------------------
cmd_logs() {
    docker compose --profile mock --profile full --profile backend logs -f --tail=100 "$2"
}

# -----------------------------------------------------------------------------
# 查看状态
# -----------------------------------------------------------------------------
cmd_status() {
    echo -e "${BLUE}=== 服务状态 ===${NC}"
    docker compose --profile mock --profile full --profile backend ps
}

# -----------------------------------------------------------------------------
# 本地开发模式提示
# -----------------------------------------------------------------------------
cmd_dev() {
    cat <<EOF
${BLUE}=== 本地开发模式（不使用 Docker）===${NC}

${YELLOW}前置条件:${NC}
  1. 确保本机已启动 MySQL 并已执行 schema.sql 和 data.sql 初始化
  2. 数据库配置可通过环境变量覆盖，默认读取 backend/src/main/resources/application.yml

${GREEN}启动后端:${NC}
  cd backend
  # 方式一：使用 IDE 运行 GlaucomaApplication.java
  # 方式二：命令行运行
  mvn spring-boot:run

${GREEN}启动前端:${NC}
  cd frontend-user
  npm install

  # Mock 模式（无需后端）
  VITE_USE_MOCK=true npm run dev

  # 连接本地后端
  VITE_USE_MOCK=false npm run dev

${BLUE}环境变量配置:${NC}
  VITE_USE_MOCK=true   -> 前端使用模拟数据
  VITE_USE_MOCK=false  -> 前端调用 http://localhost:8080 后端 API
EOF
}

# -----------------------------------------------------------------------------
# 主入口
# -----------------------------------------------------------------------------
load_env

case "${1:-help}" in
    mock)
        cmd_mock
        ;;
    full)
        cmd_full
        ;;
    backend)
        cmd_backend
        ;;
    dev)
        cmd_dev
        ;;
    stop)
        cmd_stop
        ;;
    down)
        cmd_down
        ;;
    restart)
        cmd_restart "$@"
        ;;
    logs)
        cmd_logs "$@"
        ;;
    status|ps)
        cmd_status
        ;;
    help|--help|-h)
        show_help
        ;;
    *)
        echo -e "${RED}未知命令: $1${NC}"
        echo ""
        show_help
        exit 1
        ;;
esac
