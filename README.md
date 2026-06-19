# 青光眼数据可视化系统

专注于青光眼临床数据分析的交互式可视化平台，支持热力图、散点图、平行坐标图、网络图四视图联动分析。

## 技术栈

| 层级 | 技术 |
|------|------|
| 前端 | Vue 3、Vite、Pinia、D3.js v7、Element Plus、SCSS |
| 后端 | Spring Boot 3.2、MyBatis-Plus、MySQL 8 |
| 部署 | Docker、Docker Compose（多 profile） |

## 快速开始

项目根目录提供 `start.sh` 一键启动脚本，覆盖 Mock、完整联调、外部后端对接、本地开发等场景。

```bash
chmod +x start.sh
./start.sh            # 查看全部命令
```

### 场景一：Mock 模式（仅前端，无需后端/数据库）

适合演示、UI 调试或离线预览，前端使用内置模拟数据。

```bash
./start.sh mock
```

启动后访问 http://localhost:8081 ，前端容器内 `USE_MOCK=true`，所有图表由 `frontend-user/src/api/mockData.js` 即时生成数据。

### 场景二：Full 完整系统（MySQL + Backend + Frontend）

完整前后端联调，按健康检查依次拉起，避免前端启动时后端尚未就绪导致连接失败。

```bash
./start.sh full
```

启动顺序由 `docker-compose.yml` 的 healthcheck 与 `depends_on: condition: service_healthy` 保证：

1. `mysql` 通过 `mysqladmin ping` 健康检查
2. `backend` 等待 MySQL 健康后启动，通过 `/api/patients/health` 健康检查
3. `frontend-full` 等待 backend 健康后启动，并在 entrypoint 中再次轮询 `/api/patients/health` 后才启动 nginx

访问地址：

- 前端 http://localhost:8081
- 后端 API http://localhost:8080/api/patients
- MySQL localhost:3306（root / root123）

### 场景三：Connect 对接外部后端

前端容器代理到任意外部后端地址，适合"前端容器 + 远程/已有后端"的环境。

```bash
./start.sh connect http://192.168.1.100:8080
```

容器启动时会根据传入的 `BACKEND_URL` 渲染 nginx 反向代理配置，并将 `window.APP_CONFIG.USE_MOCK` 设为 `false`。

### 场景四：本地开发

需要本地安装 Node 20+ 和 JDK 17+，并自行准备 MySQL（或先 `./start.sh backend` 拉起数据库与后端容器）。

```bash
./start.sh dev          # 同时跑本地后端 + Vite 开发服务器
./start.sh dev-mock     # 仅 Vite 开发服务器（Mock 数据）
./start.sh backend      # 仅启动 MySQL + Backend 容器
```

开发服务器地址 http://localhost:5173 ，Vite 通过 `vite.config.js` 中的代理把 `/api` 转发到 `localhost:8080`。

### 其他常用命令

```bash
./start.sh status       # 查看服务运行状态
./start.sh logs backend # 查看指定服务日志（mysql / backend / frontend-mock / frontend-full）
./start.sh stop         # 停止所有服务
./start.sh rebuild      # 强制重新构建镜像
./start.sh clean        # 停止服务并清理 MySQL 数据卷（会丢失数据）
```

## 环境配置

### 前端运行时配置

前端通过 `window.APP_CONFIG` 在运行时读取配置，**无需重新构建**即可切换数据源。

| 配置项 | 类型 | 说明 |
|--------|------|------|
| `USE_MOCK` | boolean | `true` 使用前端 Mock 数据，`false` 调用后端 API |
| `API_BASE_URL` | string | API 基础路径，默认 `/api`，可填完整 URL（如跨域调用） |

**Docker 模式**：通过 `docker-compose.yml` 中的环境变量控制，`docker-entrypoint.sh` 启动时动态生成 `app-config.js`。

**本地开发模式**：直接修改 [`frontend-user/public/app-config.js`](frontend-user/public/app-config.js)，保存后浏览器刷新即可生效。

```js
// public/app-config.js
window.APP_CONFIG = {
  USE_MOCK: true,           // 切换为 false 即调用真实后端
  API_BASE_URL: "/api"
};
```

### 前端容器环境变量

| 变量 | 默认值 | 说明 |
|------|--------|------|
| `USE_MOCK` | `true` | 是否使用 Mock 数据 |
| `API_BASE_URL` | `/api` | 浏览器侧 API 路径 |
| `BACKEND_URL` | `http://backend:8080` | nginx 反向代理目标地址，仅在 `USE_MOCK=false` 时生效 |

### 后端环境变量

| 变量 | 默认值 | 说明 |
|------|--------|------|
| `MYSQL_HOST` | `localhost` | MySQL 主机 |
| `MYSQL_PORT` | `3306` | MySQL 端口 |
| `MYSQL_DB` | `glaucoma_viz` | 数据库名 |
| `MYSQL_USER` | `root` | 用户名 |
| `MYSQL_PASSWORD` | `root123` | 密码 |

## 接口规范

后端遵循统一响应结构 `{ code, message, data }`，前端 API 层 [`frontend-user/src/api/glaucoma.js`](frontend-user/src/api/glaucoma.js) 与之严格对齐。

| 路径 | 方法 | 说明 |
|------|------|------|
| `/api/patients` | GET | 全部患者列表（含症状、药物、并发症） |
| `/api/patients/heatmap` | GET | 热力图聚合数据（青光眼类型 × 症状） |
| `/api/patients/network` | GET | 网络图节点与边数据 |
| `/api/patients/health` | GET | 健康检查端点（容器编排使用） |

更多字段定义参考 [`docs/frontend-api.md`](docs/frontend-api.md)。

## 功能特性

- **四视图联动**：热力图、散点图、平行坐标图、网络图共享患者筛选状态，支持复合筛选（交集逻辑）
- **热力图**：症状 × 青光眼类型矩阵，单元格 / 行 / 列点击筛选，金色脉动选中效果
- **散点图**：X / Y 轴可切换（眼压、杯盘比、年龄、RNFL、角膜厚度），矩形框选，点形状编码性别、大小编码年龄
- **平行坐标图**：多轴刷选、轴线动态增减、线条粗细编码家族史
- **网络图**：力导向布局，节点拖拽、双击折叠/展开，边悬停显示共现频次与患者数

## 项目结构

```
├── backend/                       # Spring Boot 后端
│   ├── src/main/java/com/glaucoma/
│   │   ├── controller/            # PatientController（含 health 端点）
│   │   ├── service/               # PatientService
│   │   ├── entity/ mapper/ dto/   # MyBatis-Plus 实体、Mapper、DTO
│   │   └── common/ config/        # Result、全局异常、跨域、MP 配置
│   ├── src/main/resources/        # schema.sql、data.sql、application.yml
│   └── Dockerfile
├── frontend-user/                 # Vue 3 前端
│   ├── public/
│   │   └── app-config.js          # 运行时配置（开发态可直接编辑）
│   ├── src/
│   │   ├── api/                   # glaucoma.js（API 层）、mockData.js
│   │   ├── store/                 # Pinia 状态
│   │   ├── views/ components/     # 看板与四视图组件
│   │   └── styles/
│   ├── nginx.conf.template        # nginx 反向代理模板
│   ├── docker-entrypoint.sh       # 容器启动：注入配置 + 等待后端 + 启动 nginx
│   └── Dockerfile
├── docs/                          # 设计文档与接口文档
├── docker-compose.yml             # 含 mock / full / backend profile
├── start.sh                       # 一键启动脚本
└── README.md
```

## 常见问题

- **Docker 构建失败 / `exec format error`**：项目支持 Windows / macOS（含 Apple Silicon）/ Linux，可执行 `docker builder prune -f` 后重新 `./start.sh rebuild`
- **`./start.sh full` 时前端报 502 / 无法连接后端**：通常是 backend 启动较慢，可执行 `./start.sh logs backend` 查看启动日志；前端 entrypoint 已带最长 60 秒的健康轮询
- **本地开发前端连不上后端**：确认已运行 `./start.sh backend`（或本地后端在 8080 端口），并在 [`public/app-config.js`](frontend-user/public/app-config.js) 中将 `USE_MOCK` 设为 `false`
- **修改 Mock / 真实数据切换不生效**：Docker 模式下需重启容器（`./start.sh stop && ./start.sh mock|full`），本地开发模式刷新浏览器即可

更多技术细节见 [`docs/project_design.md`](docs/project_design.md) 与 [`docs/frontend-api.md`](docs/frontend-api.md)。
