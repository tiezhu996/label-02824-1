/**
 * 青光眼数据 API 层
 * 通过 window.APP_CONFIG 控制 Mock/真实后端切换，无需改代码
 *
 * 后端接口规范:
 * GET /api/patients          -> 返回 { code: 200, data: Patient[] }
 * GET /api/patients/heatmap  -> 返回 { code: 200, data: HeatmapCell[] }
 * GET /api/patients/network  -> 返回 { code: 200, data: { nodes: Node[], edges: Edge[] } }
 *
 * 运行时配置 (window.APP_CONFIG):
 *   USE_MOCK: boolean - 是否使用Mock数据
 *   API_BASE_URL: string - API基础路径，默认 '/api'
 */
import axios from 'axios'
import { generatePatients } from './mockData.js'

const config = window.APP_CONFIG || { USE_MOCK: true, API_BASE_URL: '/api' }
const USE_MOCK = config.USE_MOCK
const API_BASE_URL = config.API_BASE_URL || '/api'

const http = axios.create({ baseURL: API_BASE_URL, timeout: 10000 })

let cachedPatients = null
function getMockPatients() {
  if (!cachedPatients) cachedPatients = generatePatients(200)
  return cachedPatients
}

export async function fetchPatients() {
  if (USE_MOCK) {
    return getMockPatients()
  }
  const res = await http.get('/patients')
  return res.data.data
}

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
