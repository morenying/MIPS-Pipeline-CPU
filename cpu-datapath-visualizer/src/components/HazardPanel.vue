<template>
  <div class="hazard-panel">
    <h3 class="panel-title">⚠️ 冒险与前推</h3>
    
    <!-- 冒险类型 -->
    <div class="hazard-section">
      <h4>冒险类型</h4>
      <div class="hazard-types">
        <div 
          v-for="hazard in hazardTypes" 
          :key="hazard.id"
          :class="['hazard-card', { expanded: expandedHazard === hazard.id }]"
          @click="toggleHazard(hazard.id)"
        >
          <div class="hazard-header">
            <span class="hazard-icon">{{ hazard.icon }}</span>
            <span class="hazard-name">{{ hazard.name }}</span>
            <span class="expand-icon">{{ expandedHazard === hazard.id ? '▼' : '▶' }}</span>
          </div>
          <div v-if="expandedHazard === hazard.id" class="hazard-content">
            <p class="hazard-desc">{{ hazard.description }}</p>
            <div class="hazard-example">
              <div class="example-label">示例:</div>
              <pre class="example-code">{{ hazard.example }}</pre>
            </div>
            <div class="hazard-solution">
              <div class="solution-label">解决方案:</div>
              <div class="solution-text">{{ hazard.solution }}</div>
            </div>
          </div>
        </div>
      </div>
    </div>

    <!-- 前推路径 -->
    <div class="forward-section">
      <h4>前推路径</h4>
      <div class="forward-paths">
        <div v-for="path in forwardPaths" :key="path.id" class="forward-path">
          <div class="path-header">
            <span class="path-from">{{ path.from }}</span>
            <span class="path-arrow">→</span>
            <span class="path-to">{{ path.to }}</span>
          </div>
          <div class="path-desc">{{ path.description }}</div>
          <div class="path-signal">
            <span class="signal-label">控制信号:</span>
            <span class="signal-value">{{ path.signal }}</span>
          </div>
        </div>
      </div>
    </div>

    <!-- 分支预测器状态机 -->
    <div class="predictor-section">
      <h4>🔮 分支预测器 (2位饱和计数器)</h4>
      <div class="state-machine">
        <svg viewBox="0 0 300 150" class="state-diagram">
          <!-- 状态节点 -->
          <g v-for="state in predictorStates" :key="state.id">
            <circle 
              :cx="state.x" 
              :cy="state.y" 
              r="25"
              :class="['state-circle', { active: activeState === state.id }]"
              @click="activeState = state.id"
            />
            <text :x="state.x" :y="state.y - 5" class="state-name">{{ state.name }}</text>
            <text :x="state.x" :y="state.y + 10" class="state-bits">{{ state.bits }}</text>
          </g>
          
          <!-- 转换箭头 -->
          <g class="transitions">
            <!-- SNT -> WNT (Taken) -->
            <path d="M 75 75 Q 112 40 150 75" class="transition-path" marker-end="url(#arrowhead)"/>
            <text x="112" y="45" class="transition-label">T</text>
            
            <!-- WNT -> SNT (Not Taken) -->
            <path d="M 150 75 Q 112 110 75 75" class="transition-path" marker-end="url(#arrowhead)"/>
            <text x="112" y="115" class="transition-label">NT</text>
            
            <!-- WNT -> WT (Taken) -->
            <path d="M 175 75 Q 187 40 225 75" class="transition-path" marker-end="url(#arrowhead)"/>
            <text x="200" y="45" class="transition-label">T</text>
            
            <!-- WT -> WNT (Not Taken) -->
            <path d="M 225 75 Q 187 110 150 75" class="transition-path" marker-end="url(#arrowhead)"/>
            <text x="187" y="115" class="transition-label">NT</text>
            
            <!-- WT -> ST (Taken) -->
            <path d="M 250 75 L 275 75" class="transition-path short" marker-end="url(#arrowhead)"/>
            
            <!-- ST -> WT (Not Taken) -->
            <path d="M 275 75 Q 262 110 225 75" class="transition-path" marker-end="url(#arrowhead)"/>
            <text x="262" y="115" class="transition-label">NT</text>
            
            <!-- 自环 -->
            <path d="M 50 60 Q 30 40 50 75" class="transition-path self" marker-end="url(#arrowhead)"/>
            <text x="25" y="55" class="transition-label">NT</text>
          </g>
          
          <!-- 箭头定义 -->
          <defs>
            <marker id="arrowhead" markerWidth="6" markerHeight="6" refX="5" refY="3" orient="auto">
              <polygon points="0 0, 6 3, 0 6" fill="#00ffc8"/>
            </marker>
          </defs>
        </svg>
        
        <div class="state-legend">
          <div v-for="state in predictorStates" :key="state.id" class="legend-item">
            <span class="legend-bits">{{ state.bits }}</span>
            <span class="legend-name">{{ state.fullName }}</span>
            <span class="legend-predict">{{ state.predict }}</span>
          </div>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref } from 'vue';

const expandedHazard = ref<string | null>('data');
const activeState = ref<string>('SNT');

const hazardTypes = [
  {
    id: 'data',
    name: '数据冒险 (RAW)',
    icon: '📊',
    description: '后续指令需要使用前面指令的计算结果，但结果尚未写回寄存器堆。',
    example: `ADD $1, $2, $3   # 写入$1
SUB $4, $1, $5   # 读取$1 (冒险!)`,
    solution: '通过前推(Forwarding)从EX/MEM或MEM/WB阶段直接获取数据'
  },
  {
    id: 'loaduse',
    name: 'Load-Use冒险',
    icon: '💾',
    description: 'LW指令后紧跟使用加载数据的指令，数据在MEM阶段才可用，无法前推。',
    example: `LW  $1, 0($2)    # 加载$1
ADD $3, $1, $4   # 使用$1 (冒险!)`,
    solution: '插入一个流水线气泡(Stall)，等待数据从内存读出'
  },
  {
    id: 'control',
    name: '控制冒险',
    icon: '🔀',
    description: '分支指令的目标地址在ID阶段才能确定，此时IF阶段已取出错误指令。',
    example: `BEQ $1, $2, target  # 分支判断
ADD $3, $4, $5      # 可能需要冲刷`,
    solution: '使用分支预测器预测分支方向，预测错误时冲刷流水线'
  }
];

const forwardPaths = [
  {
    id: 'ex-mem-to-ex',
    from: 'EX/MEM',
    to: 'EX',
    description: '将上一条指令的ALU结果前推到当前指令的ALU输入',
    signal: 'ForwardA=10 或 ForwardB=10'
  },
  {
    id: 'mem-wb-to-ex',
    from: 'MEM/WB',
    to: 'EX',
    description: '将两条前指令的结果(ALU或内存)前推到当前指令',
    signal: 'ForwardA=01 或 ForwardB=01'
  }
];

const predictorStates = [
  { id: 'SNT', name: 'SNT', bits: '00', fullName: 'Strongly Not Taken', predict: '预测不跳转', x: 50, y: 75 },
  { id: 'WNT', name: 'WNT', bits: '01', fullName: 'Weakly Not Taken', predict: '预测不跳转', x: 125, y: 75 },
  { id: 'WT', name: 'WT', bits: '10', fullName: 'Weakly Taken', predict: '预测跳转', x: 200, y: 75 },
  { id: 'ST', name: 'ST', bits: '11', fullName: 'Strongly Taken', predict: '预测跳转', x: 275, y: 75 }
];

function toggleHazard(id: string) {
  expandedHazard.value = expandedHazard.value === id ? null : id;
}
</script>

<style scoped>
.hazard-panel {
  background: rgba(0, 20, 40, 0.9);
  border: 1px solid rgba(255, 200, 0, 0.3);
  border-radius: 8px;
  padding: 12px;
  font-size: 12px;
  max-height: 500px;
  overflow-y: auto;
}

.panel-title {
  color: #ffc800;
  margin: 0 0 12px 0;
  font-size: 14px;
  text-shadow: 0 0 10px rgba(255, 200, 0, 0.5);
}

h4 {
  color: #4ecdc4;
  margin: 12px 0 8px 0;
  font-size: 12px;
}

.hazard-types {
  display: flex;
  flex-direction: column;
  gap: 8px;
}

.hazard-card {
  background: rgba(50, 30, 0, 0.3);
  border: 1px solid rgba(255, 200, 0, 0.2);
  border-radius: 6px;
  overflow: hidden;
  cursor: pointer;
  transition: all 0.2s;
}

.hazard-card:hover {
  border-color: rgba(255, 200, 0, 0.4);
}

.hazard-card.expanded {
  border-color: #ffc800;
}

.hazard-header {
  display: flex;
  align-items: center;
  gap: 8px;
  padding: 8px;
}

.hazard-icon {
  font-size: 16px;
}

.hazard-name {
  color: #ffc800;
  flex: 1;
  font-weight: bold;
}

.expand-icon {
  color: #666;
  font-size: 10px;
}

.hazard-content {
  padding: 0 8px 8px;
  background: rgba(0, 20, 40, 0.5);
}

.hazard-desc {
  color: #ccc;
  margin: 8px 0;
  line-height: 1.4;
}

.hazard-example {
  margin: 8px 0;
}

.example-label, .solution-label {
  color: #888;
  font-size: 10px;
  margin-bottom: 4px;
}

.example-code {
  background: rgba(0, 30, 50, 0.8);
  padding: 6px 8px;
  border-radius: 4px;
  color: #88ccff;
  font-family: monospace;
  font-size: 10px;
  margin: 0;
  white-space: pre;
}

.hazard-solution {
  margin-top: 8px;
}

.solution-text {
  color: #4ecdc4;
  font-size: 11px;
}

.forward-section {
  margin-top: 16px;
}

.forward-paths {
  display: flex;
  flex-direction: column;
  gap: 8px;
}

.forward-path {
  background: rgba(0, 50, 80, 0.3);
  border: 1px solid rgba(0, 255, 200, 0.2);
  border-radius: 6px;
  padding: 8px;
}

.path-header {
  display: flex;
  align-items: center;
  gap: 8px;
  margin-bottom: 4px;
}

.path-from, .path-to {
  background: rgba(0, 255, 200, 0.2);
  padding: 2px 8px;
  border-radius: 4px;
  color: #00ffc8;
  font-weight: bold;
  font-size: 11px;
}

.path-arrow {
  color: #4ecdc4;
  font-size: 16px;
}

.path-desc {
  color: #aaa;
  font-size: 11px;
  margin-bottom: 4px;
}

.path-signal {
  display: flex;
  gap: 8px;
}

.signal-label {
  color: #666;
  font-size: 10px;
}

.signal-value {
  color: #88ccff;
  font-family: monospace;
  font-size: 10px;
}

.predictor-section {
  margin-top: 16px;
}

.state-machine {
  background: rgba(0, 30, 50, 0.5);
  border-radius: 6px;
  padding: 8px;
}

.state-diagram {
  width: 100%;
  height: 100px;
}

.state-circle {
  fill: rgba(0, 100, 150, 0.5);
  stroke: rgba(0, 255, 200, 0.5);
  stroke-width: 2;
  cursor: pointer;
  transition: all 0.2s;
}

.state-circle:hover, .state-circle.active {
  fill: rgba(0, 255, 200, 0.3);
  stroke: #00ffc8;
}

.state-name {
  fill: #00ffc8;
  font-size: 10px;
  text-anchor: middle;
  font-weight: bold;
}

.state-bits {
  fill: #88ccff;
  font-size: 8px;
  text-anchor: middle;
  font-family: monospace;
}

.transition-path {
  fill: none;
  stroke: rgba(0, 255, 200, 0.4);
  stroke-width: 1.5;
}

.transition-label {
  fill: #888;
  font-size: 8px;
  text-anchor: middle;
}

.state-legend {
  display: grid;
  grid-template-columns: repeat(2, 1fr);
  gap: 4px;
  margin-top: 8px;
}

.legend-item {
  display: flex;
  align-items: center;
  gap: 6px;
  padding: 4px;
  background: rgba(0, 50, 80, 0.3);
  border-radius: 4px;
}

.legend-bits {
  background: rgba(0, 255, 200, 0.2);
  padding: 1px 4px;
  border-radius: 2px;
  color: #00ffc8;
  font-family: monospace;
  font-size: 10px;
}

.legend-name {
  color: #888;
  font-size: 9px;
  flex: 1;
}

.legend-predict {
  color: #4ecdc4;
  font-size: 9px;
}

.hazard-panel::-webkit-scrollbar {
  width: 6px;
}

.hazard-panel::-webkit-scrollbar-track {
  background: rgba(0, 20, 40, 0.5);
}

.hazard-panel::-webkit-scrollbar-thumb {
  background: rgba(255, 200, 0, 0.3);
  border-radius: 3px;
}
</style>
