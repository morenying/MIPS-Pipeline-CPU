<script setup lang="ts">
// 器件渲染组件
// 学号: 2023212167 | 姓名: 莫仁鹰

import { computed } from 'vue';
import type { CPUComponent, ComponentType } from '../types/cpu';
import type { ComponentLayout } from '../types/layout';
import { THEME } from '../styles/theme';

const props = defineProps<{
  component: CPUComponent;
  layout: ComponentLayout;
  isHovered: boolean;
  isSelected: boolean;
  isDimmed: boolean;
}>();

const emit = defineEmits<{
  (e: 'mouseenter', id: string): void;
  (e: 'mouseleave'): void;
  (e: 'click', id: string): void;
}>();

const fillId = computed(() => {
  const typeMap: Record<ComponentType, string> = {
    'pc': 'grad-pc',
    'memory': 'grad-memory',
    'register-file': 'grad-regfile',
    'alu': 'grad-alu',
    'control': 'grad-control',
    'mux': 'grad-mux',
    'pipeline-reg': 'grad-pipe',
    'adder': 'grad-adder',
    'hazard': 'grad-hazard',
    'forward': 'grad-forward',
    'predictor': 'grad-predictor',
    'extend': 'grad-extend',
    'sign-extend': 'grad-extend',
    'comparator': 'grad-alu',
    'shift': 'grad-adder'
  };
  return `url(#${typeMap[props.component.type] || 'grad-pc'})`;
});

const strokeColor = computed(() => {
  const theme = THEME.components[props.component.type];
  return theme?.stroke || '#48cae4';
});

const textColor = computed(() => {
  return '#e0f7fa';
});

function handleMouseEnter() {
  emit('mouseenter', props.component.id);
}

function handleMouseLeave() {
  emit('mouseleave');
}

function handleClick() {
  emit('click', props.component.id);
}
</script>

<template>
  <g
    class="component-group"
    :class="{ hovered: isHovered, selected: isSelected, dimmed: isDimmed }"
    :transform="`translate(${layout.position.x}, ${layout.position.y})`"
    @mouseenter="handleMouseEnter"
    @mouseleave="handleMouseLeave"
    @click="handleClick"
  >
    <!-- 发光效果背景 -->
    <rect
      v-if="isHovered || isSelected"
      :x="-4"
      :y="-4"
      :width="component.size.width + 8"
      :height="component.size.height + 8"
      :rx="12"
      fill="none"
      :stroke="strokeColor"
      stroke-width="2"
      opacity="0.5"
      filter="url(#aurora-glow)"
    />
    
    <!-- 主体矩形 -->
    <rect
      :width="component.size.width"
      :height="component.size.height"
      :rx="8"
      :fill="fillId"
      :stroke="strokeColor"
      stroke-width="2"
    />
    
    <!-- 组件名称 -->
    <text
      :x="component.size.width / 2"
      :y="component.size.height / 2 - 6"
      text-anchor="middle"
      dominant-baseline="middle"
      :fill="textColor"
      font-size="11"
      font-weight="600"
    >
      {{ component.name }}
    </text>
    
    <!-- 中文名称 -->
    <text
      :x="component.size.width / 2"
      :y="component.size.height / 2 + 10"
      text-anchor="middle"
      dominant-baseline="middle"
      fill="#80deea"
      font-size="9"
    >
      {{ component.nameCN }}
    </text>
  </g>
</template>

<style scoped>
.component-group {
  cursor: pointer;
  transition: opacity 0.2s ease;
}

.component-group.dimmed {
  opacity: 0.35;
}

.component-group.hovered rect,
.component-group.selected rect {
  filter: drop-shadow(0 0 12px rgba(0, 229, 255, 0.6));
}
</style>
