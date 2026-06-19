<template>
  <div class="scatter-container" ref="containerRef">
    <div class="axis-controls">
      <select v-model="xField" class="axis-select">
        <option v-for="f in numericFields" :key="f.key" :value="f.key">X: {{ f.label }}</option>
      </select>
      <select v-model="yField" class="axis-select">
        <option v-for="f in numericFields" :key="f.key" :value="f.key">Y: {{ f.label }}</option>
      </select>
    </div>
    <svg ref="svgRef" :width="width" :height="height"></svg>
    <div class="tooltip" v-show="tooltip.show" :style="{ left: tooltip.x + 'px', top: tooltip.y + 'px' }">
      <div class="tt-name">{{ tooltip.name }}</div>
      <div class="tt-info">{{ tooltip.type }} · {{ tooltip.gender }} · {{ tooltip.age }}岁</div>
      <div class="tt-info">{{ xLabel }}: {{ tooltip.xVal }} | {{ yLabel }}: {{ tooltip.yVal }}</div>
    </div>
  </div>
</template>

<script setup>
import { ref, computed, onMounted, watch, nextTick } from 'vue'
import * as d3 from 'd3'
import { useGlaucomaStore } from '../store/glaucoma.js'

const store = useGlaucomaStore()
const containerRef = ref(null)
const svgRef = ref(null)
const width = ref(400)
const height = ref(300)
const tooltip = ref({ show: false, x: 0, y: 0, name: '', type: '', gender: '', age: 0, xVal: 0, yVal: 0 })

const numericFields = [
  { key: 'iop', label: '眼压(mmHg)' },
  { key: 'cupDiscRatio', label: '杯盘比' },
  { key: 'age', label: '年龄' },
  { key: 'rnflThickness', label: 'RNFL厚度(µm)' },
  { key: 'cornealThickness', label: '角膜厚度(µm)' }
]

const xField = ref('iop')
const yField = ref('cupDiscRatio')
const xLabel = computed(() => numericFields.find(f => f.key === xField.value)?.label || '')
const yLabel = computed(() => numericFields.find(f => f.key === yField.value)?.label || '')

const margin = { top: 12, right: 16, bottom: 36, left: 44 }

// 框选状态
let brushGroup = null

function render() {
  if (!svgRef.value || !containerRef.value) return
  const rect = containerRef.value.getBoundingClientRect()
  width.value = rect.width
  height.value = rect.height

  const svg = d3.select(svgRef.value)
  svg.selectAll('*').remove()

  const pts = store.patients
  if (!pts.length) return

  const innerW = width.value - margin.left - margin.right
  const innerH = height.value - margin.top - margin.bottom - 28 // 28 for controls

  const xExtent = d3.extent(pts, d => d[xField.value])
  const yExtent = d3.extent(pts, d => d[yField.value])
  const xPad = (xExtent[1] - xExtent[0]) * 0.05
  const yPad = (yExtent[1] - yExtent[0]) * 0.05

  const x = d3.scaleLinear().domain([xExtent[0] - xPad, xExtent[1] + xPad]).range([0, innerW])
  const y = d3.scaleLinear().domain([yExtent[0] - yPad, yExtent[1] + yPad]).range([innerH, 0])
  const sizeScale = d3.scaleLinear().domain(d3.extent(pts, d => d.age)).range([3, 10])

  const g = svg.append('g').attr('transform', `translate(${margin.left},${margin.top + 28})`)

  // 网格线
  g.append('g').attr('class', 'grid')
    .selectAll('line.h')
    .data(y.ticks(5))
    .join('line')
    .attr('x1', 0).attr('x2', innerW)
    .attr('y1', d => y(d)).attr('y2', d => y(d))
    .attr('stroke', '#21262d').attr('stroke-dasharray', '2,2')

  g.append('g').attr('class', 'grid')
    .selectAll('line.v')
    .data(x.ticks(5))
    .join('line')
    .attr('x1', d => x(d)).attr('x2', d => x(d))
    .attr('y1', 0).attr('y2', innerH)
    .attr('stroke', '#21262d').attr('stroke-dasharray', '2,2')

  // 坐标轴
  g.append('g').attr('transform', `translate(0,${innerH})`)
    .call(d3.axisBottom(x).ticks(5).tickSize(-4))
    .call(g => g.select('.domain').attr('stroke', '#30363d'))
    .call(g => g.selectAll('.tick text').attr('fill', '#8b949e').attr('font-size', '9px'))
    .call(g => g.selectAll('.tick line').attr('stroke', '#30363d'))

  g.append('g')
    .call(d3.axisLeft(y).ticks(5).tickSize(-4))
    .call(g => g.select('.domain').attr('stroke', '#30363d'))
    .call(g => g.selectAll('.tick text').attr('fill', '#8b949e').attr('font-size', '9px'))
    .call(g => g.selectAll('.tick line').attr('stroke', '#30363d'))

  // 轴标签
  g.append('text').attr('x', innerW / 2).attr('y', innerH + 30)
    .attr('text-anchor', 'middle').attr('fill', '#8b949e').attr('font-size', '10px')
    .text(xLabel.value)

  g.append('text').attr('x', -innerH / 2).attr('y', -34)
    .attr('transform', 'rotate(-90)').attr('text-anchor', 'middle')
    .attr('fill', '#8b949e').attr('font-size', '10px')
    .text(yLabel.value)

  // 数据点
  const dots = g.selectAll('path.dot')
    .data(pts)
    .join('path')
    .attr('class', 'dot')
    .attr('transform', d => `translate(${x(d[xField.value])},${y(d[yField.value])})`)
    .attr('d', d => {
      const s = sizeScale(d.age)
      return d.gender === '男'
        ? d3.symbol().type(d3.symbolCircle).size(s * s * Math.PI)()
        : d3.symbol().type(d3.symbolSquare).size(s * s * 3)()
    })
    .attr('cursor', 'pointer')

  dots.transition().duration(400).ease(d3.easeCubicOut)
    .attr('fill', d => {
      const sel = store.selectedPatientIds
      const hov = store.hoveredPatientIds
      if (hov && hov.has(d.id)) return '#FFD700'
      if (sel && !sel.has(d.id)) return store.typeColorMap[d.glaucomaType] || '#666'
      return store.typeColorMap[d.glaucomaType] || '#666'
    })
    .attr('opacity', d => {
      const sel = store.selectedPatientIds
      if (!sel) return 0.75
      return sel.has(d.id) ? 1 : 0.1
    })
    .attr('stroke', d => {
      const hov = store.hoveredPatientIds
      if (hov && hov.has(d.id)) return '#FFD700'
      return 'none'
    })
    .attr('stroke-width', 2)
    .on('mouseenter', (event, d) => {
      tooltip.value = {
        show: true,
        x: event.offsetX + 12,
        y: event.offsetY - 10,
        name: d.name,
        type: d.glaucomaType,
        gender: d.gender,
        age: d.age,
        xVal: d[xField.value],
        yVal: d[yField.value]
      }
      store.setHover([d.id], 'scatter')
    })
    .on('mouseleave', () => {
      tooltip.value.show = false
      store.setHover(null, null)
    })

  // 框选 Brush
  const brush = d3.brush()
    .extent([[0, 0], [innerW, innerH]])
    .on('end', (event) => {
      if (!event.selection) {
        store.setScatterSelection(null)
        return
      }
      const [[x0, y0], [x1, y1]] = event.selection
      const ids = pts
        .filter(d => {
          const px = x(d[xField.value])
          const py = y(d[yField.value])
          return px >= x0 && px <= x1 && py >= y0 && py <= y1
        })
        .map(d => d.id)
      store.setScatterSelection(ids.length ? ids : null)
    })

  brushGroup = g.append('g').attr('class', 'brush').call(brush)
  brushGroup.selectAll('.selection').attr('fill', 'rgba(255,215,0,0.15)').attr('stroke', '#FFD700').attr('stroke-dasharray', '4,2')
}

onMounted(() => {
  nextTick(render)
  const ro = new ResizeObserver(() => render())
  if (containerRef.value) ro.observe(containerRef.value)
})

watch([xField, yField], () => nextTick(render))
watch(() => [store.selectedPatientIds, store.hoveredPatientIds, store.patients.length], () => nextTick(render))
</script>

<style lang="scss" scoped>
.scatter-container {
  width: 100%;
  height: 100%;
  position: relative;
}
.axis-controls {
  position: absolute;
  top: 4px;
  right: 8px;
  display: flex;
  gap: 6px;
  z-index: 5;
}
.axis-select {
  background: #21262d;
  color: #c9d1d9;
  border: 1px solid #30363d;
  border-radius: 4px;
  padding: 2px 6px;
  font-size: 10px;
  outline: none;
  cursor: pointer;
  &:hover { border-color: #FFD700; }
  option { background: #161b22; }
}
.tooltip {
  position: absolute;
  background: rgba(22, 27, 34, 0.95);
  border: 1px solid #FFD700;
  border-radius: 6px;
  padding: 8px 12px;
  pointer-events: none;
  z-index: 10;
  .tt-name { font-size: 12px; color: #FFD700; font-weight: 600; }
  .tt-info { font-size: 11px; color: #8b949e; margin-top: 2px; }
}
</style>
