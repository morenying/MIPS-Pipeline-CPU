<script setup lang="ts">
// 缩放控制组件
// 学号: 2023212167 | 姓名: 莫仁鹰

import { computed } from 'vue';
import { useVisualizerStore } from '../stores/visualizer';

const store = useVisualizerStore();

const zoomPercent = computed(() => Math.round(store.zoom * 100));

const zoomLevels = [25, 50, 75, 100, 150, 200, 300, 400];

function zoomIn() {
  const currentIdx = zoomLevels.findIndex(z => z >= zoomPercent.value);
  if (currentIdx < zoomLevels.length - 1) {
    store.setZoom(zoomLevels[currentIdx + 1] / 100);
  }
}

function zoomOut() {
  const currentIdx = zoomLevels.findIndex(z => z >= zoomPercent.value);
  if (currentIdx > 0) {
    store.setZoom(zoomLevels[currentIdx - 1] / 100);
  }
}

function handleSliderChange(e: Event) {
  const value = parseInt((e.target as HTMLInputElement).value);
  store.setZoom(value / 100);
}

function resetZoom() {
  store.setZoom(1);
}
</script>

<template>
  <div class="zoom-controls">
    <button class="zoom-btn" @click="zoomIn" title="放大">
      <span class="icon">+</span>
    </button>
    
    <div class="zoom-slider-container">
      <input
        type="range"
        class="zoom-slider"
        min="25"
        max="400"
        :value="zoomPercent"
        @input="handleSliderChange"
      />
    </div>
    
    <button class="zoom-btn" @click="zoomOut" title="缩小">
      <span class="icon">−</span>
    </button>
    
    <div class="zoom-display" @click="resetZoom" title="点击重置为100%">
      {{ zoomPercent }}%
    </div>
  </div>
</template>

<style scoped>
.zoom-controls {
  position: absolute;
  bottom: 20px;
  right: 360px;
  display: flex;
  align-items: center;
  gap: 8px;
  background: rgba(13, 21, 37, 0.95);
  border: 1px solid rgba(0, 229, 255, 0.2);
  border-radius: 8px;
  padding: 8px 12px;
  backdrop-filter: blur(10px);
}

.zoom-btn {
  width: 28px;
  height: 28px;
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
  border-color: rgba(0, 229, 255, 0.4);
}

.zoom-btn:active {
  transform: scale(0.95);
}

.zoom-slider-container {
  width: 100px;
}

.zoom-slider {
  width: 100%;
  height: 4px;
  -webkit-appearance: none;
  appearance: none;
  background: rgba(0, 229, 255, 0.2);
  border-radius: 2px;
  outline: none;
  cursor: pointer;
}

.zoom-slider::-webkit-slider-thumb {
  -webkit-appearance: none;
  appearance: none;
  width: 14px;
  height: 14px;
  background: linear-gradient(135deg, #00e5ff, #00ffc8);
  border-radius: 50%;
  cursor: pointer;
  box-shadow: 0 0 8px rgba(0, 229, 255, 0.5);
  transition: transform 0.2s;
}

.zoom-slider::-webkit-slider-thumb:hover {
  transform: scale(1.2);
}

.zoom-slider::-moz-range-thumb {
  width: 14px;
  height: 14px;
  background: linear-gradient(135deg, #00e5ff, #00ffc8);
  border-radius: 50%;
  cursor: pointer;
  border: none;
  box-shadow: 0 0 8px rgba(0, 229, 255, 0.5);
}

.zoom-display {
  min-width: 48px;
  text-align: center;
  font-size: 0.8rem;
  color: #00ffc8;
  font-family: 'Consolas', monospace;
  cursor: pointer;
  padding: 4px 8px;
  border-radius: 4px;
  transition: background 0.2s;
}

.zoom-display:hover {
  background: rgba(0, 255, 200, 0.1);
}
</style>
