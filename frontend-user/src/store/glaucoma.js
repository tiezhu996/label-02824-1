import { defineStore } from 'pinia'
import { ref, computed } from 'vue'
import { fetchPatients, fetchHeatmapData, fetchNetworkData } from '../api/glaucoma.js'

/**
 * 全局青光眼数据 Store
 * 管理患者数据、筛选状态、视图联动
 */
export const useGlaucomaStore = defineStore('glaucoma', () => {
  // ===== 原始数据 =====
  const patients = ref([])
  const heatmapRaw = ref([])
  const networkRaw = ref({ nodes: [], edges: [] })
  const loading = ref(false)

  // ===== 筛选状态 =====
  // 每个视图维护自己的选中患者ID集合，最终取交集
  const heatmapSelection = ref(null)   // Set<id> | null
  const scatterSelection = ref(null)   // Set<id> | null
  const parallelSelection = ref(null)  // Set<id> | null
  const networkSelection = ref(null)   // Set<id> | null

  // 悬停高亮（临时，不参与筛选交集）
  const hoveredPatientIds = ref(null)  // Set<id> | null
  const hoverSource = ref(null)        // 'heatmap' | 'scatter' | 'parallel' | 'network'

  // ===== 颜色映射 =====
  const typeColorMap = ref({})
  const TYPE_COLORS = [
    '#4fc3f7', '#81c784', '#ffb74d', '#ce93d8',
    '#ef5350', '#ffd54f', '#4db6ac', '#ff8a65',
    '#90a4ae', '#a1887f', '#7986cb', '#aed581'
  ]

  // ===== 计算属性 =====
  const activeSelections = computed(() => {
    const sets = [heatmapSelection.value, scatterSelection.value, parallelSelection.value, networkSelection.value].filter(s => s !== null)
    return sets
  })

  /** 当前选中的患者ID集合（所有视图筛选的交集） */
  const selectedPatientIds = computed(() => {
    const sets = activeSelections.value
    if (sets.length === 0) return null // null 表示无筛选，显示全部
    let result = new Set(sets[0])
    for (let i = 1; i < sets.length; i++) {
      result = new Set([...result].filter(id => sets[i].has(id)))
    }
    return result
  })

  /** 当前选中的患者列表 */
  const selectedPatients = computed(() => {
    if (!selectedPatientIds.value) return patients.value
    return patients.value.filter(p => selectedPatientIds.value.has(p.id))
  })

  /** 判断某患者是否被选中 */
  function isSelected(patientId) {
    if (!selectedPatientIds.value) return true
    return selectedPatientIds.value.has(patientId)
  }

  /** 判断某患者是否被悬停高亮 */
  function isHovered(patientId) {
    if (!hoveredPatientIds.value) return false
    return hoveredPatientIds.value.has(patientId)
  }

  // ===== 数据加载 =====
  async function loadData() {
    loading.value = true
    try {
      const [p, h, n] = await Promise.all([
        fetchPatients(),
        fetchHeatmapData(),
        fetchNetworkData()
      ])
      patients.value = p
      heatmapRaw.value = h
      networkRaw.value = n

      // 构建颜色映射
      const types = [...new Set(p.map(pt => pt.glaucomaType))]
      types.forEach((t, i) => {
        typeColorMap.value[t] = TYPE_COLORS[i % TYPE_COLORS.length]
      })
    } finally {
      loading.value = false
    }
  }

  // ===== 筛选操作 =====
  function setHeatmapSelection(ids) {
    heatmapSelection.value = ids ? new Set(ids) : null
  }
  function setScatterSelection(ids) {
    scatterSelection.value = ids ? new Set(ids) : null
  }
  function setParallelSelection(ids) {
    parallelSelection.value = ids ? new Set(ids) : null
  }
  function setNetworkSelection(ids) {
    networkSelection.value = ids ? new Set(ids) : null
  }
  function setHover(ids, source) {
    hoveredPatientIds.value = ids ? new Set(ids) : null
    hoverSource.value = source || null
  }
  function clearAllSelections() {
    heatmapSelection.value = null
    scatterSelection.value = null
    parallelSelection.value = null
    networkSelection.value = null
    hoveredPatientIds.value = null
    hoverSource.value = null
  }

  /** 获取符合条件的患者ID列表 */
  function getPatientIdsByFilter(filterFn) {
    return patients.value.filter(filterFn).map(p => p.id)
  }

  return {
    patients, heatmapRaw, networkRaw, loading,
    typeColorMap, TYPE_COLORS,
    selectedPatientIds, selectedPatients,
    hoveredPatientIds, hoverSource,
    heatmapSelection, scatterSelection, parallelSelection, networkSelection,
    isSelected, isHovered,
    loadData,
    setHeatmapSelection, setScatterSelection, setParallelSelection, setNetworkSelection,
    setHover, clearAllSelections, getPatientIdsByFilter
  }
})
