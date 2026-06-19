<template>
  <div class="parallel-container" ref="containerRef">
    <div class="axis-config">
      <label v-for="f in allFields" :key="f.key" class="field-check">
        <input type="checkbox" :value="f.key" v-model="activeFields" :disabled="activeFields.length <= 3 && activeFields.includes(f.key)" />
        <span>{{ f.label }}</span>
      </label>
    </div>
    <svg ref="svgRef" :width="width" :height="height"></svg>
    <div class="tooltip" v-show="tooltip.show" :style="{ left: tooltip.x + 'px', top: tooltip.y + 'px' }">
      <div class="tt-name">{{ tooltip.name }}</div>
      <div class="tt-type">{{ tooltip.type }}</div>
      <div class="tt-details" v-html="tooltip.details"></div>
    </div>
  </div>
</template>

<script setup>
import { ref, onMounted, watch, nextTick } from 'vue'
import * as d3 from 'd3'
import { useGlaucomaStore } from '../store/glaucoma.js'

const store = useGlaucomaStore()
const containerRef = ref(null)
const svgRef = ref(null)
const width = ref(400)
const height = ref(300)
const tooltip = ref({ show: false, x: 0, y: 0, name: '', type: '', details: '' })

const allFields = [
  { key: 'age', label: '年龄' },
  { key: 'iop', label: '眼压' },
  { key: 'cupDiscRatio', label: '杯盘比' },
  { key: 'rnflThickness', label: 'RNFL' },
  { key: 'cornealThickness', label: '角膜厚度' }
]

const activeFields = ref(['age', 'iop', 'cupDiscRatio', 'rnflThickness', 'cornealThickness'])

const margin = { top: 28, right: 16, bottom: 16, left: 16 }

// 存储每个轴的刷选范围
const brushRanges = ref({})

function render() {
  if (!svgRef.value || !containerRef.value) return
  const rect = containerRef.value.getBoundingClientRect()
  width.value = rect.width
  height.value = rect.height

  const svg = d3.select(svgRef.value)
  svg.selectAll('*').remove()

  const pts = store.patients
  if (!pts.length) return

  const fields = allFields.filter(f => activeFields.value.includes(f.key))
  const innerW = width.value - margin.left - margin.right
  const innerH = height.value - margin.top - margin.bottom - 24 // 24 for config

  const g = svg.append('g').attr('transform', `translate(${margin.left},${margin.top + 24})`)

  // 每个轴的 x 位置
  const xScale = d3.scalePoint().domain(fields.map(f => f.key)).range([0, innerW]).padding(0.1)

  // 每个轴的 y 比例尺
  const yScales = {}
  fields.forEach(f => {
    const ext = d3.extent(pts, d => d[f.key])
    const pad = (ext[1] - ext[0]) * 0.05
    yScales[f.key] = d3.scaleLinear().domain([ext[0] - pad, ext[1] + pad]).range([innerH, 0])
  })

  // 线条路径生成器
  function path(d) {
    return d3.line()(fields.map(f => [xScale(f.key), yScales[f.key](d[f.key])]))
  }

  // 绘制线条
  const lines = g.selectAll('path.line')
    .data(pts)
    .join('path')
    .attr('class', 'line')
    .attr('d', path)
    .attr('fill', 'none')
    .attr('cursor', 'pointer')

  lines.transition().duration(400).ease(d3.easeCubicOut)
    .attr('stroke', d => {
      const hov = store.hoveredPatientIds
      if (hov && hov.has(d.id)) return '#FFD700'
      return store.typeColorMap[d.glaucomaType] || '#666'
    })
    .attr('stroke-width', d => {
      const hov = store.hoveredPatientIds
      if (hov && hov.has(d.id)) return 2.5
      return d.familyHistory ? 1.5 : 0.8
    })
    .attr('opacity', d => {
      const sel = store.selectedPatientIds
      const hov = store.hoveredPatientIds
      if (hov && hov.has(d.id)) return 1
      if (!sel) return 0.3
      return sel.has(d.id) ? 0.8 : 0.03
    })
  lines
    .on('mouseenter', (event, d) => {
      const details = fields.map(f => `${f.label}: ${d[f.key]}`).join('<br/>')
      tooltip.value = {
        show: true,
        x: event.offsetX + 12,
        y: event.offsetY - 10,
        name: d.name,
        type: d.glaucomaType,
        details
      }
      store.setHover([d.id], 'parallel')
    })
    .on('mouseleave', () => {
      tooltip.value.show = false
      store.setHover(null, null)
    })

  // 绘制轴线和标签
  fields.forEach(f => {
    const axisG = g.append('g').attr('transform', `translate(${xScale(f.key)},0)`)

    axisG.call(d3.axisLeft(yScales[f.key]).ticks(5).tickSize(-4))
      .call(g => g.select('.domain').attr('stroke', '#30363d'))
      .call(g => g.selectAll('.tick text').attr('fill', '#8b949e').attr('font-size', '8px'))
      .call(g => g.selectAll('.tick line').attr('stroke', '#30363d'))

    axisG.append('text')
      .attr('y', -8)
      .attr('text-anchor', 'middle')
      .attr('fill', '#c9d1d9')
      .attr('font-size', '10px')
      .attr('font-weight', '600')
      .text(f.label)

    // 轴刷选
    const brush = d3.brushY()
      .extent([[-12, 0], [12, innerH]])
      .on('brush end', (event) => {
        if (!event.selection) {
          delete brushRanges.value[f.key]
        } else {
          const [y0, y1] = event.selection
          brushRanges.value[f.key] = [yScales[f.key].invert(y1), yScales[f.key].invert(y0)]
        }
        applyBrushFilter()
      })

    axisG.append('g').attr('class', 'brush').call(brush)
      .selectAll('.selection').attr('fill', 'rgba(255,215,0,0.25)').attr('stroke', '#FFD700')
  })
}

function applyBrushFilter() {
  const ranges = brushRanges.value
  const keys = Object.keys(ranges)
  if (!keys.length) {
    store.setParallelSelection(null)
    return
  }
  const ids = store.patients
    .filter(p => keys.every(k => p[k] >= ranges[k][0] && p[k] <= ranges[k][1]))
    .map(p => p.id)
  store.setParallelSelection(ids.length ? ids : [])
}

onMounted(() => {
  nextTick(render)
  const ro = new ResizeObserver(() => render())
  if (containerRef.value) ro.observe(containerRef.value)
})

watch(activeFields, () => { brushRanges.value = {}; nextTick(render) })
watch(() => [store.selectedPatientIds, store.hoveredPatientIds, store.patients.length], () => nextTick(render))
</script>

<style lang="scss" scoped>
.parallel-container {
  width: 100%;
  height: 100%;
  position: relative;
}
.axis-config {
  position: absolute;
  top: 2px;
  left: 8px;
  right: 8px;
  display: flex;
  flex-wrap: wrap;
  gap: 6px;
  z-index: 5;
}
.field-check {
  display: flex;
  align-items: center;
  gap: 3px;
  font-size: 10px;
  color: #8b949e;
  cursor: pointer;
  input {
    width: 12px;
    height: 12px;
    accent-color: #FFD700;
  }
  &:hover { color: #c9d1d9; }
}
.tooltip {
  position: absolute;
  background: rgba(22, 27, 34, 0.95);
  border: 1px solid #FFD700;
  border-radius: 6px;
  padding: 8px 12px;
  pointer-events: none;
  z-index: 10;
  max-width: 200px;
  .tt-name { font-size: 12px; color: #FFD700; font-weight: 600; }
  .tt-type { font-size: 11px; color: #c9d1d9; margin-top: 2px; }
  .tt-details { font-size: 10px; color: #8b949e; margin-top: 4px; line-height: 1.5; }
}
</style>
