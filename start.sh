#!/bin/bash
set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

show_help() {
    echo -e "${BLUE}青光眼数据可视化平台 - 一键启动脚本${NC}"
    echo ""
    echo "用法: ./start.sh [命令] [选项]"
    echo ""
    echo "命令:"
    echo "  mock              启动 Mock 模式（仅前端，无需后端和数据库）"
    echo "  real              启动完整模式（前端 + 后端 + 数据库，真实接口）"
    echo "  dev               开发模式（本地前后端分别启动，热重载）"
    echo "  stop              停止所有服务"
    echo "  down              停止并删除容器、数据卷"
    echo "  status            查看服务状态"
    echo "  logs              查看服务日志"
    echo "  rebuild           重新构建并启动"
    echo "  help              显示此帮助信息"
    echo ""
    echo "选项:"
    echo "  -b, --build       强制重新构建镜像"
    echo "  -d, --detach      后台运行（默认前台）"
    echo ""
    echo "示例:"
    echo "  ./start.sh mock           # Mock 模式快速启动"
    echo "  ./start.sh real -d        # 完整模式后台启动"
    echo "  ./start.sh dev            # 开发模式（需本地安装 node/maven）"
    echo ""
}

check_docker() {
    if ! command -v docker &> /dev/null; then
        echo -e "${RED}错误: 未找到 docker，请先安装 Docker${NC}"
        exit 1
    fi
    if ! command -v docker-compose &> /dev/null && ! docker compose version &> /dev/null; then
        echo -e "${RED}错误: 未找到 docker-compose，请先安装 Docker Compose${NC}"
        exit 1
    fi
}

docker_compose() {
    if docker compose version &> /dev/null; then
        docker compose "$@"
    else
        docker-compose "$@"
    fi
}

wait_for_service() {
    local name=$1
    local url=$2
    local max_wait=${3:-60}
    local waited=0
    echo -n "等待 $name 就绪..."
    while [ $waited -lt $max_wait ]; do
        if curl -s -f "$url" > /dev/null 2>&1; then
            echo -e " ${GREEN}就绪${NC}"
            return 0
        fi
        sleep 2
        waited=$((waited + 2))
        echo -n "."
    done
    echo -e " ${RED}超时${NC}"
    return 1
}

start_mock() {
    echo -e "${GREEN}启动 Mock 模式（仅前端，模拟数据）...${NC}"
    local build_args=""
    local up_args=""
    
    if [ "$FORCE_BUILD" = "true" ]; then
        build_args="--build"
    fi
    if [ "$DETACH" = "true" ]; then
        up_args="-d"
    fi
    
    docker_compose -f docker-compose.mock.yml up $build_args $up_args
    
    if [ "$DETACH" = "true" ]; then
        wait_for_service "前端" "http://localhost:8081" 30
        echo ""
        echo -e "${GREEN}========================================${NC}"
        echo -e "${GREEN}Mock 模式启动完成！${NC}"
        echo -e "前端地址: ${BLUE}http://localhost:8081${NC}"
        echo -e "数据模式: ${YELLOW}内置模拟数据${NC}"
        echo -e "${GREEN}========================================${NC}"
    fi
}

start_real() {
    echo -e "${GREEN}启动完整模式（前端 + 后端 + 数据库，真实接口）...${NC}"
    local build_args=""
    local up_args=""
    
    if [ "$FORCE_BUILD" = "true" ]; then
        build_args="--build"
    fi
    if [ "$DETACH" = "true" ]; then
        up_args="-d"
    fi
    
    docker_compose -f docker-compose.yml up $build_args $up_args
    
    if [ "$DETACH" = "true" ]; then
        wait_for_service "数据库" "http://localhost:3306" 60 || true
        wait_for_service "后端" "http://localhost:8080/api/health" 90
        wait_for_service "前端" "http://localhost:8081" 30
        echo ""
        echo -e "${GREEN}========================================${NC}"
        echo -e "${GREEN}完整模式启动完成！${NC}"
        echo -e "前端地址: ${BLUE}http://localhost:8081${NC}"
        echo -e "后端地址: ${BLUE}http://localhost:8080/api/health${NC}"
        echo -e "数据库:   ${BLUE}localhost:3306${NC}"
        echo -e "数据模式: ${YELLOW}真实后端接口${NC}"
        echo -e "${GREEN}========================================${NC}"
    fi
}

start_dev() {
    echo -e "${GREEN}开发模式启动...${NC}"
    echo -e "${YELLOW}注意: 此模式需要本地安装 node.js 和 maven/java17${NC}"
    echo ""
    
    echo -e "${BLUE}[1/3] 启动 MySQL...${NC}"
    docker_compose -f docker-compose.yml up -d mysql
    wait_for_service "数据库" "http://localhost:3306" 60 || true
    
    echo ""
    echo -e "${BLUE}[2/3] 启动后端 (Spring Boot)...${NC}"
    echo -e "${YELLOW}请在新终端运行: cd backend && mvn spring-boot:run${NC}"
    echo ""
    
    echo -e "${BLUE}[3/3] 启动前端 (Vite 开发服务器)...${NC}"
    cd "$SCRIPT_DIR/frontend-user"
    
    if [ ! -d "node_modules" ]; then
        echo "安装前端依赖..."
        npm install --registry=https://registry.npmmirror.com
    fi
    
    echo ""
    echo -e "${GREEN}========================================${NC}"
    echo -e "${GREEN}开发模式准备完成！${NC}"
    echo -e "前端地址: ${BLUE}http://localhost:5173${NC}"
    echo -e "后端地址: ${BLUE}http://localhost:8080${NC}"
    echo -e ""
    echo -e "切换数据模式:"
    echo -e "  Mock 数据: VITE_USE_MOCK=true npm run dev"
    echo -e "  真实接口: VITE_USE_MOCK=false npm run dev"
    echo -e "${GREEN}========================================${NC}"
    echo ""
    
    npm run dev
}

stop_services() {
    echo -e "${YELLOW}停止所有服务...${NC}"
    docker_compose -f docker-compose.yml down --remove-orphans 2>/dev/null || true
    docker_compose -f docker-compose.mock.yml down --remove-orphans 2>/dev/null || true
    echo -e "${GREEN}所有服务已停止${NC}"
}

down_services() {
    echo -e "${YELLOW}停止并删除容器、数据卷...${NC}"
    docker_compose -f docker-compose.yml down -v --remove-orphans 2>/dev/null || true
    docker_compose -f docker-compose.mock.yml down --remove-orphans 2>/dev/null || true
    echo -e "${GREEN}所有服务和数据已清理${NC}"
}

show_status() {
    echo -e "${BLUE}服务状态:${NC}"
    echo ""
    docker_compose -f docker-compose.yml ps 2>/dev/null || true
    docker_compose -f docker-compose.mock.yml ps 2>/dev/null || true
}

show_logs() {
    docker_compose -f docker-compose.yml logs -f --tail=100 2>/dev/null || \
    docker_compose -f docker-compose.mock.yml logs -f --tail=100 2>/dev/null
}

rebuild() {
    echo -e "${YELLOW}重新构建并启动...${NC}"
    FORCE_BUILD=true
    if [ -f "docker-compose.mock.yml" ] && docker_compose -f docker-compose.mock.yml ps 2>/dev/null | grep -q frontend-user; then
        start_mock
    else
        start_real
    fi
}

FORCE_BUILD=false
DETACH=false
COMMAND=""

while [[ $# -gt 0 ]]; do
    case $1 in
        -b|--build)
            FORCE_BUILD=true
            shift
            ;;
        -d|--detach)
            DETACH=true
            shift
            ;;
        -h|--help|help)
            show_help
            exit 0
            ;;
        mock|real|dev|stop|down|status|logs|rebuild)
            COMMAND=$1
            shift
            ;;
        *)
            echo -e "${RED}未知参数: $1${NC}"
            show_help
            exit 1
            ;;
    esac
done

if [ -z "$COMMAND" ]; then
    show_help
    exit 0
fi

check_docker

case $COMMAND in
    mock)
        start_mock
        ;;
    real)
        start_real
        ;;
    dev)
        start_dev
        ;;
    stop)
        stop_services
        ;;
    down)
        down_services
        ;;
    status)
        show_status
        ;;
    logs)
        show_logs
        ;;
    rebuild)
        rebuild
        ;;
esac
