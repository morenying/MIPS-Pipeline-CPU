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

function handleMouseEnter() {
  emit('mouseenter', props.id);
}

function handleMouseLeave() {
  emit('mouseleave');
}
</script>

<template>
  <g class="connection-group">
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
    
    <!-- 发光背景线（悬停时显示） -->
    <path
      v-if="isHovered"
      :d="pathD"
      fill="none"
      :stroke="strokeColor"
      :stroke-width="strokeWidth + 4"
      stroke-linecap="round"
      stroke-linejoin="round"
      opacity="0.3"
      filter="url(#aurora-glow)"
      pointer-events="none"
    />
    
    <!-- 主连线 -->
    <path
      :d="pathD"
      fill="none"
      :stroke="strokeColor"
      :stroke-width="strokeWidth"
      :stroke-dasharray="isAnimated && type === 'data' ? '10,5' : strokeDasharray"
      stroke-linecap="round"
      stroke-linejoin="round"
      :marker-end="markerEnd"
      :class="{ animated: isAnimated && type === 'data' }"
      :style="{ '--animation-duration': animationDuration }"
      pointer-events="none"
    />
    
    <!-- 信号名标签（悬停时显示） -->
    <g v-if="isHovered && path.length >= 2" pointer-events="none">
      <rect
        :x="(path[0].x + path[Math.floor(path.length/2)].x) / 2 - 40"
        :y="(path[0].y + path[Math.floor(path.length/2)].y) / 2 - 12"
        width="80"
        height="24"
        rx="4"
        fill="rgba(13, 26, 45, 0.95)"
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
  transition: stroke-width 0.2s ease;
}

.connection-group path.animated {
  animation: data-flow var(--animation-duration, 1s) linear infinite;
}

@keyframes data-flow {
  from { stroke-dashoffset: 15; }
  to { stroke-dashoffset: 0; }
}
</style>
