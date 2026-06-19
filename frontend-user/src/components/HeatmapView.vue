<template>
  <div class="heatmap-container" ref="containerRef">
    <svg ref="svgRef" :width="width" :height="height"></svg>
    <div class="tooltip" v-show="tooltip.show" :style="{ left: tooltip.x + 'px', top: tooltip.y + 'px' }">
      <div class="tt-title">{{ tooltip.type }}</div>
      <div class="tt-symptom">{{ tooltip.symptom }}</div>
      <div class="tt-value">频率: {{ tooltip.value }}%</div>
      <div class="tt-count">患者数: {{ tooltip.count }}</div>
    </div>
  </div>
</template>

<script setup>
import { ref, onMounted, watch, nextTick, computed } from 'vue'
import * as d3 from 'd3'
import { useGlaucomaStore } from '../store/glaucoma.js'

const store = useGlaucomaStore()
const containerRef = ref(null)
const svgRef = ref(null)
const width = ref(400)
const height = ref(300)
const tooltip = ref({ show: false, x: 0, y: 0, type: '', symptom: '', value: 0, count: 0 })
const selectedCell = ref(null) // { type, symptom } 记录被点击的单元格

const margin = { top: 8, right: 8, bottom: 80, left: 120 }

// 基于当前选中患者重新计算热力图数据
const computedData = computed(() => {
  const pts = store.selectedPatients
  if (!pts.length) return { types: [], symptoms: [], cells: [] }

  const map = {}
  const typeTotals = {}
  const symptomTotals = {}

  pts.forEach(p => {
    typeTotals[p.glaucomaType] = (typeTotals[p.glaucomaType] || 0) + 1
    p.symptoms.forEach(s => {
      symptomTotals[s] = (symptomTotals[s] || 0) + 1
      const key = `${p.glaucomaType}||${s}`
      map[key] = (map[key] || 0) + 1
    })
  })

  const types = Object.entries(typeTotals).sort((a, b) => b[1] - a[1]).map(e => e[0])
  const symptoms = Object.entries(symptomTotals).sort((a, b) => b[1] - a[1]).map(e => e[0])

  const cells = []
  types.forEach(t => {
    symptoms.forEach(s => {
      const count = map[`${t}||${s}`] || 0
      const freq = typeTotals[t] ? Math.round((count / typeTotals[t]) * 100) : 0
      cells.push({ type: t, symptom: s, count, freq, total: typeTotals[t] })
    })
  })

  return { types, symptoms, cells }
})

function render() {
  if (!svgRef.value || !containerRef.value) return
  const rect = containerRef.value.getBoundingClientRect()
  width.value = rect.width
  height.value = rect.height

  const svg = d3.select(svgRef.value)
  svg.selectAll('*').remove()

  const { types, symptoms, cells } = computedData.value
  if (!types.length || !symptoms.length) return

  const innerW = width.value - margin.left - margin.right
  const innerH = height.value - margin.top - margin.bottom

  const x = d3.scaleBand().domain(symptoms).range([0, innerW]).padding(0.04)
  const y = d3.scaleBand().domain(types).range([0, innerH]).padding(0.04)
  const color = d3.scaleSequential(d3.interpolateYlOrRd).domain([0, 100])

  const g = svg.append('g').attr('transform', `translate(${margin.left},${margin.top})`)

  // SVG 滤镜：金色光晕
  const defs = svg.append('defs')
  const glowFilter = defs.append('filter').attr('id', 'heatmap-glow')
  glowFilter.append('feGaussianBlur').attr('stdDeviation', '2').attr('result', 'blur')
  glowFilter.append('feFlood').attr('flood-color', '#FFD700').attr('flood-opacity', '0.6').attr('result', 'color')
  glowFilter.append('feComposite').attr('in', 'color').attr('in2', 'blur').attr('operator', 'in').attr('result', 'glow')
  const feMerge = glowFilter.append('feMerge')
  feMerge.append('feMergeNode').attr('in', 'glow')
  feMerge.append('feMergeNode').attr('in', 'SourceGraphic')

  // 单元格
  g.selectAll('rect.cell')
    .data(cells)
    .join('rect')
    .attr('class', 'cell')
    .attr('x', d => x(d.symptom))
    .attr('y', d => y(d.type))
    .attr('width', x.bandwidth())
    .attr('height', y.bandwidth())
    .attr('rx', 2)
    .attr('fill', d => d.count > 0 ? color(d.freq) : '#1a1f26')
    .attr('stroke', 'none')
    .attr('cursor', 'pointer')
    .on('mouseenter', (event, d) => {
      d3.select(event.target).attr('stroke', '#FFD700').attr('stroke-width', 2)
      tooltip.value = {
        show: true,
        x: event.offsetX + 12,
        y: event.offsetY - 10,
        type: d.type,
        symptom: d.symptom,
        value: d.freq,
        count: d.count
      }
      const ids = store.patients
        .filter(p => p.glaucomaType === d.type && p.symptoms.includes(d.symptom))
        .map(p => p.id)
      store.setHover(ids, 'heatmap')
    })
    .on('mouseleave', (event) => {
      const sc = selectedCell.value
      const d = d3.select(event.target).datum()
      if (sc && sc.type === d.type && sc.symptom === d.symptom) {
        d3.select(event.target).attr('stroke', '#FFD700').attr('stroke-width', 2)
      } else {
        d3.select(event.target).attr('stroke', 'none')
      }
      tooltip.value.show = false
      store.setHover(null, null)
    })
    .on('click', (event, d) => {
      selectedCell.value = { type: d.type, symptom: d.symptom }
      const ids = store.patients
        .filter(p => p.glaucomaType === d.type && p.symptoms.includes(d.symptom))
        .map(p => p.id)
      store.setHeatmapSelection(ids)
    })

  // 选中单元格脉动光框
  if (selectedCell.value) {
    const sc = selectedCell.value
    const cellData = cells.find(c => c.type === sc.type && c.symptom === sc.symptom)
    if (cellData) {
      const pulseRect = g.append('rect')
        .attr('class', 'pulse-border')
        .attr('x', x(sc.symptom) - 1)
        .attr('y', y(sc.type) - 1)
        .attr('width', x.bandwidth() + 2)
        .attr('height', y.bandwidth() + 2)
        .attr('rx', 3)
        .attr('fill', 'none')
        .attr('stroke', '#FFD700')
        .attr('stroke-width', 2)
        .attr('filter', 'url(#heatmap-glow)')
        .attr('pointer-events', 'none')

      function animatePulse() {
        pulseRect
          .attr('stroke-opacity', 1)
          .transition().duration(800).ease(d3.easeSinInOut)
          .attr('stroke-opacity', 0.3)
          .transition().duration(800).ease(d3.easeSinInOut)
          .attr('stroke-opacity', 1)
          .on('end', animatePulse)
      }
      animatePulse()
    }
  }

  // X轴标签（症状）
  g.selectAll('text.x-label')
    .data(symptoms)
    .join('text')
    .attr('class', 'x-label')
    .attr('x', d => x(d) + x.bandwidth() / 2)
    .attr('y', innerH + 10)
    .attr('text-anchor', 'end')
    .attr('transform', d => `rotate(-45, ${x(d) + x.bandwidth() / 2}, ${innerH + 10})`)
    .attr('fill', '#8b949e')
    .attr('font-size', '10px')
    .attr('cursor', 'pointer')
    .text(d => d)
    .on('click', (event, symptom) => {
      selectedCell.value = null
      const ids = store.patients.filter(p => p.symptoms.includes(symptom)).map(p => p.id)
      store.setHeatmapSelection(ids)
    })

  // Y轴标签（类型）
  g.selectAll('text.y-label')
    .data(types)
    .join('text')
    .attr('class', 'y-label')
    .attr('x', -8)
    .attr('y', d => y(d) + y.bandwidth() / 2)
    .attr('text-anchor', 'end')
    .attr('dominant-baseline', 'middle')
    .attr('fill', d => store.typeColorMap[d] || '#8b949e')
    .attr('font-size', '10px')
    .attr('cursor', 'pointer')
    .text(d => d.length > 10 ? d.slice(0, 10) + '…' : d)
    .on('click', (event, type) => {
      selectedCell.value = null
      const ids = store.patients.filter(p => p.glaucomaType === type).map(p => p.id)
      store.setHeatmapSelection(ids)
    })
}

onMounted(() => {
  nextTick(render)
  const ro = new ResizeObserver(() => render())
  if (containerRef.value) ro.observe(containerRef.value)
})

watch(() => [store.selectedPatientIds, store.patients.length], () => {
  nextTick(render)
})
</script>

<style lang="scss" scoped>
.heatmap-container {
  width: 100%;
  height: 100%;
  position: relative;
}
.tooltip {
  position: absolute;
  background: rgba(22, 27, 34, 0.95);
  border: 1px solid #FFD700;
  border-radius: 6px;
  padding: 8px 12px;
  pointer-events: none;
  z-index: 10;
  .tt-title { font-size: 12px; color: #FFD700; font-weight: 600; }
  .tt-symptom { font-size: 11px; color: #c9d1d9; margin-top: 2px; }
  .tt-value, .tt-count { font-size: 11px; color: #8b949e; margin-top: 2px; }
}
</style>
