<script setup lang="ts">
// 信息面板组件
// 学号: 2023212167 | 姓名: 莫仁鹰

import { computed } from 'vue';
import { useVisualizerStore } from '../stores/visualizer';
import { CPU_ARCHITECTURE } from '../data/cpuData';
import { INSTRUCTION_CATEGORIES, INSTRUCTIONS } from '../data/instructionSet';
import { HAZARD_TYPES, BRANCH_PREDICTOR_STATES } from '../data/controlSignals';

const store = useVisualizerStore();

const selectedComponent = computed(() => store.selectedComponentInfo);

const instructionCount = computed(() => {
  return {
    total: INSTRUCTIONS.length,
    R: INSTRUCTIONS.filter(i => i.format === 'R').length,
    I: INSTRUCTIONS.filter(i => i.format === 'I').length,
    J: INSTRUCTIONS.filter(i => i.format === 'J').length
  };
});
</script>

<template>
  <div class="info-panel">
    <!-- 选中组件信息 -->
    <div v-if="selectedComponent" class="panel-section">
      <h3 class="panel-title">{{ selectedComponent.name }}</h3>
      <p class="component-name-cn">{{ selectedComponent.nameCN }}</p>
      <p class="component-desc">{{ selectedComponent.description }}</p>
      
      <div class="signals-section">
        <h4 class="section-subtitle">信号列表</h4>
        <div class="signal-list">
          <div
            v-for="signal in selectedComponent.signals"
            :key="signal.name"
            class="signal-item"
          >
            <span class="signal-name">{{ signal.name }}</span>
            <span class="signal-dir">
              {{ signal.direction === 'input' ? '输入' : signal.direction === 'output' ? '输出' : '双向' }}
            </span>
            <span class="signal-width">[{{ signal.width }}]</span>
          </div>
        </div>
      </div>
    </div>

    <!-- CPU架构参数 -->
    <div v-else class="panel-section">
      <h3 class="panel-title">🌌 CPU架构参数</h3>
      
      <div class="info-grid">
        <div class="info-item">
          <span class="label">数据位宽</span>
          <span class="value">{{ CPU_ARCHITECTURE.dataWidth }} bits</span>
        </div>
        <div class="info-item">
          <span class="label">寄存器数量</span>
          <span class="value">{{ CPU_ARCHITECTURE.registerCount }}</span>
        </div>
        <div class="info-item">
          <span class="label">指令存储器</span>
          <span class="value">{{ CPU_ARCHITECTURE.instructionMemorySize }} words</span>
        </div>
        <div class="info-item">
          <span class="label">数据存储器</span>
          <span class="value">{{ CPU_ARCHITECTURE.dataMemorySize }} words</span>
        </div>
        <div class="info-item">
          <span class="label">BHT大小</span>
          <span class="value">{{ CPU_ARCHITECTURE.bhtSize }} entries</span>
        </div>
        <div class="info-item">
          <span class="label">预测器状态</span>
          <span class="value">{{ CPU_ARCHITECTURE.bhtStateWidth }}-bit</span>
        </div>
      </div>
    </div>

    <!-- 指令集统计 -->
    <div class="panel-section">
      <h3 class="panel-title">📋 指令集 ({{ instructionCount.total }}条)</h3>
      
      <div class="instruction-stats">
        <div class="stat-item r-type">
          <span class="stat-label">R-Type</span>
          <span class="stat-value">{{ instructionCount.R }}</span>
        </div>
        <div class="stat-item i-type">
          <span class="stat-label">I-Type</span>
          <span class="stat-value">{{ instructionCount.I }}</span>
        </div>
        <div class="stat-item j-type">
          <span class="stat-label">J-Type</span>
          <span class="stat-value">{{ instructionCount.J }}</span>
        </div>
      </div>

      <div class="category-list">
        <div
          v-for="(cat, key) in INSTRUCTION_CATEGORIES"
          :key="key"
          class="category-item"
        >
          <span class="cat-name">{{ cat.name }}</span>
          <span class="cat-count">{{ cat.instructions.length }}</span>
        </div>
      </div>
    </div>

    <!-- 冒险处理 -->
    <div class="panel-section">
      <h3 class="panel-title">⚠️ 冒险处理</h3>
      
      <div class="hazard-list">
        <div
          v-for="(hazard, key) in HAZARD_TYPES"
          :key="key"
          class="hazard-item"
        >
          <div class="hazard-name">{{ hazard.name }}</div>
          <div class="hazard-solution">{{ hazard.solution }}</div>
        </div>
      </div>
    </div>

    <!-- 分支预测器状态 -->
    <div class="panel-section">
      <h3 class="panel-title">🔮 分支预测器</h3>
      
      <div class="predictor-states">
        <div
          v-for="state in BRANCH_PREDICTOR_STATES"
          :key="state.state"
          class="state-item"
          :class="{ taken: state.prediction }"
        >
          <span class="state-code">{{ state.value }}</span>
          <span class="state-name">{{ state.state }}</span>
          <span class="state-pred">{{ state.prediction ? '跳转' : '不跳' }}</span>
        </div>
      </div>
    </div>

    <!-- 学生信息 -->
    <div class="panel-section student-info">
      <div class="student-row">
        <span class="label">学号</span>
        <span class="value">2023212167</span>
      </div>
      <div class="student-row">
        <span class="label">姓名</span>
        <span class="value">莫仁鹰</span>
      </div>
    </div>
  </div>
</template>

<style scoped>
.info-panel {
  width: 320px;
  height: 100%;
  background: linear-gradient(180deg, rgba(13, 21, 37, 0.95) 0%, rgba(10, 14, 26, 0.98) 100%);
  border-left: 1px solid rgba(0, 229, 255, 0.15);
  overflow-y: auto;
  padding: 16px;
}

.info-panel::-webkit-scrollbar {
  width: 6px;
}

.info-panel::-webkit-scrollbar-track {
  background: rgba(0, 0, 0, 0.2);
}

.info-panel::-webkit-scrollbar-thumb {
  background: rgba(0, 229, 255, 0.3);
  border-radius: 3px;
}

.panel-section {
  margin-bottom: 20px;
  padding-bottom: 16px;
  border-bottom: 1px solid rgba(0, 229, 255, 0.1);
}

.panel-title {
  font-size: 1rem;
  font-weight: 600;
  color: #00e5ff;
  margin-bottom: 12px;
}

.component-name-cn {
  font-size: 0.9rem;
  color: #00ffc8;
  margin-bottom: 8px;
}

.component-desc {
  font-size: 0.8rem;
  color: #80deea;
  line-height: 1.5;
  margin-bottom: 12px;
}

.section-subtitle {
  font-size: 0.85rem;
  color: #64748b;
  margin-bottom: 8px;
  text-transform: uppercase;
  letter-spacing: 0.5px;
}

.signal-list {
  display: flex;
  flex-direction: column;
  gap: 4px;
}

.signal-item {
  display: flex;
  align-items: center;
  padding: 6px 8px;
  background: rgba(0, 229, 255, 0.05);
  border-radius: 4px;
  font-size: 0.75rem;
}

.signal-name {
  flex: 1;
  color: #e0f7fa;
  font-family: 'Consolas', monospace;
}

.signal-dir {
  color: #64748b;
  margin-right: 8px;
}

.signal-width {
  color: #00ffc8;
  font-family: 'Consolas', monospace;
}

.info-grid {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 8px;
}

.info-item {
  display: flex;
  flex-direction: column;
  padding: 8px;
  background: rgba(0, 229, 255, 0.05);
  border-radius: 4px;
}

.info-item .label {
  font-size: 0.7rem;
  color: #64748b;
  margin-bottom: 2px;
}

.info-item .value {
  font-size: 0.85rem;
  color: #00ffc8;
  font-weight: 500;
}

.instruction-stats {
  display: flex;
  gap: 8px;
  margin-bottom: 12px;
}

.stat-item {
  flex: 1;
  padding: 8px;
  border-radius: 4px;
  text-align: center;
}

.stat-item.r-type { background: rgba(0, 229, 255, 0.1); }
.stat-item.i-type { background: rgba(0, 255, 200, 0.1); }
.stat-item.j-type { background: rgba(167, 139, 250, 0.1); }

.stat-label {
  display: block;
  font-size: 0.7rem;
  color: #64748b;
}

.stat-value {
  display: block;
  font-size: 1.1rem;
  font-weight: 600;
  color: #e0f7fa;
}

.category-list {
  display: flex;
  flex-direction: column;
  gap: 4px;
}

.category-item {
  display: flex;
  justify-content: space-between;
  padding: 6px 8px;
  background: rgba(0, 0, 0, 0.2);
  border-radius: 4px;
  font-size: 0.8rem;
}

.cat-name { color: #80deea; }
.cat-count { color: #00ffc8; }

.hazard-list {
  display: flex;
  flex-direction: column;
  gap: 8px;
}

.hazard-item {
  padding: 8px;
  background: rgba(244, 114, 182, 0.08);
  border-left: 3px solid #f472b6;
  border-radius: 0 4px 4px 0;
}

.hazard-name {
  font-size: 0.85rem;
  color: #f472b6;
  font-weight: 500;
  margin-bottom: 4px;
}

.hazard-solution {
  font-size: 0.75rem;
  color: #80deea;
}

.predictor-states {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 6px;
}

.state-item {
  display: flex;
  align-items: center;
  gap: 6px;
  padding: 6px 8px;
  background: rgba(0, 0, 0, 0.2);
  border-radius: 4px;
  font-size: 0.75rem;
}

.state-item.taken {
  background: rgba(0, 255, 200, 0.1);
}

.state-code {
  font-family: 'Consolas', monospace;
  color: #00e5ff;
}

.state-name {
  color: #e0f7fa;
  flex: 1;
}

.state-pred {
  color: #64748b;
  font-size: 0.7rem;
}

.student-info {
  background: linear-gradient(135deg, rgba(0, 229, 255, 0.08) 0%, rgba(0, 255, 200, 0.08) 100%);
  border-radius: 8px;
  padding: 12px;
  border: none;
}

.student-row {
  display: flex;
  justify-content: space-between;
  padding: 4px 0;
}

.student-row .label {
  color: #64748b;
  font-size: 0.8rem;
}

.student-row .value {
  color: #00ffc8;
  font-weight: 600;
  font-size: 0.9rem;
}
</style>
