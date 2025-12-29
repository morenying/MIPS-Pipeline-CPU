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
const panStartPos = ref({ x: 0, y: 0 });

// 触摸状态
const lastTouchDistance = ref(0);
const lastTouchCenter = ref({ x: 0, y: 0 });

// 键盘平移步长
const PAN_STEP = 50;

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
  connectionType: '',
  inputConnections: [] as any[],
  outputConnections: [] as any[]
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

// 普通连线（非悬停、非相关状态）
const normalConnections = computed(() => {
  return connectionPaths.value.filter(conn => 
    conn.id !== store.hoveredConnection && !store.relatedConnectionIds.has(conn.id)
  );
});

// 与悬停组件相关的连线（需要在组件之上显示）
const relatedConnections = computed(() => {
  return connectionPaths.value.filter(conn => 
    conn.id !== store.hoveredConnection && store.relatedConnectionIds.has(conn.id)
  );
});

// 悬停的连线（需要在最上层显示）
const hoveredConnection = computed(() => {
  return connectionPaths.value.find(conn => conn.id === store.hoveredConnection);
});

// 判断连线是否与悬停组件相关
function isConnectionRelated(connId: string): boolean {
  return store.relatedConnectionIds.has(connId);
}

// 获取连线相对于悬停组件的类型（输入/输出）
function getConnectionRelatedType(conn: any): 'input' | 'output' | undefined {
  if (!store.hoveredComponent) return undefined;
  if (conn.to.componentId === store.hoveredComponent) return 'input';
  if (conn.from.componentId === store.hoveredComponent) return 'output';
  return undefined;
}

// 判断组件是否应该变淡（有交互但不是当前交互的组件）
function isComponentInteractionDimmed(componentId: string): boolean {
  if (!store.hasInteraction) return false;
  // 如果悬停的是组件，只有当前组件和相关连线的组件不变淡
  if (store.hoveredComponent) {
    if (componentId === store.hoveredComponent) return false;
    // 检查是否是相关连线的源或目标
    const { inputs, outputs } = store.hoveredComponentConnections;
    const relatedComponentIds = new Set([
      ...inputs.map(c => c.from.componentId),
      ...outputs.map(c => c.to.componentId)
    ]);
    if (relatedComponentIds.has(componentId)) return false;
    return true;
  }
  // 如果悬停的是连线，只有连线的源和目标组件不变淡
  if (store.hoveredConnection) {
    const conn = CONNECTIONS.find(c => c.id === store.hoveredConnection);
    if (conn) {
      if (componentId === conn.from.componentId || componentId === conn.to.componentId) {
        return false;
      }
    }
    return true;
  }
  return false;
}

// 判断连线是否应该变淡
function isConnectionDimmed(connId: string): boolean {
  if (!store.hasInteraction) return false;
  // 如果悬停的是组件，相关连线不变淡
  if (store.hoveredComponent) {
    return !store.relatedConnectionIds.has(connId);
  }
  // 如果悬停的是连线，只有当前连线不变淡
  if (store.hoveredConnection) {
    return connId !== store.hoveredConnection;
  }
  return false;
}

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
  // 左键直接拖拽（不需要Shift），或中键拖拽
  if (e.button === 0 || e.button === 1) {
    isDragging.value = true;
    dragStart.value = { x: e.clientX, y: e.clientY };
    panStartPos.value = { x: store.pan.x, y: store.pan.y };
    e.preventDefault();
  }
}

function handleMouseMove(e: MouseEvent) {
  if (isDragging.value) {
    const dx = e.clientX - dragStart.value.x;
    const dy = e.clientY - dragStart.value.y;
    store.setPan({
      x: panStartPos.value.x + dx,
      y: panStartPos.value.y + dy
    });
  }
}

function handleMouseUp() {
  isDragging.value = false;
}

// 触摸事件处理
function getTouchDistance(touches: TouchList): number {
  if (touches.length < 2) return 0;
  const dx = touches[0].clientX - touches[1].clientX;
  const dy = touches[0].clientY - touches[1].clientY;
  return Math.sqrt(dx * dx + dy * dy);
}

function getTouchCenter(touches: TouchList): { x: number; y: number } {
  if (touches.length < 2) {
    return { x: touches[0].clientX, y: touches[0].clientY };
  }
  return {
    x: (touches[0].clientX + touches[1].clientX) / 2,
    y: (touches[0].clientY + touches[1].clientY) / 2
  };
}

function handleTouchStart(e: TouchEvent) {
  if (e.touches.length === 1) {
    // 单指拖拽
    isDragging.value = true;
    dragStart.value = { x: e.touches[0].clientX, y: e.touches[0].clientY };
    panStartPos.value = { x: store.pan.x, y: store.pan.y };
  } else if (e.touches.length === 2) {
    // 双指缩放
    lastTouchDistance.value = getTouchDistance(e.touches);
    lastTouchCenter.value = getTouchCenter(e.touches);
    isDragging.value = false;
  }
  e.preventDefault();
}

function handleTouchMove(e: TouchEvent) {
  if (e.touches.length === 1 && isDragging.value) {
    // 单指拖拽
    const dx = e.touches[0].clientX - dragStart.value.x;
    const dy = e.touches[0].clientY - dragStart.value.y;
    store.setPan({
      x: panStartPos.value.x + dx,
      y: panStartPos.value.y + dy
    });
  } else if (e.touches.length === 2) {
    // 双指缩放
    const newDistance = getTouchDistance(e.touches);
    const newCenter = getTouchCenter(e.touches);
    
    if (lastTouchDistance.value > 0) {
      const scale = newDistance / lastTouchDistance.value;
      const newZoom = Math.max(0.25, Math.min(4, store.zoom * scale));
      store.setZoom(newZoom);
    }
    
    // 双指平移
    const dx = newCenter.x - lastTouchCenter.value.x;
    const dy = newCenter.y - lastTouchCenter.value.y;
    store.setPan({
      x: store.pan.x + dx,
      y: store.pan.y + dy
    });
    
    lastTouchDistance.value = newDistance;
    lastTouchCenter.value = newCenter;
  }
  e.preventDefault();
}

function handleTouchEnd(e: TouchEvent) {
  if (e.touches.length === 0) {
    isDragging.value = false;
    lastTouchDistance.value = 0;
  } else if (e.touches.length === 1) {
    // 从双指变为单指，重新开始拖拽
    isDragging.value = true;
    dragStart.value = { x: e.touches[0].clientX, y: e.touches[0].clientY };
    panStartPos.value = { x: store.pan.x, y: store.pan.y };
    lastTouchDistance.value = 0;
  }
}

// 键盘事件处理
function handleKeyDown(e: KeyboardEvent) {
  // 只在容器获得焦点时响应
  if (document.activeElement !== containerRef.value) return;
  
  switch (e.key) {
    case 'ArrowUp':
      store.setPan({ x: store.pan.x, y: store.pan.y + PAN_STEP });
      e.preventDefault();
      break;
    case 'ArrowDown':
      store.setPan({ x: store.pan.x, y: store.pan.y - PAN_STEP });
      e.preventDefault();
      break;
    case 'ArrowLeft':
      store.setPan({ x: store.pan.x + PAN_STEP, y: store.pan.y });
      e.preventDefault();
      break;
    case 'ArrowRight':
      store.setPan({ x: store.pan.x - PAN_STEP, y: store.pan.y });
      e.preventDefault();
      break;
    case '+':
    case '=':
      store.setZoom(Math.min(4, store.zoom + 0.1));
      e.preventDefault();
      break;
    case '-':
      store.setZoom(Math.max(0.25, store.zoom - 0.1));
      e.preventDefault();
      break;
    case '0':
      // 重置视图
      store.setPan({ x: 0, y: 0 });
      store.setZoom(1);
      e.preventDefault();
      break;
  }
}

// 平移按钮处理
function panUp() {
  store.setPan({ x: store.pan.x, y: store.pan.y + PAN_STEP });
}

function panDown() {
  store.setPan({ x: store.pan.x, y: store.pan.y - PAN_STEP });
}

function panLeft() {
  store.setPan({ x: store.pan.x + PAN_STEP, y: store.pan.y });
}

function panRight() {
  store.setPan({ x: store.pan.x - PAN_STEP, y: store.pan.y });
}

function resetView() {
  store.setPan({ x: 0, y: 0 });
  store.setZoom(1);
}

// 组件交互
function handleComponentEnter(id: string) {
  store.setHoveredComponent(id);
  const comp = COMPONENTS.find(c => c.id === id);
  if (comp) {
    // 获取输入和输出连线
    const inputConns = CONNECTIONS.filter(c => c.to.componentId === id).map(c => ({
      signalName: c.signalName,
      bitWidth: c.bitWidth,
      type: c.type,
      from: COMPONENTS.find(comp => comp.id === c.from.componentId)?.nameCN || c.from.componentId
    }));
    const outputConns = CONNECTIONS.filter(c => c.from.componentId === id).map(c => ({
      signalName: c.signalName,
      bitWidth: c.bitWidth,
      type: c.type,
      to: COMPONENTS.find(comp => comp.id === c.to.componentId)?.nameCN || c.to.componentId
    }));
    
    showTooltipForComponent(comp.name, comp.nameCN, comp.description, comp.signals, inputConns, outputConns);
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
function showTooltipForComponent(
  title: string, 
  titleCN: string, 
  description: string, 
  signals: any[],
  inputConnections: any[],
  outputConnections: any[]
) {
  tooltipData.value = { 
    title, 
    titleCN, 
    description, 
    signals, 
    bitWidth: 0,
    fromComponent: '',
    toComponent: '',
    connectionType: '',
    inputConnections,
    outputConnections
  };
  tooltipVisible.value = true;
}

function showTooltip(title: string, titleCN: string, description: string, signals: any[], bitWidth = 0) {
  tooltipData.value = { 
    title, 
    titleCN, 
    description, 
    signals, 
    bitWidth,
    fromComponent: '',
    toComponent: '',
    connectionType: '',
    inputConnections: [],
    outputConnections: []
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
    connectionType,
    inputConnections: [],
    outputConnections: []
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
  window.addEventListener('keydown', handleKeyDown);
  
  // 让容器可以获得焦点以接收键盘事件
  if (containerRef.value) {
    containerRef.value.tabIndex = 0;
  }
});

onUnmounted(() => {
  window.removeEventListener('mousemove', updateTooltipPosition);
  window.removeEventListener('mouseup', handleMouseUp);
  window.removeEventListener('keydown', handleKeyDown);
});
</script>

<template>
  <div
    ref="containerRef"
    class="datapath-container"
    @wheel="handleWheel"
    @mousedown="handleMouseDown"
    @mousemove="handleMouseMove"
    @touchstart="handleTouchStart"
    @touchmove="handleTouchMove"
    @touchend="handleTouchEnd"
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
        
        <!-- 连线（普通状态，不相关的） -->
        <ConnectionRenderer
          v-for="conn in normalConnections"
          :key="conn.id"
          :id="conn.id"
          :path="conn.path"
          :type="conn.type"
          :signal-name="conn.signalName"
          :bit-width="conn.bitWidth"
          :is-hovered="false"
          :is-related="false"
          :is-dimmed="isConnectionDimmed(conn.id)"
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
          :is-dimmed="isComponentInteractionDimmed(id) || isComponentDimmed(component.stage)"
          @mouseenter="handleComponentEnter"
          @mouseleave="handleComponentLeave"
          @click="handleComponentClick"
        />
        
        <!-- 与悬停组件相关的连线（在组件之上显示） -->
        <ConnectionRenderer
          v-for="conn in relatedConnections"
          :key="'related-' + conn.id"
          :id="conn.id"
          :path="conn.path"
          :type="conn.type"
          :signal-name="conn.signalName"
          :bit-width="conn.bitWidth"
          :is-hovered="false"
          :is-related="true"
          :is-dimmed="false"
          :related-type="getConnectionRelatedType(conn)"
          :is-animated="store.animationEnabled"
          :animation-speed="store.animationSpeed"
          @mouseenter="handleConnectionEnter"
          @mouseleave="handleConnectionLeave"
        />
        
        <!-- 悬停的连线（在最上层显示） -->
        <!-- 悬停的连线（在最上层显示） -->
        <ConnectionRenderer
          v-if="hoveredConnection"
          :key="'hovered-' + hoveredConnection.id"
          :id="hoveredConnection.id"
          :path="hoveredConnection.path"
          :type="hoveredConnection.type"
          :signal-name="hoveredConnection.signalName"
          :bit-width="hoveredConnection.bitWidth"
          :is-hovered="true"
          :is-related="false"
          :is-dimmed="false"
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
      :input-connections="tooltipData.inputConnections"
      :output-connections="tooltipData.outputConnections"
    />
    
    <!-- 平移控制 -->
    <div class="pan-controls">
      <button class="pan-btn pan-up" @click="panUp" title="向上平移 (↑)">▲</button>
      <div class="pan-row">
        <button class="pan-btn pan-left" @click="panLeft" title="向左平移 (←)">◀</button>
        <button class="pan-btn pan-center" @click="resetView" title="重置视图 (0)">⟲</button>
        <button class="pan-btn pan-right" @click="panRight" title="向右平移 (→)">▶</button>
      </div>
      <button class="pan-btn pan-down" @click="panDown" title="向下平移 (↓)">▼</button>
    </div>
    
    <!-- 缩放控制 -->
    <div class="zoom-controls">
      <button class="zoom-btn" @click="store.setZoom(store.zoom + 0.1)" title="放大 (+)">+</button>
      <div class="zoom-level">{{ Math.round(store.zoom * 100) }}%</div>
      <button class="zoom-btn" @click="store.setZoom(store.zoom - 0.1)" title="缩小 (-)">−</button>
    </div>
    
    <!-- 操作提示 -->
    <div class="controls-hint">
      <span>🖱️ 拖拽平移</span>
      <span>🔍 滚轮缩放</span>
      <span>⌨️ 方向键/+−/0</span>
    </div>
  </div>
</template>

<style scoped>
.datapath-container {
  flex: 1;
  position: relative;
  overflow: hidden;
  background: transparent;
  outline: none;
}

.datapath-svg {
  width: 100%;
  height: 100%;
  cursor: grab;
  touch-action: none;
}

.datapath-svg:active {
  cursor: grabbing;
}

.pan-controls {
  position: absolute;
  bottom: 20px;
  left: 20px;
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 2px;
  background: rgba(13, 21, 37, 0.95);
  border: 1px solid rgba(0, 229, 255, 0.2);
  border-radius: 8px;
  padding: 8px;
}

.pan-row {
  display: flex;
  gap: 2px;
}

.pan-btn {
  width: 28px;
  height: 28px;
  display: flex;
  align-items: center;
  justify-content: center;
  background: rgba(0, 229, 255, 0.1);
  border: 1px solid rgba(0, 229, 255, 0.2);
  border-radius: 4px;
  color: #80deea;
  font-size: 0.8rem;
  cursor: pointer;
  transition: all 0.2s ease;
}

.pan-btn:hover {
  background: rgba(0, 229, 255, 0.2);
  color: #00e5ff;
}

.pan-btn:active {
  background: rgba(0, 229, 255, 0.3);
  transform: scale(0.95);
}

.pan-center {
  font-size: 1rem;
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

.controls-hint {
  position: absolute;
  bottom: 20px;
  left: 50%;
  transform: translateX(-50%);
  display: flex;
  gap: 16px;
  background: rgba(13, 21, 37, 0.85);
  border: 1px solid rgba(0, 229, 255, 0.15);
  border-radius: 20px;
  padding: 6px 16px;
  font-size: 0.75rem;
  color: #64748b;
}

.controls-hint span {
  white-space: nowrap;
}
</style>
