<script setup lang="ts">
// 工具栏组件
// 学号: 2023212167 | 姓名: 莫仁鹰

import { ref } from 'vue';
import { useVisualizerStore } from '../stores/visualizer';
import { exportManager } from '../core/ExportManager';
import type { PipelineStage } from '../types/cpu';
import type { AnimationSpeed } from '../types/layout';

const store = useVisualizerStore();
const isExporting = ref(false);

const stages: PipelineStage[] = ['IF', 'ID', 'EX', 'MEM', 'WB'];
const speeds: { value: AnimationSpeed; label: string }[] = [
  { value: 'slow', label: '慢' },
  { value: 'normal', label: '中' },
  { value: 'fast', label: '快' }
];

function toggleStage(stage: PipelineStage) {
  if (store.highlightedStage === stage) {
    store.setHighlightedStage(null);
  } else {
    store.setHighlightedStage(stage);
  }
}

async function handleExport(format: 'png' | 'svg' = 'png') {
  const svgElement = document.querySelector('.datapath-svg') as SVGSVGElement;
  if (!svgElement) {
    alert('无法找到数据通路视图');
    return;
  }

  isExporting.value = true;
  try {
    if (format === 'svg') {
      await exportManager.exportSVG(svgElement, { filename: 'mips-cpu-datapath' });
    } else {
      await exportManager.exportPNG(svgElement, { filename: 'mips-cpu-datapath', scale: 2 });
    }
  } catch (error) {
    alert('导出失败: ' + (error as Error).message);
  } finally {
    isExporting.value = false;
  }
}
</script>

<template>
  <div class="toolbar">
    <!-- 动画控制 -->
    <div class="toolbar-group">
      <button
        class="toolbar-btn"
        :class="{ active: store.animationEnabled }"
        @click="store.toggleAnimation()"
      >
        <span class="icon">{{ store.animationEnabled ? '⏸' : '▶' }}</span>
        <span>{{ store.animationEnabled ? '暂停' : '动画' }}</span>
      </button>
      
      <div v-if="store.animationEnabled" class="speed-controls">
        <button
          v-for="speed in speeds"
          :key="speed.value"
          class="speed-btn"
          :class="{ active: store.animationSpeed === speed.value }"
          @click="store.setAnimationSpeed(speed.value)"
        >
          {{ speed.label }}
        </button>
      </div>
    </div>

    <div class="toolbar-divider" />

    <!-- 阶段高亮 -->
    <div class="toolbar-group">
      <span class="group-label">阶段:</span>
      <button
        v-for="stage in stages"
        :key="stage"
        class="stage-btn"
        :class="{ active: store.highlightedStage === stage }"
        @click="toggleStage(stage)"
      >
        {{ stage }}
      </button>
    </div>

    <div class="toolbar-divider" />

    <!-- 视图控制 -->
    <div class="toolbar-group">
      <button class="toolbar-btn" @click="store.resetView()">
        <span class="icon">🔄</span>
        <span>重置</span>
      </button>
      
      <button class="toolbar-btn" :disabled="isExporting" @click="handleExport('png')">
        <span class="icon">📷</span>
        <span>{{ isExporting ? '导出中...' : 'PNG' }}</span>
      </button>
      
      <button class="toolbar-btn" :disabled="isExporting" @click="handleExport('svg')">
        <span class="icon">📄</span>
        <span>SVG</span>
      </button>
    </div>

    <!-- 缩放显示 -->
    <div class="zoom-display">
      {{ Math.round(store.zoom * 100) }}%
    </div>
  </div>
</template>

<style scoped>
.toolbar {
  display: flex;
  align-items: center;
  gap: 12px;
  padding: 8px 16px;
  background: rgba(13, 21, 37, 0.95);
  border-bottom: 1px solid rgba(0, 229, 255, 0.1);
}

.toolbar-group {
  display: flex;
  align-items: center;
  gap: 6px;
}

.group-label {
  font-size: 0.8rem;
  color: #64748b;
  margin-right: 4px;
}

.toolbar-btn {
  display: flex;
  align-items: center;
  gap: 6px;
  padding: 6px 12px;
  background: rgba(0, 229, 255, 0.08);
  border: 1px solid rgba(0, 229, 255, 0.15);
  border-radius: 6px;
  color: #80deea;
  font-size: 0.8rem;
  cursor: pointer;
  transition: all 0.2s ease;
}

.toolbar-btn:hover {
  background: rgba(0, 229, 255, 0.15);
  border-color: rgba(0, 229, 255, 0.3);
  color: #00e5ff;
}

.toolbar-btn.active {
  background: rgba(0, 255, 200, 0.15);
  border-color: rgba(0, 255, 200, 0.4);
  color: #00ffc8;
}

.toolbar-btn .icon {
  font-size: 1rem;
}

.speed-controls {
  display: flex;
  gap: 2px;
  margin-left: 4px;
}

.speed-btn {
  padding: 4px 8px;
  background: rgba(0, 0, 0, 0.3);
  border: 1px solid rgba(0, 229, 255, 0.1);
  border-radius: 4px;
  color: #64748b;
  font-size: 0.7rem;
  cursor: pointer;
  transition: all 0.2s ease;
}

.speed-btn:hover {
  color: #80deea;
}

.speed-btn.active {
  background: rgba(0, 229, 255, 0.2);
  border-color: rgba(0, 229, 255, 0.3);
  color: #00e5ff;
}

.stage-btn {
  padding: 4px 10px;
  background: rgba(0, 229, 255, 0.05);
  border: 1px solid rgba(0, 229, 255, 0.1);
  border-radius: 4px;
  color: #64748b;
  font-size: 0.75rem;
  font-weight: 600;
  cursor: pointer;
  transition: all 0.2s ease;
}

.stage-btn:hover {
  background: rgba(0, 229, 255, 0.1);
  color: #80deea;
}

.stage-btn.active {
  background: rgba(0, 255, 200, 0.15);
  border-color: rgba(0, 255, 200, 0.4);
  color: #00ffc8;
}

.toolbar-divider {
  width: 1px;
  height: 24px;
  background: rgba(0, 229, 255, 0.15);
}

.zoom-display {
  margin-left: auto;
  padding: 4px 10px;
  background: rgba(0, 0, 0, 0.3);
  border-radius: 4px;
  font-size: 0.8rem;
  color: #00ffc8;
  font-family: 'Consolas', monospace;
}
</style>
