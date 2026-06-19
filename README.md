# 青光眼数据可视化系统

专注于青光眼临床数据分析的交互式可视化平台，支持热力图、散点图、平行坐标图、网络图四视图联动分析。

## 技术栈

| 层级 | 技术 |
|------|------|
| 前端 | Vue 3、Vite、Pinia、D3.js v7、Element Plus、SCSS |
| 后端 | Spring Boot 3.2、MyBatis-Plus、MySQL 8、Spring Boot Actuator |
| 部署 | Docker、Docker Compose（多场景 profiles + 健康检查） |

## 快速开始

### Docker 一键启动（推荐）

使用项目根目录的 `start.sh` 脚本一键启动不同场景，支持 Windows、macOS（含 M 系列芯片）、Linux 跨平台运行。

```bash
# 查看所有可用命令
./start.sh help

# Mock 模式（仅前端，使用内置模拟数据，无需后端/数据库，快速预览 UI）
./start.sh mock

# 完整模式（MySQL + 后端 + 前端，连接真实后端 API，自动健康检查等待）
./start.sh full

# 仅后端模式（MySQL + 后端，供本地前端开发调试连接）
./start.sh backend

# 查看服务状态
./start.sh status

# 查看日志
./start.sh logs

# 停止服务
./start.sh stop

# 停止并清理容器
./start.sh down
```

启动完成后：
- **Mock 模式**: http://localhost:8081
- **完整模式**: http://localhost:8081（前端自动等待后端就绪后才提供服务）
- **后端 API**: http://localhost:8080
- **健康检查**: http://localhost:8080/actuator/health

### 端口与配置自定义

如需修改端口或数据库密码，复制 `.env.example` 为 `.env` 并按需修改：

```bash
cp .env.example .env
# 编辑 .env 文件
```

可配置项包括：`FRONTEND_PORT`、`BACKEND_PORT`、`MYSQL_PORT`、`MYSQL_PASSWORD` 等。

### 本地开发模式（不使用 Docker）

**环境要求**：Node.js 18+、Java 17、MySQL 8.0

1. 创建数据库并导入数据（schema.sql 含建库建表）：
```bash
mysql -u root -p < backend/src/main/resources/schema.sql
mysql -u root -p glaucoma_viz < backend/src/main/resources/data.sql
```

2. 启动后端：
```bash
cd backend
mvn spring-boot:run
```

3. 启动前端（开发模式）：
```bash
cd frontend-user
npm install

# Mock 模式（无需后端，使用模拟数据）
VITE_USE_MOCK=true npm run dev

# 连接本地真实后端
VITE_USE_MOCK=false npm run dev
```

开发模式访问 http://localhost:5173，Vite 会将 `/api` 代理到后端 8080 端口。

## 环境切换机制

通过环境变量 `VITE_USE_MOCK` 控制前端数据源，**无需修改任何代码**：

| 环境变量值 | 效果 |
|-----------|------|
| `VITE_USE_MOCK=true` | 使用前端内置模拟数据（mockData.js） |
| `VITE_USE_MOCK=false` | 调用真实后端 API `/api/*` |

- **Docker 构建时**：通过 docker-compose build arg 自动注入
- **本地开发时**：通过命令行环境变量或 `.env.development` 文件配置

## 服务说明

| 服务 | 地址 | 说明 |
|------|------|------|
| 前端 | http://localhost:8081（Docker）/ http://localhost:5173（dev） | 可视化主界面 |
| 后端 API | http://localhost:8080 | Spring Boot REST API |
| 健康检查 | http://localhost:8080/actuator/health | 后端存活状态（供 Docker 健康检查用） |
| MySQL | localhost:3306 | 数据库（root/root123） |

## 使用说明

- **无需登录**：直接访问前端地址即可使用
- **启动顺序自动化**：Docker 完整模式下，容器会自动按 MySQL → 后端 → 前端顺序等待就绪，无需手动控制启动顺序

### 常见问题

- **Docker 构建失败（如 exec format error）**：项目已支持 Windows / macOS M 系列 / Linux 跨平台，可尝试 `docker builder prune -f` 后重新构建
- **前端无法访问后端**：完整模式下脚本会自动等待后端健康检查通过才启动前端；本地开发模式下确保后端已启动且 Vite 代理正确配置
- **切换模式后数据没更新**：重新运行对应启动命令时添加 `--build` 强制重新构建（脚本已默认带 --build）

## 功能特性

- **四视图联动**：热力图、散点图、平行坐标图、网络图共享患者筛选状态，支持复合筛选（交集逻辑）
- **热力图**：症状×青光眼类型矩阵，单元格/行/列点击筛选，金色脉动选中效果
- **散点图**：X/Y 轴可切换（眼压、杯盘比、年龄、RNFL、角膜厚度），矩形框选，点形状编码性别、大小编码年龄
- **平行坐标图**：多轴刷选、轴线动态增减、线条粗细编码家族史
- **网络图**：力导向布局，节点拖拽、双击折叠/展开，边悬停显示共现频次与患者数

## 接口约定

前后端接口约定保持稳定，字段结构与前端 mock 数据完全一致：

- `GET /api/patients` → `{ code: 200, data: PatientVO[] }`
- `GET /api/patients/heatmap` → `{ code: 200, data: HeatmapCellVO[] }`
- `GET /api/patients/network` → `{ code: 200, data: { nodes: NetworkNode[], edges: NetworkEdge[] } }`

详见 [docs/frontend-api.md](file:///Users/gaobo/repositories/gitlab/评审项目/project/gsb-0619/label-02824-工程化-1/Earth/docs/frontend-api.md)。

## 项目结构

```
├── backend/                 # Spring Boot 后端
│   ├── src/main/java/       # Controller、Service、Entity、Mapper
│   └── src/main/resources/  # schema.sql、data.sql、application.yml
├── frontend-user/           # Vue 3 前端
│   ├── src/
│   │   ├── api/             # glaucoma.js（API 层）、mockData.js
│   │   ├── store/           # Pinia 状态（glaucoma.js）
│   │   ├── views/            # GlaucomaDashboard.vue
│   │   └── components/      # HeatmapView、ScatterView、ParallelView、NetworkView
│   ├── Dockerfile           # 多阶段构建，支持构建参数注入 VITE_USE_MOCK
│   └── docker-entrypoint.sh # 容器入口，启动前自动等待后端健康检查
├── docs/                    # 设计文档、接口文档
├── docker-compose.yml       # 多场景 compose 配置（mock/full/backend profiles）
├── start.sh                 # 一键启动脚本
├── .env.example             # 环境变量配置模板
└── README.md
```

更多技术细节见 `docs/project_design.md` 与 `docs/frontend-api.md`。
