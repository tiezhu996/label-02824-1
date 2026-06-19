# 青光眼数据可视化系统 - 前端接口文档

## 1. 接口概述

前端项目使用 Vue 3 + Pinia + D3.js 构建，目前通过模拟数据运行。后端就绪后，需实现以下 API 端点，前端将通过 `USE_MOCK = false` 切换到真实后端。

## 2. 基础响应格式

所有后端 API 应返回统一的 JSON 格式：

```json
{
  "code": 200,           // 状态码，200 表示成功
  "message": "success",  // 消息，成功时为 "success"
  "data": {}             // 响应数据，根据接口不同而变化
}
```

## 3. 详细接口定义

前端实际使用的接口共 3 个，后端需实现以下端点：

| Method | Path | 说明 |
|--------|------|------|
| GET | `/api/patients` | 患者完整数据 |
| GET | `/api/patients/heatmap` | 热力图聚合数据 |
| GET | `/api/patients/network` | 网络图节点与边 |

### 3.1 获取患者列表

**接口路径**: `GET /api/patients`

**响应数据格式**:

```json
{
  "code": 200,
  "message": "success",
  "data": [
    {
      "id": 1,
      "name": "患者001",
      "age": 65,
      "gender": "男",
      "glaucomaType": "原发性开角型青光眼",
      "iop": 22.5,
      "cupDiscRatio": 0.65,
      "rnflThickness": 72.3,
      "cornealThickness": 540,
      "familyHistory": 1, // 1 表示有家族史，0 表示无
      "symptoms": ["视野缺损", "视力模糊"],
      "medications": ["拉坦前列素", "布林佐胺"],
      "complications": ["白内障"]
    },
    // 更多患者...
  ]
}
```

### 3.2 获取热力图数据

**接口路径**: `GET /api/patients/heatmap`

**响应数据格式**:

```json
{
  "code": 200,
  "message": "success",
  "data": [
    {
      "glaucomaType": "原发性开角型青光眼",
      "symptom": "视野缺损",
      "count": 45,    // 出现该症状的患者数
      "total": 80     // 该类型青光眼的总患者数
    },
    // 更多症状-疾病组合...
  ]
}
```

### 3.3 获取网络图数据

**接口路径**: `GET /api/patients/network`

**响应数据格式**:

```json
{
  "code": 200,
  "message": "success",
  "data": {
    "nodes": [
      {
        "id": "原发性开角型青光眼",
        "name": "原发性开角型青光眼",
        "type": "diagnosis", // 类型：diagnosis, symptom, medication, complication
        "count": 80         // 出现频率
      },
      {
        "id": "视野缺损",
        "name": "视野缺损",
        "type": "symptom",
        "count": 65
      },
      // 更多节点...
    ],
    "edges": [
      {
        "source": "原发性开角型青光眼",
        "target": "视野缺损",
        "weight": 45 // 共现频率
      },
      // 更多边...
    ]
  }
}
```

## 4. 数据类型说明

### 4.1 青光眼类型

前端支持的青光眼类型包括：
- 原发性开角型青光眼
- 闭角型青光眼
- 正常眼压性青光眼
- 青少年型青光眼
- 先天性青光眼
- 继发性青光眼
- 色素性青光眼
- 剥脱性青光眼

### 4.2 症状

前端支持的症状包括：
- 眼痛
- 恶心
- 隧道视力
- 视力模糊
- 光晕
- 视野缺损
- 头痛
- 眼红
- 畏光
- 虹视
- 眼胀
- 夜盲
- 复视
- 流泪
- 干眼

### 4.3 药物

前端支持的药物包括：
- 噻吗洛尔
- 拉坦前列素
- 布林佐胺
- 曲伏前列素
- 毛果芸香碱
- 溴莫尼定
- 多佐胺
- 比马前列素
- 二甲双胍
- 阿司匹林
- 氨氯地平
- 卡替洛尔

### 4.4 并发症

前端支持的并发症包括：
- 白内障
- 糖尿病视网膜病变
- 高血压
- 糖尿病
- 黄斑变性
- 视网膜脱离
- 角膜水肿
- 虹膜炎
- 玻璃体混浊
- 视神经萎缩

## 5. 注意事项

1. **数据量建议**: 患者数据建议控制在 200-500 条以内，以保证前端渲染性能。

2. **响应速度**: 所有 API 响应时间建议控制在 1 秒以内。

3. **数据完整性**: 确保每个患者记录包含完整的字段信息，特别是 `symptoms`、`medications`、`complications` 数组字段。

4. **类型一致性**: 确保 `glaucomaType`、`symptoms`、`medications`、`complications` 中的值与前端支持的类型一致。

5. **字段命名**: 严格按照文档中的字段名进行命名，避免大小写或拼写错误。

## 6. 前端切换到真实后端

将 `frontend-user/src/api/glaucoma.js` 中 `USE_MOCK = false` 即可：

```javascript
const USE_MOCK = false
const http = axios.create({ baseURL: '/api', timeout: 10000 })
```

- **开发模式**：Vite 将 `/api` 代理到 `http://localhost:8080`
- **Docker 部署**：Nginx 将 `/api` 代理到 `http://backend:8080`

## 7. 测试建议

1. 首先测试 `/api/patients` 接口，确保患者数据返回正确。
2. 然后测试 `/api/patients/heatmap` 接口，确保热力图数据计算正确。
3. 最后测试 `/api/patients/network` 接口，确保网络图数据构建正确。

通过以上步骤，后端可以快速适配前端代码，实现完整的青光眼数据可视化系统。