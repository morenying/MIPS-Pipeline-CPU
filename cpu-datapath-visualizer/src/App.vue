<script setup lang="ts">
// 主应用组件 - MIPS 5级流水线CPU数据通路可视化
// 学号: 2023212167 | 姓名: 莫仁鹰

import { ref } from 'vue';
import StarfieldBackground from './components/StarfieldBackground.vue';
import Header from './components/Header.vue';
import Toolbar from './components/Toolbar.vue';
import DatapathViewer from './components/DatapathViewer.vue';
import InfoPanel from './components/InfoPanel.vue';
import InstructionPanel from './components/InstructionPanel.vue';
import HazardPanel from './components/HazardPanel.vue';
import ZoomControls from './components/ZoomControls.vue';
import Minimap from './components/Minimap.vue';

// 侧边面板切换
const activePanel = ref<'info' | 'instruction' | 'hazard'>('info');
</script>

<template>
  <div class="app-container">
    <StarfieldBackground />
    
    <div class="app-content">
      <Header />
      <Toolbar />
      
      <div class="main-area">
        <DatapathViewer />
        
        <!-- 右侧面板 -->
        <div class="side-panel">
          <div class="panel-tabs">
            <button 
              :class="['tab-btn', { active: activePanel === 'info' }]"
              @click="activePanel = 'info'"
            >
              📊 信息
            </button>
            <button 
              :class="['tab-btn', { active: activePanel === 'instruction' }]"
              @click="activePanel = 'instruction'"
            >
              📋 指令
            </button>
            <button 
              :class="['tab-btn', { active: activePanel === 'hazard' }]"
              @click="activePanel = 'hazard'"
            >
              ⚠️ 冒险
            </button>
          </div>
          
          <div class="panel-content">
            <InfoPanel v-show="activePanel === 'info'" />
            <InstructionPanel v-show="activePanel === 'instruction'" />
            <HazardPanel v-show="activePanel === 'hazard'" />
          </div>
        </div>
        
        <!-- 小地图 -->
        <Minimap />
        
        <!-- 缩放控制 -->
        <ZoomControls />
      </div>
    </div>
  </div>
</template>

<style scoped>
.app-container {
  width: 100vw;
  height: 100vh;
  overflow: hidden;
  position: relative;
}

.app-content {
  position: relative;
  z-index: 1;
  display: flex;
  flex-direction: column;
  height: 100%;
}

.main-area {
  flex: 1;
  display: flex;
  position: relative;
  overflow: hidden;
}

.side-panel {
  width: 340px;
  display: flex;
  flex-direction: column;
  background: linear-gradient(180deg, rgba(13, 21, 37, 0.95) 0%, rgba(10, 14, 26, 0.98) 100%);
  border-left: 1px solid rgba(0, 229, 255, 0.15);
}

.panel-tabs {
  display: flex;
  border-bottom: 1px solid rgba(0, 229, 255, 0.1);
}

.tab-btn {
  flex: 1;
  padding: 10px 8px;
  background: transparent;
  border: none;
  color: #64748b;
  font-size: 0.8rem;
  cursor: pointer;
  transition: all 0.2s;
  border-bottom: 2px solid transparent;
}

.tab-btn:hover {
  color: #80deea;
  background: rgba(0, 229, 255, 0.05);
}

.tab-btn.active {
  color: #00ffc8;
  border-bottom-color: #00ffc8;
  background: rgba(0, 255, 200, 0.05);
}

.panel-content {
  flex: 1;
  overflow: hidden;
}

.panel-content > * {
  height: 100%;
  overflow-y: auto;
}
</style>
