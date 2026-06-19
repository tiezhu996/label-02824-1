<template>
  <div class="network-container" ref="containerRef">
    <svg ref="svgRef" :width="width" :height="height"></svg>
    <div class="tooltip" v-show="tooltip.show" :style="{ left: tooltip.x + 'px', top: tooltip.y + 'px' }">
      <div class="tt-name">{{ tooltip.name }}</div>
      <div class="tt-type">{{ tooltip.type }}</div>
      <div class="tt-count">涉及患者: {{ tooltip.count }}</div>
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
const tooltip = ref({ show: false, x: 0, y: 0, name: '', type: '', count: 0 })

const TYPE_COLORS = {
  symptom: '#ef5350',
  medication: '#42a5f5',
  complication: '#ab47bc',
  diagnosis: '#66bb6a'
}

const TYPE_LABELS = {
  symptom: '症状',
  medication: '药物',
  complication: '并发症',
  diagnosis: '诊断'
}

// 记录被折叠的节点
const collapsedNodes = ref(new Set())
const selectedNodeId = ref(null)
let simulation = null

function getFilteredNetwork() {
  const sel = store.selectedPatientIds
  const pts = sel ? store.patients.filter(p => sel.has(p.id)) : store.patients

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

  pts.forEach(p => {
    addNode(p.glaucomaType, 'diagnosis')
    p.symptoms.forEach(s => { addNode(s, 'symptom'); addEdge(p.glaucomaType, s) })
    p.medications.forEach(m => { addNode(m, 'medication'); addEdge(p.glaucomaType, m) })
    p.complications.forEach(c => { addNode(c, 'complication'); addEdge(p.glaucomaType, c) })
  })

  let nodes = Object.values(nodeMap)
  let edges = Object.values(edgeMap).filter(e => e.weight >= 2)

  // 处理折叠：隐藏被折叠节点的邻居
  if (collapsedNodes.value.size > 0) {
    const visibleIds = new Set(nodes.map(n => n.id))
    collapsedNodes.value.forEach(collapsedId => {
      const neighbors = edges
        .filter(e => e.source === collapsedId || e.target === collapsedId)
        .map(e => e.source === collapsedId ? e.target : e.source)
      neighbors.forEach(nId => {
        // 只隐藏非诊断节点（保留核心节点）
        const node = nodeMap[nId]
        if (node && node.type !== 'diagnosis') {
          visibleIds.delete(nId)
        }
      })
    })
    nodes = nodes.filter(n => visibleIds.has(n.id))
    const nodeIdSet = new Set(nodes.map(n => n.id))
    edges = edges.filter(e => nodeIdSet.has(e.source) && nodeIdSet.has(e.target))
  }

  return { nodes, edges }
}

function render() {
  if (!svgRef.value || !containerRef.value) return
  const rect = containerRef.value.getBoundingClientRect()
  width.value = rect.width
  height.value = rect.height

  const svg = d3.select(svgRef.value)
  svg.selectAll('*').remove()

  const { nodes, edges } = getFilteredNetwork()
  if (!nodes.length) return

  // SVG 滤镜：金色光晕
  const defs = svg.append('defs')
  const glowFilter = defs.append('filter').attr('id', 'node-glow').attr('x', '-50%').attr('y', '-50%').attr('width', '200%').attr('height', '200%')
  glowFilter.append('feGaussianBlur').attr('stdDeviation', '3').attr('result', 'blur')
  glowFilter.append('feFlood').attr('flood-color', '#FFD700').attr('flood-opacity', '0.7').attr('result', 'color')
  glowFilter.append('feComposite').attr('in', 'color').attr('in2', 'blur').attr('operator', 'in').attr('result', 'glow')
  const feMerge = glowFilter.append('feMerge')
  feMerge.append('feMergeNode').attr('in', 'glow')
  feMerge.append('feMergeNode').attr('in', 'SourceGraphic')

  const sizeScale = d3.scaleSqrt()
    .domain(d3.extent(nodes, d => d.count))
    .range([4, 18])

  const edgeWidthScale = d3.scaleLinear()
    .domain(d3.extent(edges, d => d.weight) || [1, 1])
    .range([0.5, 3])

  // 构建 simulation 数据
  const simNodes = nodes.map(n => ({ ...n }))
  const nodeById = {}
  simNodes.forEach(n => { nodeById[n.id] = n })
  const simEdges = edges
    .filter(e => nodeById[e.source] && nodeById[e.target])
    .map(e => ({ source: nodeById[e.source], target: nodeById[e.target], weight: e.weight }))

  const g = svg.append('g')

  // 缩放
  svg.call(d3.zoom().scaleExtent([0.3, 4]).on('zoom', (event) => {
    g.attr('transform', event.transform)
  }))

  // 边
  const links = g.selectAll('line.link')
    .data(simEdges)
    .join('line')
    .attr('class', 'link')
    .attr('stroke', '#30363d')
    .attr('stroke-width', d => edgeWidthScale(d.weight))
    .attr('stroke-opacity', 0.5)

  // 节点组
  const nodeGroups = g.selectAll('g.node')
    .data(simNodes)
    .join('g')
    .attr('class', 'node')
    .attr('cursor', 'pointer')
    .call(d3.drag()
      .on('start', (event, d) => {
        if (!event.active) simulation.alphaTarget(0.3).restart()
        d.fx = d.x; d.fy = d.y
      })
      .on('drag', (event, d) => { d.fx = event.x; d.fy = event.y })
      .on('end', (event, d) => {
        if (!event.active) simulation.alphaTarget(0)
        d.fx = null; d.fy = null
      })
    )

  // 脉动光环层（在圆形下方）
  nodeGroups.each(function (d) {
    const isSelected = d.id === selectedNodeId.value
    const hovIds = store.hoveredPatientIds
    const entityPatients = getPatientIdsForEntity(d)
    const isHovHighlight = hovIds && entityPatients.some(id => hovIds.has(id))

    if (isSelected || isHovHighlight) {
      const haloRadius = sizeScale(d.count) + 6
      const halo = d3.select(this).insert('circle', ':first-child')
        .attr('r', haloRadius)
        .attr('fill', 'none')
        .attr('stroke', '#FFD700')
        .attr('stroke-width', 2)
        .attr('filter', 'url(#node-glow)')
        .attr('pointer-events', 'none')

      function animateHalo() {
        halo
          .attr('r', haloRadius).attr('stroke-opacity', 0.9)
          .transition().duration(900).ease(d3.easeSinInOut)
          .attr('r', haloRadius + 4).attr('stroke-opacity', 0.2)
          .transition().duration(900).ease(d3.easeSinInOut)
          .attr('r', haloRadius).attr('stroke-opacity', 0.9)
          .on('end', animateHalo)
      }
      animateHalo()
    }
  })

  // 节点圆
  nodeGroups.append('circle')
    .attr('r', d => sizeScale(d.count))
    .attr('fill', d => TYPE_COLORS[d.type] || '#666')
    .attr('stroke', d => d.id === selectedNodeId.value ? '#FFD700' : '#0d1117')
    .attr('stroke-width', d => d.id === selectedNodeId.value ? 2.5 : 1.5)
    .attr('opacity', 0.85)

  // 节点标签
  nodeGroups.append('text')
    .attr('dy', d => sizeScale(d.count) + 10)
    .attr('text-anchor', 'middle')
    .attr('fill', '#8b949e')
    .attr('font-size', '8px')
    .text(d => d.name.length > 6 ? d.name.slice(0, 6) + '…' : d.name)

  // 交互事件
  nodeGroups
    .on('mouseenter', (event, d) => {
      d3.select(event.currentTarget).select('circle')
        .attr('stroke', '#FFD700').attr('stroke-width', 3)
      tooltip.value = {
        show: true,
        x: event.offsetX + 12,
        y: event.offsetY - 10,
        name: d.name,
        type: TYPE_LABELS[d.type] || d.type,
        count: d.count
      }
      // 联动：找到具有该实体的患者
      const ids = getPatientIdsForEntity(d)
      store.setHover(ids, 'network')
    })
    .on('mouseleave', (event) => {
      d3.select(event.currentTarget).select('circle')
        .attr('stroke', '#0d1117').attr('stroke-width', 1.5)
      tooltip.value.show = false
      store.setHover(null, null)
    })
    .on('click', (event, d) => {
      selectedNodeId.value = d.id
      const ids = getPatientIdsForEntity(d)
      store.setNetworkSelection(ids)
    })
    .on('dblclick', (event, d) => {
      event.stopPropagation()
      if (collapsedNodes.value.has(d.id)) {
        collapsedNodes.value.delete(d.id)
      } else {
        collapsedNodes.value.add(d.id)
      }
      collapsedNodes.value = new Set(collapsedNodes.value)
      render()
    })

  // 边悬停
  links
    .on('mouseenter', (event, d) => {
      d3.select(event.target).attr('stroke', '#FFD700').attr('stroke-opacity', 1).attr('stroke-width', 3)
      const srcEntity = d.source
      const tgtEntity = d.target
      const matchedPatients = store.patients.filter(p => {
        const allEntities = [p.glaucomaType, ...p.symptoms, ...p.medications, ...p.complications]
        return allEntities.includes(srcEntity.name) && allEntities.includes(tgtEntity.name)
      })
      const ids = matchedPatients.map(p => p.id)
      tooltip.value = {
        show: true,
        x: event.offsetX + 12,
        y: event.offsetY - 10,
        name: `${srcEntity.name} ↔ ${tgtEntity.name}`,
        type: `共现频次: ${d.weight}`,
        count: matchedPatients.length
      }
      store.setHover(ids, 'network')
    })
    .on('mouseleave', (event, d) => {
      d3.select(event.target).attr('stroke', '#30363d').attr('stroke-opacity', 0.5).attr('stroke-width', edgeWidthScale(d.weight))
      tooltip.value.show = false
      store.setHover(null, null)
    })

  // 力导向模拟
  simulation = d3.forceSimulation(simNodes)
    .force('link', d3.forceLink(simEdges).id(d => d.id).distance(60).strength(0.3))
    .force('charge', d3.forceManyBody().strength(-80))
    .force('center', d3.forceCenter(width.value / 2, height.value / 2))
    .force('collision', d3.forceCollide().radius(d => sizeScale(d.count) + 4))
    .on('tick', () => {
      links
        .attr('x1', d => d.source.x).attr('y1', d => d.source.y)
        .attr('x2', d => d.target.x).attr('y2', d => d.target.y)
      nodeGroups.attr('transform', d => `translate(${d.x},${d.y})`)
    })
}

function getPatientIdsForEntity(entity) {
  return store.patients.filter(p => {
    if (entity.type === 'diagnosis') return p.glaucomaType === entity.name
    if (entity.type === 'symptom') return p.symptoms.includes(entity.name)
    if (entity.type === 'medication') return p.medications.includes(entity.name)
    if (entity.type === 'complication') return p.complications.includes(entity.name)
    return false
  }).map(p => p.id)
}

onMounted(() => {
  nextTick(render)
  const ro = new ResizeObserver(() => render())
  if (containerRef.value) ro.observe(containerRef.value)
})

watch(() => [store.selectedPatientIds, store.patients.length], () => nextTick(render))
</script>

<style lang="scss" scoped>
.network-container {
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
  .tt-name { font-size: 12px; color: #FFD700; font-weight: 600; }
  .tt-type { font-size: 11px; color: #c9d1d9; margin-top: 2px; }
  .tt-count { font-size: 11px; color: #8b949e; margin-top: 2px; }
}
</style>
