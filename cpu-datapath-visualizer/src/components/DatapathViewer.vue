<script setup lang="ts">
// 主数据通路视图组件
// 学号: 2023212167 | 姓名: 莫仁鹰

import { ref, computed, onMounted, onUnmounted } from 'vue';
import { useVisualizerStore } from '../stores/visualizer';
import { COMPONENTS } from '../data/cpuData';
import { CONNECTIONS } from '../data/connections';
import { LAYOUT_CONFIG } from '../styles/theme';
import SvgDefs from './SvgDefs.vue';
import StageBackground from './StageBackground.vue';
import ComponentRenderer from './ComponentRenderer.vue';
import ConnectionRenderer from './ConnectionRenderer.vue';
import Tooltip from './Tooltip.vue';
import type { PipelineStage } from '../types/cpu';

const store = useVisualizerStore();
const svgRef = ref<SVGSVGElement | null>(null);
const containerRef = ref<HTMLDivElement | null>(null);

// 拖拽状态
const isDragging = ref(false);
const dragStart = ref({ x: 0, y: 0 });

// Tooltip状态
const tooltipVisible = ref(false);
const tooltipX = ref(0);
const tooltipY = ref(0);
const tooltipData = ref({
  title: '',
  titleCN: '',
  description: '',
  signals: [] as any[],
  bitWidth: 0,
  fromComponent: '',
  toComponent: '',
  connectionType: ''
});

// 视口变换
const viewBox = computed(() => {
  const { width, height } = LAYOUT_CONFIG.canvas;
  return `0 0 ${width} ${height}`;
});

const transform = computed(() => {
  return `translate(${store.pan.x}, ${store.pan.y}) scale(${store.zoom})`;
});

// 阶段布局
const stageLayouts = computed(() => {
  const entries = store.stageLayouts;
  if (entries instanceof Map) {
    return Array.from(entries.values());
  }
  return [];
});

// 组件布局
const componentLayouts = computed(() => {
  const entries = store.componentLayouts;
  if (entries instanceof Map) {
    return Array.from(entries.entries()).map(([id, layout]: [string, any]) => ({
      id,
      layout,
      component: COMPONENTS.find(c => c.id === id)!
    }));
  }
  return [];
});

// 连线路径 - 分为普通连线和悬停连线
const connectionPaths = computed(() => {
  return CONNECTIONS.map(conn => ({
    ...conn,
    path: store.connectionPaths.get(conn.id) || []
  })).filter(conn => conn.path.length >= 2);
});

// 普通连线（非悬停状态）
const normalConnections = computed(() => {
  return connectionPaths.value.filter(conn => conn.id !== store.hoveredConnection);
});

// 悬停的连线（需要在最上层显示）
const hoveredConnection = computed(() => {
  return connectionPaths.value.find(conn => conn.id === store.hoveredConnection);
});

// 判断组件是否变暗
function isComponentDimmed(stage: PipelineStage): boolean {
  return store.highlightedStage !== null && store.highlightedStage !== stage;
}

// 鼠标事件处理
function handleWheel(e: WheelEvent) {
  e.preventDefault();
  const delta = e.deltaY > 0 ? -0.1 : 0.1;
  const newZoom = Math.max(0.25, Math.min(4, store.zoom + delta));
  store.setZoom(newZoom);
}

function handleMouseDown(e: MouseEvent) {
  if (e.button === 1 || (e.button === 0 && e.shiftKey)) {
    isDragging.value = true;
    dragStart.value = { x: e.clientX - store.pan.x, y: e.clientY - store.pan.y };
    e.preventDefault();
  }
}

function handleMouseMove(e: MouseEvent) {
  if (isDragging.value) {
    store.setPan({
      x: e.clientX - dragStart.value.x,
      y: e.clientY - dragStart.value.y
    });
  }
}

function handleMouseUp() {
  isDragging.value = false;
}

// 组件交互
function handleComponentEnter(id: string) {
  store.setHoveredComponent(id);
  const comp = COMPONENTS.find(c => c.id === id);
  if (comp) {
    showTooltip(comp.name, comp.nameCN, comp.description, comp.signals);
  }
}

function handleComponentLeave() {
  store.setHoveredComponent(null);
  hideTooltip();
}

function handleComponentClick(id: string) {
  store.setSelectedComponent(store.selectedComponent === id ? null : id);
}

// 连线交互
function handleConnectionEnter(id: string) {
  store.setHoveredConnection(id);
  const conn = CONNECTIONS.find(c => c.id === id);
  if (conn) {
    // 获取源和目标组件名称
    const fromComp = COMPONENTS.find(c => c.id === conn.from.componentId);
    const toComp = COMPONENTS.find(c => c.id === conn.to.componentId);
    const fromName = fromComp ? `${fromComp.name} (${fromComp.nameCN})` : conn.from.componentId;
    const toName = toComp ? `${toComp.name} (${toComp.nameCN})` : conn.to.componentId;
    
    // 连线类型中文名
    const typeNames: Record<string, string> = {
      data: '数据信号',
      control: '控制信号',
      forward: '前推路径',
      writeback: '写回路径'
    };
    
    showTooltipForConnection(
      conn.signalName,
      conn.description || `${conn.type} signal`,
      conn.bitWidth,
      fromName,
      toName,
      typeNames[conn.type] || conn.type
    );
  }
}

function handleConnectionLeave() {
  store.setHoveredConnection(null);
  hideTooltip();
}

// 阶段点击
function handleStageClick(stage: PipelineStage) {
  store.setHighlightedStage(store.highlightedStage === stage ? null : stage);
}

// 背景点击
function handleBackgroundClick() {
  store.setSelectedComponent(null);
}

// Tooltip控制
function showTooltip(title: string, titleCN: string, description: string, signals: any[], bitWidth = 0) {
  tooltipData.value = { 
    title, 
    titleCN, 
    description, 
    signals, 
    bitWidth,
    fromComponent: '',
    toComponent: '',
    connectionType: ''
  };
  tooltipVisible.value = true;
}

function showTooltipForConnection(
  signalName: string, 
  description: string, 
  bitWidth: number,
  fromComponent: string,
  toComponent: string,
  connectionType: string
) {
  tooltipData.value = { 
    title: signalName, 
    titleCN: '',
    description, 
    signals: [],
    bitWidth,
    fromComponent,
    toComponent,
    connectionType
  };
  tooltipVisible.value = true;
}

function hideTooltip() {
  tooltipVisible.value = false;
}

function updateTooltipPosition(e: MouseEvent) {
  const margin = 15;
  let x = e.clientX + margin;
  let y = e.clientY + margin;
  
  // 边界检测
  if (x + 320 > window.innerWidth) {
    x = e.clientX - 320 - margin;
  }
  if (y + 200 > window.innerHeight) {
    y = e.clientY - 200 - margin;
  }
  
  tooltipX.value = x;
  tooltipY.value = y;
}

onMounted(() => {
  window.addEventListener('mousemove', updateTooltipPosition);
  window.addEventListener('mouseup', handleMouseUp);
});

onUnmounted(() => {
  window.removeEventListener('mousemove', updateTooltipPosition);
  window.removeEventListener('mouseup', handleMouseUp);
});
</script>

<template>
  <div
    ref="containerRef"
    class="datapath-container"
    @wheel="handleWheel"
    @mousedown="handleMouseDown"
    @mousemove="handleMouseMove"
  >
    <svg
      ref="svgRef"
      class="datapath-svg"
      :viewBox="viewBox"
      preserveAspectRatio="xMidYMid meet"
    >
      <SvgDefs />
      
      <g :transform="transform">
        <!-- 背景点击区域 -->
        <rect
          x="0"
          y="0"
          :width="LAYOUT_CONFIG.canvas.width"
          :height="LAYOUT_CONFIG.canvas.height"
          fill="transparent"
          @click="handleBackgroundClick"
        />
        
        <!-- 阶段背景 -->
        <StageBackground
          v-for="layout in stageLayouts"
          :key="layout.stage"
          :layout="layout"
          :height="LAYOUT_CONFIG.canvas.height"
          :is-highlighted="store.highlightedStage === layout.stage"
          @click="handleStageClick"
        />
        
        <!-- 连线（普通状态） -->
        <ConnectionRenderer
          v-for="conn in normalConnections"
          :key="conn.id"
          :id="conn.id"
          :path="conn.path"
          :type="conn.type"
          :signal-name="conn.signalName"
          :bit-width="conn.bitWidth"
          :is-hovered="false"
          :is-animated="store.animationEnabled"
          :animation-speed="store.animationSpeed"
          @mouseenter="handleConnectionEnter"
          @mouseleave="handleConnectionLeave"
        />
        
        <!-- 组件 -->
        <ComponentRenderer
          v-for="{ id, layout, component } in componentLayouts"
          :key="id"
          :component="component"
          :layout="layout"
          :is-hovered="store.hoveredComponent === id"
          :is-selected="store.selectedComponent === id"
          :is-dimmed="isComponentDimmed(component.stage)"
          @mouseenter="handleComponentEnter"
          @mouseleave="handleComponentLeave"
          @click="handleComponentClick"
        />
        
        <!-- 悬停的连线（在组件之上显示） -->
        <ConnectionRenderer
          v-if="hoveredConnection"
          :key="'hovered-' + hoveredConnection.id"
          :id="hoveredConnection.id"
          :path="hoveredConnection.path"
          :type="hoveredConnection.type"
          :signal-name="hoveredConnection.signalName"
          :bit-width="hoveredConnection.bitWidth"
          :is-hovered="true"
          :is-animated="store.animationEnabled"
          :animation-speed="store.animationSpeed"
          @mouseenter="handleConnectionEnter"
          @mouseleave="handleConnectionLeave"
        />
      </g>
    </svg>
    
    <!-- Tooltip -->
    <Tooltip
      :visible="tooltipVisible"
      :x="tooltipX"
      :y="tooltipY"
      :title="tooltipData.title"
      :title-c-n="tooltipData.titleCN"
      :description="tooltipData.description"
      :signals="tooltipData.signals"
      :bit-width="tooltipData.bitWidth"
      :from-component="tooltipData.fromComponent"
      :to-component="tooltipData.toComponent"
      :connection-type="tooltipData.connectionType"
    />
    
    <!-- 缩放控制 -->
    <div class="zoom-controls">
      <button class="zoom-btn" @click="store.setZoom(store.zoom + 0.1)">+</button>
      <div class="zoom-level">{{ Math.round(store.zoom * 100) }}%</div>
      <button class="zoom-btn" @click="store.setZoom(store.zoom - 0.1)">−</button>
    </div>
  </div>
</template>

<style scoped>
.datapath-container {
  flex: 1;
  position: relative;
  overflow: hidden;
  background: transparent;
}

.datapath-svg {
  width: 100%;
  height: 100%;
  cursor: grab;
}

.datapath-svg:active {
  cursor: grabbing;
}

.zoom-controls {
  position: absolute;
  bottom: 20px;
  right: 20px;
  display: flex;
  flex-direction: column;
  gap: 4px;
  background: rgba(13, 21, 37, 0.95);
  border: 1px solid rgba(0, 229, 255, 0.2);
  border-radius: 8px;
  padding: 8px;
}

.zoom-btn {
  width: 32px;
  height: 32px;
  display: flex;
  align-items: center;
  justify-content: center;
  background: rgba(0, 229, 255, 0.1);
  border: 1px solid rgba(0, 229, 255, 0.2);
  border-radius: 4px;
  color: #80deea;
  font-size: 1.2rem;
  cursor: pointer;
  transition: all 0.2s ease;
}

.zoom-btn:hover {
  background: rgba(0, 229, 255, 0.2);
  color: #00e5ff;
}

.zoom-level {
  text-align: center;
  font-size: 0.75rem;
  color: #64748b;
  padding: 4px 0;
}
</style>
