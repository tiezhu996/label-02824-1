/**
 * 青光眼数据 API 层
 * 通过环境变量 VITE_USE_MOCK 控制数据源，无需修改代码
 *   - VITE_USE_MOCK=true  使用前端 Mock 数据
 *   - VITE_USE_MOCK=false 调用真实后端
 * 通过 VITE_API_BASE_URL 配置后端基础路径，默认 /api（走 Nginx/Vite 代理）
 *
 * 后端接口规范（保持不变）:
 * GET /api/patients          -> 返回 { code: 200, data: Patient[] }
 * GET /api/patients/heatmap  -> 返回 { code: 200, data: HeatmapCell[] }
 * GET /api/patients/network  -> 返回 { code: 200, data: { nodes: Node[], edges: Edge[] } }
 * GET /api/patients/stats    -> 返回 { code: 200, data: Stats }
 */
import axios from 'axios'
import { generatePatients } from './mockData.js'

const USE_MOCK = String(import.meta.env.VITE_USE_MOCK ?? 'true').toLowerCase() === 'true'
const API_BASE_URL = import.meta.env.VITE_API_BASE_URL || '/api'
const http = axios.create({ baseURL: API_BASE_URL, timeout: 10000 })

// Mock 数据缓存（保证多次调用数据一致）
let cachedPatients = null
function getMockPatients() {
  if (!cachedPatients) cachedPatients = generatePatients(200)
  return cachedPatients
}

/**
 * 获取全部患者数据
 * @returns {Promise<Array>} 患者列表
 */
export async function fetchPatients() {
  if (USE_MOCK) {
    return getMockPatients()
  }
  const res = await http.get('/patients')
  return res.data.data
}

/**
 * 获取热力图聚合数据
 * @returns {Promise<Array>} { glaucomaType, symptom, count, total }[]
 */
export async function fetchHeatmapData() {
  if (USE_MOCK) {
    const patients = getMockPatients()
    const map = {}
    const typeTotals = {}
    patients.forEach(p => {
      typeTotals[p.glaucomaType] = (typeTotals[p.glaucomaType] || 0) + 1
      p.symptoms.forEach(s => {
        const key = `${p.glaucomaType}||${s}`
        map[key] = (map[key] || 0) + 1
      })
    })
    return Object.entries(map).map(([key, count]) => {
      const [glaucomaType, symptom] = key.split('||')
      return { glaucomaType, symptom, count, total: typeTotals[glaucomaType] }
    })
  }
  const res = await http.get('/patients/heatmap')
  return res.data.data
}

/**
 * 获取网络图数据
 * @returns {Promise<{nodes: Array, edges: Array}>}
 */
export async function fetchNetworkData() {
  if (USE_MOCK) {
    const patients = getMockPatients()
    const nodeMap = {}
    const edgeMap = {}

    function addNode(name, type) {
      if (!nodeMap[name]) nodeMap[name] = { id: name, name, type, count: 0 }
      nodeMap[name].count++
    }
    function addEdge(source, target) {
      const key = [source, target].sort().join('||')
      if (!edgeMap[key]) edgeMap[key] = { source, target, weight: 0 }
      edgeMap[key].weight++
    }

    patients.forEach(p => {
      addNode(p.glaucomaType, 'diagnosis')
      p.symptoms.forEach(s => {
        addNode(s, 'symptom')
        addEdge(p.glaucomaType, s)
        // 症状之间的共现
        p.symptoms.forEach(s2 => {
          if (s < s2) addEdge(s, s2)
        })
      })
      p.medications.forEach(m => {
        addNode(m, 'medication')
        addEdge(p.glaucomaType, m)
        p.symptoms.forEach(s => addEdge(m, s))
      })
      p.complications.forEach(c => {
        addNode(c, 'complication')
        addEdge(p.glaucomaType, c)
        p.medications.forEach(m => addEdge(c, m))
      })
    })

    return {
      nodes: Object.values(nodeMap),
      edges: Object.values(edgeMap).filter(e => e.weight >= 3)
    }
  }
  const res = await http.get('/patients/network')
  return res.data.data
}
