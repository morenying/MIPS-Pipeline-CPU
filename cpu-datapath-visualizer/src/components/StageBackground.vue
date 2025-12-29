<script setup lang="ts">
// 流水线阶段背景组件
// 学号: 2023212167 | 姓名: 莫仁鹰

import { computed } from 'vue';
import type { PipelineStage } from '../types/cpu';
import type { StageLayout } from '../types/layout';
import { THEME } from '../styles/theme';

const props = defineProps<{
  layout: StageLayout;
  height: number;
  isHighlighted: boolean;
}>();

const emit = defineEmits<{
  (e: 'click', stage: PipelineStage): void;
}>();

const bgColor = computed(() => {
  const colors = THEME.stages[props.layout.stage];
  return props.isHighlighted 
    ? colors.bg.replace('0.06', '0.15').replace('0.08', '0.18')
    : colors.bg;
});

const borderColor = computed(() => {
  const colors = THEME.stages[props.layout.stage];
  return props.isHighlighted
    ? colors.border.replace('0.2', '0.5').replace('0.25', '0.6')
    : colors.border;
});

function handleClick() {
  emit('click', props.layout.stage);
}
</script>

<template>
  <g class="stage-background" @click="handleClick">
    <!-- 阶段背景矩形 -->
    <rect
      :x="layout.x"
      :y="60"
      :width="layout.width"
      :height="height - 80"
      :fill="bgColor"
      :stroke="borderColor"
      stroke-width="1"
      rx="8"
    />
    
    <!-- 阶段标签背景 -->
    <rect
      :x="layout.x + layout.width / 2 - 35"
      :y="20"
      width="70"
      height="32"
      rx="6"
      fill="rgba(13, 26, 45, 0.9)"
      :stroke="borderColor"
      stroke-width="1"
    />
    
    <!-- 英文标签 -->
    <text
      :x="layout.x + layout.width / 2"
      :y="32"
      text-anchor="middle"
      fill="#00e5ff"
      font-size="14"
      font-weight="700"
    >
      {{ layout.label }}
    </text>
    
    <!-- 中文标签 -->
    <text
      :x="layout.x + layout.width / 2"
      :y="46"
      text-anchor="middle"
      fill="#80deea"
      font-size="10"
    >
      {{ layout.labelCN }}
    </text>
  </g>
</template>

<style scoped>
.stage-background {
  cursor: pointer;
}

.stage-background:hover rect:first-child {
  filter: brightness(1.2);
}
</style>
