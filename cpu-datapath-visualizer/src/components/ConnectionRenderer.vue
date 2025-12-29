<script setup lang="ts">
// 连线渲染组件 - 正交布线可视化
// 学号: 2023212167 | 姓名: 莫仁鹰

import { computed } from 'vue';
import type { Point, ConnectionType } from '../types/cpu';

const props = defineProps<{
  id: string;
  path: Point[];
  type: ConnectionType;
  signalName: string;
  bitWidth: number;
  isHovered: boolean;
  isRelated: boolean;  // 是否与悬停组件相关
  relatedType?: 'input' | 'output';  // 相关类型：输入还是输出
  isDimmed: boolean;   // 是否变淡（有其他交互时）
  isAnimated: boolean;
  animationSpeed: 'slow' | 'normal' | 'fast';
}>();

const emit = defineEmits<{
  (e: 'mouseenter', id: string): void;
  (e: 'mouseleave'): void;
}>();

// 生成SVG路径字符串
const pathD = computed(() => {
  if (props.path.length < 2) return '';
  
  let d = `M ${props.path[0].x} ${props.path[0].y}`;
  for (let i = 1; i < props.path.length; i++) {
    d += ` L ${props.path[i].x} ${props.path[i].y}`;
  }
  return d;
});

// 连线样式
const strokeColor = computed(() => {
  // 保持原来的颜色，不改变
  const colors: Record<ConnectionType, string> = {
    data: '#00e5ff',
    control: '#00ffc8',
    forward: '#a78bfa',
    writeback: '#00ffaa'
  };
  return colors[props.type];
});

const strokeWidth = computed(() => {
  if (props.isHovered) return 4;
  if (props.isRelated) return 2.5;  // 相关连线稍微加粗
  const widths: Record<ConnectionType, number> = {
    data: 2,
    control: 1.5,
    forward: 2,
    writeback: 2.5
  };
  return widths[props.type];
});

const strokeDasharray = computed(() => {
  const dashes: Record<ConnectionType, string> = {
    data: 'none',
    control: '6,4',
    forward: '4,4',
    writeback: 'none'
  };
  return dashes[props.type];
});

const markerEnd = computed(() => {
  // 使用原来的箭头
  const markers: Record<ConnectionType, string> = {
    data: 'url(#arrow-data)',
    control: 'url(#arrow-control)',
    forward: 'url(#arrow-forward)',
    writeback: 'url(#arrow-writeback)'
  };
  return markers[props.type];
});

const animationDuration = computed(() => {
  const speeds = { slow: '2s', normal: '1s', fast: '0.5s' };
  return speeds[props.animationSpeed];
});

// 连线透明度
const strokeOpacity = computed(() => {
  if (props.isHovered || props.isRelated) return 1;
  if (props.isDimmed) return 0.25;  // 变淡
  return 1;
});

// 是否显示标签 - 只在悬停连线时显示，相关连线不显示标签避免遮挡
const showLabel = computed(() => {
  return props.isHovered;
});

// 标签背景色
const labelBgColor = computed(() => {
  return 'rgba(13, 26, 45, 0.95)';
});

function handleMouseEnter() {
  emit('mouseenter', props.id);
}

function handleMouseLeave() {
  emit('mouseleave');
}
</script>

<template>
  <g class="connection-group" :class="{ 'is-related': isRelated }">
    <!-- 透明的宽点击区域（方便鼠标交互） -->
    <path
      :d="pathD"
      fill="none"
      stroke="transparent"
      stroke-width="16"
      stroke-linecap="round"
      stroke-linejoin="round"
      style="cursor: pointer;"
      @mouseenter="handleMouseEnter"
      @mouseleave="handleMouseLeave"
    />
    
    <!-- 发光背景线（悬停或相关时显示） -->
    <path
      v-if="isHovered || isRelated"
      :d="pathD"
      fill="none"
      :stroke="strokeColor"
      :stroke-width="strokeWidth + 3"
      stroke-linecap="round"
      stroke-linejoin="round"
      :opacity="isHovered ? 0.4 : 0.2"
      filter="url(#aurora-glow)"
      pointer-events="none"
    />
    
    <!-- 主连线 -->
    <path
      :d="pathD"
      fill="none"
      :stroke="strokeColor"
      :stroke-width="strokeWidth"
      :stroke-opacity="strokeOpacity"
      :stroke-dasharray="isAnimated && type === 'data' ? '10,5' : strokeDasharray"
      stroke-linecap="round"
      stroke-linejoin="round"
      :marker-end="markerEnd"
      :class="{ animated: isAnimated && type === 'data' }"
      :style="{ '--animation-duration': animationDuration }"
      pointer-events="none"
    />
    
    <!-- 信号名标签（只在悬停连线时显示） -->
    <g v-if="showLabel && path.length >= 2" pointer-events="none">
      <rect
        :x="(path[0].x + path[Math.floor(path.length/2)].x) / 2 - 50"
        :y="(path[0].y + path[Math.floor(path.length/2)].y) / 2 - 12"
        width="100"
        height="24"
        rx="4"
        :fill="labelBgColor"
        :stroke="strokeColor"
        stroke-width="1"
      />
      <text
        :x="(path[0].x + path[Math.floor(path.length/2)].x) / 2"
        :y="(path[0].y + path[Math.floor(path.length/2)].y) / 2 + 4"
        text-anchor="middle"
        fill="#e0f7fa"
        font-size="10"
        font-weight="500"
      >
        {{ signalName }} [{{ bitWidth }}]
      </text>
    </g>
  </g>
</template>

<style scoped>
.connection-group path {
  cursor: pointer;
  transition: stroke-width 0.2s ease, stroke 0.2s ease, stroke-opacity 0.2s ease;
}

.connection-group path.animated {
  animation: data-flow var(--animation-duration, 1s) linear infinite;
}

@keyframes data-flow {
  from { stroke-dashoffset: 15; }
  to { stroke-dashoffset: 0; }
}
</style>
