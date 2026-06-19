# 青光眼数据可视化系统 - 项目设计文档

## 1. 系统架构

```mermaid
flowchart TD
    subgraph Frontend["frontend-user (Vue 3 + Vite)"]
        A[App.vue] --> B[GlaucomaDashboard.vue]
        B --> C[HeatmapView.vue]
        B --> D[ScatterView.vue]
        B --> E[ParallelView.vue]
        B --> F[NetworkView.vue]
        B --> G[Pinia Store - useGlaucomaStore]
        G --> H[API Layer - api/glaucoma.js]
        H --> I[Mock Server / Real Backend]
    end

    subgraph Backend["backend (Spring Boot 3)"]
        J[PatientController] --> K[PatientService]
        K --> L[PatientMapper]
        L --> M[(MySQL 8.0)]
    end

    I -.-> J
```

## 2. 布局说明

- **左侧 33.33%**：占位区，仅显示系统标题
- **右侧 66.67%**：2×2 网格，四视图均等分布
- **无滚动条**：`overflow: hidden`，固定尺寸
- **重置按钮**：有筛选时浮动显示于右上角

## 3. ER 图

```mermaid
erDiagram
    PATIENT {
        bigint id PK
        varchar name
        int age
        varchar gender
        varchar glaucoma_type
        float iop
        float cup_disc_ratio
        float rnfl_thickness
        float corneal_thickness
        tinyint family_history
        datetime created_at
    }
    PATIENT_SYMPTOM {
        bigint id PK
        bigint patient_id FK
        varchar symptom_name
    }
    PATIENT_MEDICATION {
        bigint id PK
        bigint patient_id FK
        varchar medication_name
    }
    PATIENT_COMPLICATION {
        bigint id PK
        bigint patient_id FK
        varchar complication_name
    }
    PATIENT ||--o{ PATIENT_SYMPTOM : has
    PATIENT ||--o{ PATIENT_MEDICATION : uses
    PATIENT ||--o{ PATIENT_COMPLICATION : has
```

## 4. 接口清单

### PatientController (`/api/patients`)

| Method | Path | Description |
|--------|------|-------------|
| GET | `/api/patients` | 获取所有患者完整数据（含 symptoms、medications、complications） |
| GET | `/api/patients/heatmap` | 获取热力图聚合数据（类型×症状频次） |
| GET | `/api/patients/network` | 获取网络图节点和边数据（边权重≥3） |

## 5. 四视图联动机制

- **筛选状态**：每个视图维护自己的 `selection` 集合
- **交集逻辑**：`selectedPatientIds` = 各视图 selection 的交集
- **悬停联动**：`hoveredPatientIds` 临时高亮，不参与筛选
- **复合筛选**：多视图连续操作取交集

## 6. UI/UX 规范

- 主色调: `#1a237e` (深蓝)
- 高亮色: `#FFD700` (金色)
- 背景色: `#0d1117` (深色背景)
- 卡片背景: `#161b22`
- 字体: `'Inter', 'PingFang SC', 'Microsoft YaHei', sans-serif`
- 卡片圆角: `8px`
- 间距基准: `8px`
- 选中反馈: 金色脉动光晕（热力图、网络图）

## 7. Docker 跨平台

- Dockerfile 使用 `$BUILDPLATFORM` / `$TARGETPLATFORM` 实现 Windows、macOS M 系列、Linux 通用构建
- 基础镜像：`eclipse-temurin:17-jre`（非 alpine，支持 arm64）
