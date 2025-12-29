<script setup lang="ts">
// Tooltip悬浮提示组件
// 学号: 2023212167 | 姓名: 莫仁鹰

import { computed, type CSSProperties } from 'vue';
import type { Signal } from '../types/cpu';

const props = defineProps<{
  visible: boolean;
  x: number;
  y: number;
  title: string;
  titleCN?: string;
  description: string;
  signals?: Signal[];
  bitWidth?: number;
}>();

const style = computed<CSSProperties>(() => ({
  left: `${props.x}px`,
  top: `${props.y}px`,
  opacity: props.visible ? 1 : 0,
  pointerEvents: props.visible ? 'auto' : 'none'
}));
</script>

<template>
  <Teleport to="body">
    <div class="tooltip" :style="style">
      <div class="tooltip-header">
        <span class="tooltip-title">{{ title }}</span>
        <span v-if="titleCN" class="tooltip-title-cn">{{ titleCN }}</span>
      </div>
      
      <p class="tooltip-desc">{{ description }}</p>
      
      <div v-if="bitWidth" class="tooltip-bitwidth">
        位宽: <span class="value">{{ bitWidth }} bits</span>
      </div>
      
      <div v-if="signals && signals.length > 0" class="tooltip-signals">
        <div class="signals-title">信号列表</div>
        <div
          v-for="signal in signals.slice(0, 5)"
          :key="signal.name"
          class="tooltip-signal"
        >
          <span class="name">{{ signal.name }}</span>
          <span class="direction">{{ signal.direction === 'input' ? '→' : signal.direction === 'output' ? '←' : '↔' }}</span>
          <span class="width">[{{ signal.width }}]</span>
        </div>
        <div v-if="signals.length > 5" class="more-signals">
          +{{ signals.length - 5 }} more...
        </div>
      </div>
    </div>
  </Teleport>
</template>

<style scoped>
.tooltip {
  position: fixed;
  max-width: 320px;
  padding: 12px 16px;
  background: linear-gradient(135deg, rgba(13, 26, 45, 0.98) 0%, rgba(10, 14, 26, 0.98) 100%);
  border: 1px solid rgba(0, 229, 255, 0.3);
  border-radius: 8px;
  box-shadow: 0 4px 20px rgba(0, 0, 0, 0.5), 0 0 30px rgba(0, 229, 255, 0.15);
  z-index: 1000;
  pointer-events: none;
  backdrop-filter: blur(10px);
  transition: opacity 0.15s ease;
}

.tooltip-header {
  margin-bottom: 8px;
}

.tooltip-title {
  display: block;
  font-size: 1rem;
  font-weight: 600;
  color: #00e5ff;
}

.tooltip-title-cn {
  display: block;
  font-size: 0.85rem;
  color: #00ffc8;
  margin-top: 2px;
}

.tooltip-desc {
  font-size: 0.8rem;
  color: #80deea;
  line-height: 1.5;
  margin-bottom: 8px;
}

.tooltip-bitwidth {
  font-size: 0.8rem;
  color: #64748b;
  margin-bottom: 8px;
}

.tooltip-bitwidth .value {
  color: #00ffc8;
  font-weight: 500;
}

.tooltip-signals {
  border-top: 1px solid rgba(0, 229, 255, 0.15);
  padding-top: 8px;
}

.signals-title {
  font-size: 0.75rem;
  color: #64748b;
  margin-bottom: 6px;
  text-transform: uppercase;
  letter-spacing: 0.5px;
}

.tooltip-signal {
  display: flex;
  align-items: center;
  gap: 8px;
  font-size: 0.75rem;
  padding: 3px 0;
  color: #80deea;
}

.tooltip-signal .name {
  flex: 1;
  color: #e0f7fa;
  font-family: 'Consolas', monospace;
}

.tooltip-signal .direction {
  color: #64748b;
}

.tooltip-signal .width {
  color: #00ffc8;
  font-family: 'Consolas', monospace;
}

.more-signals {
  font-size: 0.7rem;
  color: #64748b;
  font-style: italic;
  margin-top: 4px;
}
</style>
