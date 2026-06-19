<template>
  <div class="dashboard-wrapper">
    <!-- 左侧占位区域 33.33% -->
    <div class="left-placeholder">
      <div class="placeholder-content">
        <div class="system-title">
          <span class="icon">👁</span>
          <h1>青光眼数据<br/>可视化系统</h1>
        </div>
      </div>
    </div>
    <!-- 右侧可视化区域 66.67% -->
    <div class="viz-area" v-loading="store.loading" element-loading-text="加载数据中..." element-loading-background="rgba(13,17,23,0.9)">
      <!-- 浮动重置按钮 -->
      <button
        class="reset-btn-float"
        v-show="hasSelection"
        @click="store.clearAllSelections()"
      >⟳ 重置筛选</button>
      <div class="viz-grid">
        <div class="viz-cell top-left">
          <div class="viz-card">
            <div class="viz-header">
              <span class="viz-title">热力图 · 症状-疾病关联</span>
            </div>
            <div class="viz-body">
              <HeatmapView />
            </div>
          </div>
        </div>
        <div class="viz-cell top-right">
          <div class="viz-card">
            <div class="viz-header">
              <span class="viz-title">网络图 · 实体关系</span>
            </div>
            <div class="viz-body">
              <NetworkView />
            </div>
          </div>
        </div>
        <div class="viz-cell bottom-left">
          <div class="viz-card">
            <div class="viz-header">
              <span class="viz-title">散点图 · 临床指标</span>
            </div>
            <div class="viz-body">
              <ScatterView />
            </div>
          </div>
        </div>
        <div class="viz-cell bottom-right">
          <div class="viz-card">
            <div class="viz-header">
              <span class="viz-title">平行坐标图 · 多维分析</span>
            </div>
            <div class="viz-body">
              <ParallelView />
            </div>
          </div>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { computed, onMounted } from 'vue'
import { useGlaucomaStore } from '../store/glaucoma.js'
import HeatmapView from '../components/HeatmapView.vue'
import ScatterView from '../components/ScatterView.vue'
import ParallelView from '../components/ParallelView.vue'
import NetworkView from '../components/NetworkView.vue'

const store = useGlaucomaStore()

const hasSelection = computed(() => store.selectedPatientIds !== null)

onMounted(() => {
  store.loadData()
})
</script>

<style lang="scss" scoped>
.dashboard-wrapper {
  width: 100%;
  height: 100%;
  display: flex;
  overflow: hidden;
}

.left-placeholder {
  width: 33.33%;
  height: 100%;
  background: linear-gradient(180deg, #0d1117 0%, #111820 50%, #0d1117 100%);
  border-right: 1px solid #21262d;
  display: flex;
  align-items: center;
  justify-content: center;
}

.placeholder-content {
  text-align: center;
}

.system-title {
  .icon {
    font-size: 48px;
    display: block;
    margin-bottom: 16px;
  }
  h1 {
    font-size: 24px;
    font-weight: 700;
    color: #e6edf3;
    line-height: 1.4;
    letter-spacing: 2px;
  }
}

.viz-area {
  width: 66.67%;
  height: 100%;
  padding: 8px;
  position: relative;
}

.reset-btn-float {
  position: absolute;
  top: 12px;
  right: 16px;
  z-index: 20;
  background: rgba(33, 38, 45, 0.9);
  color: #FFD700;
  border: 1px solid #FFD700;
  border-radius: 6px;
  padding: 4px 12px;
  font-size: 12px;
  cursor: pointer;
  backdrop-filter: blur(4px);
  transition: all 0.2s;
  &:hover {
    background: rgba(255, 215, 0, 0.15);
  }
}

.viz-grid {
  width: 100%;
  height: 100%;
  display: grid;
  grid-template-columns: 1fr 1fr;
  grid-template-rows: 1fr 1fr;
  gap: 8px;
}

.viz-cell {
  min-width: 0;
  min-height: 0;
  overflow: hidden;
}

.viz-card {
  width: 100%;
  height: 100%;
  background: #161b22;
  border: 1px solid #30363d;
  border-radius: 8px;
  display: flex;
  flex-direction: column;
  overflow: hidden;
}

.viz-header {
  padding: 8px 12px;
  border-bottom: 1px solid #21262d;
  flex-shrink: 0;
  display: flex;
  align-items: center;
  justify-content: space-between;
}

.viz-title {
  font-size: 13px;
  font-weight: 600;
  color: #c9d1d9;
}

.viz-body {
  flex: 1;
  min-height: 0;
  position: relative;
  overflow: hidden;
}
</style>
