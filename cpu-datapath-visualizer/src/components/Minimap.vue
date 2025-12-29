<script setup lang="ts">
// 小地图组件 - 显示整体数据通路缩略图
// 学号: 2023212167 | 姓名: 莫仁鹰

import { computed, ref } from 'vue';
import { useVisualizerStore } from '../stores/visualizer';
import { LAYOUT_CONFIG } from '../styles/theme';

const store = useVisualizerStore();
const minimapRef = ref<HTMLDivElement | null>(null);

// 小地图尺寸
const MINIMAP_WIDTH = 180;
const MINIMAP_HEIGHT = 100;

// 计算缩放比例
const scale = computed(() => {
  const { width, height } = LAYOUT_CONFIG.canvas;
  return Math.min(MINIMAP_WIDTH / width, MINIMAP_HEIGHT / height);
});

// 视口指示器位置和大小
const viewportIndicator = computed(() => {
  const { width: canvasW, height: canvasH } = LAYOUT_CONFIG.canvas;
  const containerWidth = window.innerWidth - 340; // 减去侧边栏宽度
  const containerHeight = window.innerHeight - 120; // 减去头部和工具栏高度
  
  // 视口在画布上的实际大小
  const viewW = containerWidth / store.zoom;
  const viewH = containerHeight / store.zoom;
  
  // 视口在画布上的位置（考虑平移）
  const viewX = -store.pan.x / store.zoom;
  const viewY = -store.pan.y / store.zoom;
  
  return {
    x: viewX * scale.value,
    y: viewY * scale.value,
    width: Math.min(viewW, canvasW) * scale.value,
    height: Math.min(viewH, canvasH) * scale.value
  };
});

// 组件位置（简化显示）
const componentRects = computed(() => {
  const entries = store.componentLayouts;
  if (entries instanceof Map) {
    return Array.from(entries.entries()).map(([id, layout]: [string, any]) => ({
      id,
      x: layout.boundingBox.x * scale.value,
      y: layout.boundingBox.y * scale.value,
      width: layout.boundingBox.width * scale.value,
      height: layout.boundingBox.height * scale.value,
      stage: layout.stage
    }));
  }
  return [];
});

// 阶段颜色
function getStageColor(stage: string): string {
  const colors: Record<string, string> = {
    IF: 'rgba(0, 229, 255, 0.4)',
    ID: 'rgba(0, 255, 200, 0.4)',
    EX: 'rgba(167, 139, 250, 0.4)',
    MEM: 'rgba(244, 114, 182, 0.4)',
    WB: 'rgba(251, 191, 36, 0.4)'
  };
  return colors[stage] || 'rgba(100, 116, 139, 0.4)';
}

// 点击导航
function handleClick(e: MouseEvent) {
  if (!minimapRef.value) return;
  
  const rect = minimapRef.value.getBoundingClientRect();
  const clickX = e.clientX - rect.left;
  const clickY = e.clientY - rect.top;
  
  // 转换为画布坐标
  const canvasX = clickX / scale.value;
  const canvasY = clickY / scale.value;
  
  // 计算新的平移位置（使点击位置居中）
  const containerWidth = window.innerWidth - 340;
  const containerHeight = window.innerHeight - 120;
  
  const newPanX = -(canvasX * store.zoom - containerWidth / 2);
  const newPanY = -(canvasY * store.zoom - containerHeight / 2);
  
  store.setPan({ x: newPanX, y: newPanY });
}

// 拖拽视口
const isDragging = ref(false);
const dragOffset = ref({ x: 0, y: 0 });

function handleMouseDown(e: MouseEvent) {
  if (!minimapRef.value) return;
  
  const rect = minimapRef.value.getBoundingClientRect();
  const clickX = e.clientX - rect.left;
  const clickY = e.clientY - rect.top;
  
  // 检查是否点击在视口指示器内
  const vp = viewportIndicator.value;
  if (clickX >= vp.x && clickX <= vp.x + vp.width &&
      clickY >= vp.y && clickY <= vp.y + vp.height) {
    isDragging.value = true;
    dragOffset.value = {
      x: clickX - vp.x,
      y: clickY - vp.y
    };
    e.preventDefault();
  } else {
    handleClick(e);
  }
}

function handleMouseMove(e: MouseEvent) {
  if (!isDragging.value || !minimapRef.value) return;
  
  const rect = minimapRef.value.getBoundingClientRect();
  const mouseX = e.clientX - rect.left - dragOffset.value.x;
  const mouseY = e.clientY - rect.top - dragOffset.value.y;
  
  // 转换为画布坐标
  const canvasX = mouseX / scale.value;
  const canvasY = mouseY / scale.value;
  
  // 更新平移
  store.setPan({
    x: -canvasX * store.zoom,
    y: -canvasY * store.zoom
  });
}

function handleMouseUp() {
  isDragging.value = false;
}
</script>

<template>
  <div 
    ref="minimapRef"
    class="minimap"
    @mousedown="handleMouseDown"
    @mousemove="handleMouseMove"
    @mouseup="handleMouseUp"
    @mouseleave="handleMouseUp"
  >
    <div class="minimap-title">🗺️ 导航</div>
    
    <svg 
      class="minimap-svg"
      :width="MINIMAP_WIDTH"
      :height="MINIMAP_HEIGHT"
      :viewBox="`0 0 ${MINIMAP_WIDTH} ${MINIMAP_HEIGHT}`"
    >
      <!-- 背景 -->
      <rect 
        x="0" y="0" 
        :width="MINIMAP_WIDTH" 
        :height="MINIMAP_HEIGHT"
        fill="rgba(10, 14, 26, 0.8)"
      />
      
      <!-- 组件简化显示 -->
      <rect
        v-for="comp in componentRects"
        :key="comp.id"
        :x="comp.x"
        :y="comp.y"
        :width="Math.max(comp.width, 2)"
        :height="Math.max(comp.height, 2)"
        :fill="getStageColor(comp.stage)"
        rx="1"
      />
      
      <!-- 视口指示器 -->
      <rect
        class="viewport-indicator"
        :x="viewportIndicator.x"
        :y="viewportIndicator.y"
        :width="viewportIndicator.width"
        :height="viewportIndicator.height"
        fill="rgba(0, 255, 200, 0.1)"
        stroke="#00ffc8"
        stroke-width="1.5"
        rx="2"
      />
    </svg>
    
    <div class="minimap-hint">点击或拖拽导航</div>
  </div>
</template>

<style scoped>
.minimap {
  position: absolute;
  bottom: 20px;
  left: 20px;
  background: rgba(13, 21, 37, 0.95);
  border: 1px solid rgba(0, 229, 255, 0.2);
  border-radius: 8px;
  padding: 8px;
  backdrop-filter: blur(10px);
  cursor: crosshair;
}

.minimap-title {
  font-size: 0.7rem;
  color: #64748b;
  margin-bottom: 6px;
  text-align: center;
}

.minimap-svg {
  display: block;
  border-radius: 4px;
  overflow: hidden;
}

.viewport-indicator {
  cursor: move;
  transition: fill 0.2s;
}

.viewport-indicator:hover {
  fill: rgba(0, 255, 200, 0.2);
}

.minimap-hint {
  font-size: 0.6rem;
  color: #475569;
  text-align: center;
  margin-top: 4px;
}
</style>
