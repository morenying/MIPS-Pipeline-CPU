<template>
  <div class="instruction-panel">
    <h3 class="panel-title">📋 指令集 (37条)</h3>
    
    <!-- 指令格式图解 -->
    <div class="format-section">
      <h4>指令格式</h4>
      <div class="format-tabs">
        <button 
          v-for="fmt in (['R', 'I', 'J'] as const)" 
          :key="fmt"
          :class="['format-tab', { active: selectedFormat === fmt }]"
          @click="selectedFormat = fmt"
        >
          {{ fmt }}型
        </button>
      </div>
      
      <div class="format-diagram">
        <div class="format-name">{{ currentFormat.nameCN }}</div>
        <div class="format-fields">
          <div 
            v-for="field in currentFormat.fields" 
            :key="field.name"
            class="field"
            :style="{ flex: field.width }"
            :class="{ highlighted: highlightedField === field.name }"
            @mouseenter="highlightedField = field.name"
            @mouseleave="highlightedField = null"
          >
            <div class="field-name">{{ field.name }}</div>
            <div class="field-bits">{{ field.bits }}</div>
            <div class="field-width">{{ field.width }}位</div>
          </div>
        </div>
        <div v-if="highlightedField" class="field-desc">
          {{ getFieldDescription(highlightedField) }}
        </div>
      </div>
    </div>

    <!-- 指令分类 -->
    <div class="category-section">
      <h4>指令分类</h4>
      <div class="categories">
        <div 
          v-for="(cat, key) in categories" 
          :key="key"
          :class="['category', { expanded: expandedCategory === key }]"
        >
          <div class="category-header" @click="toggleCategory(key)">
            <span class="category-icon">{{ getCategoryIcon(key) }}</span>
            <span class="category-name">{{ cat.name }}</span>
            <span class="category-count">({{ cat.instructions.length }})</span>
            <span class="expand-icon">{{ expandedCategory === key ? '▼' : '▶' }}</span>
          </div>
          <div v-if="expandedCategory === key" class="category-instructions">
            <div 
              v-for="instName in cat.instructions" 
              :key="instName"
              :class="['instruction-item', { selected: selectedInstruction?.name === instName }]"
              @click="selectInstruction(instName)"
            >
              {{ instName }}
            </div>
          </div>
        </div>
      </div>
    </div>

    <!-- 选中指令详情 -->
    <div v-if="selectedInstruction" class="instruction-detail">
      <h4>{{ selectedInstruction.name }}</h4>
      <div class="detail-row">
        <span class="label">格式:</span>
        <span class="value format-badge">{{ selectedInstruction.format }}型</span>
      </div>
      <div class="detail-row">
        <span class="label">操作码:</span>
        <span class="value mono">{{ selectedInstruction.opcode }}</span>
      </div>
      <div v-if="selectedInstruction.funct" class="detail-row">
        <span class="label">功能码:</span>
        <span class="value mono">{{ selectedInstruction.funct }}</span>
      </div>
      <div class="detail-row">
        <span class="label">描述:</span>
        <span class="value">{{ selectedInstruction.description }}</span>
      </div>
      <div class="detail-row">
        <span class="label">示例:</span>
        <span class="value mono example">{{ selectedInstruction.example }}</span>
      </div>
      <div class="encoding-section">
        <span class="label">编码:</span>
        <div class="encoding">{{ formatEncoding(selectedInstruction.encoding) }}</div>
      </div>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref, computed } from 'vue';
import { INSTRUCTIONS, INSTRUCTION_FORMATS, INSTRUCTION_CATEGORIES } from '../data/instructionSet';
import type { Instruction } from '../types/cpu';

const selectedFormat = ref<'R' | 'I' | 'J'>('R');
const highlightedField = ref<string | null>(null);
const expandedCategory = ref<string | null>('arithmetic');
const selectedInstruction = ref<Instruction | null>(null);

const categories = INSTRUCTION_CATEGORIES;

const currentFormat = computed(() => INSTRUCTION_FORMATS[selectedFormat.value]);

function getFieldDescription(fieldName: string): string {
  const field = currentFormat.value.fields.find(f => f.name === fieldName);
  return field?.description || '';
}

function getCategoryIcon(key: string): string {
  const icons: Record<string, string> = {
    arithmetic: '➕',
    logical: '🔣',
    shift: '↔️',
    compare: '⚖️',
    memory: '💾',
    branch: '🔀',
    special: '⭐'
  };
  return icons[key] || '📌';
}

function toggleCategory(key: string) {
  expandedCategory.value = expandedCategory.value === key ? null : key;
}

function selectInstruction(name: string) {
  const inst = INSTRUCTIONS.find(i => i.name === name);
  if (inst) {
    selectedInstruction.value = inst;
    selectedFormat.value = inst.format;
  }
}

function formatEncoding(encoding: string): string {
  return encoding.replace(/_/g, ' ');
}
</script>

<style scoped>
.instruction-panel {
  background: rgba(0, 20, 40, 0.9);
  border: 1px solid rgba(0, 255, 200, 0.3);
  border-radius: 8px;
  padding: 12px;
  font-size: 12px;
  max-height: 500px;
  overflow-y: auto;
}

.panel-title {
  color: #00ffc8;
  margin: 0 0 12px 0;
  font-size: 14px;
  text-shadow: 0 0 10px rgba(0, 255, 200, 0.5);
}

h4 {
  color: #4ecdc4;
  margin: 8px 0;
  font-size: 12px;
}

.format-section {
  margin-bottom: 16px;
}

.format-tabs {
  display: flex;
  gap: 4px;
  margin-bottom: 8px;
}

.format-tab {
  flex: 1;
  padding: 4px 8px;
  background: rgba(0, 100, 150, 0.3);
  border: 1px solid rgba(0, 255, 200, 0.2);
  border-radius: 4px;
  color: #88ccff;
  cursor: pointer;
  transition: all 0.2s;
}

.format-tab:hover {
  background: rgba(0, 150, 200, 0.4);
}

.format-tab.active {
  background: rgba(0, 255, 200, 0.2);
  border-color: #00ffc8;
  color: #00ffc8;
}

.format-diagram {
  background: rgba(0, 50, 80, 0.5);
  border-radius: 4px;
  padding: 8px;
}

.format-name {
  color: #fff;
  text-align: center;
  margin-bottom: 8px;
}

.format-fields {
  display: flex;
  gap: 2px;
}

.field {
  background: linear-gradient(180deg, rgba(0, 150, 200, 0.4), rgba(0, 100, 150, 0.4));
  border: 1px solid rgba(0, 255, 200, 0.3);
  border-radius: 3px;
  padding: 4px;
  text-align: center;
  cursor: pointer;
  transition: all 0.2s;
}

.field:hover, .field.highlighted {
  background: linear-gradient(180deg, rgba(0, 255, 200, 0.3), rgba(0, 200, 150, 0.3));
  border-color: #00ffc8;
}

.field-name {
  color: #00ffc8;
  font-weight: bold;
  font-size: 10px;
}

.field-bits {
  color: #88ccff;
  font-size: 9px;
}

.field-width {
  color: #666;
  font-size: 9px;
}

.field-desc {
  color: #aaa;
  font-size: 10px;
  margin-top: 8px;
  text-align: center;
  font-style: italic;
}

.category-section {
  margin-bottom: 16px;
}

.categories {
  display: flex;
  flex-direction: column;
  gap: 4px;
}

.category {
  background: rgba(0, 50, 80, 0.3);
  border-radius: 4px;
  overflow: hidden;
}

.category-header {
  display: flex;
  align-items: center;
  gap: 6px;
  padding: 6px 8px;
  cursor: pointer;
  transition: background 0.2s;
}

.category-header:hover {
  background: rgba(0, 100, 150, 0.3);
}

.category-icon {
  font-size: 12px;
}

.category-name {
  color: #4ecdc4;
  flex: 1;
}

.category-count {
  color: #666;
  font-size: 10px;
}

.expand-icon {
  color: #666;
  font-size: 10px;
}

.category-instructions {
  display: flex;
  flex-wrap: wrap;
  gap: 4px;
  padding: 4px 8px 8px;
  background: rgba(0, 30, 50, 0.5);
}

.instruction-item {
  padding: 2px 6px;
  background: rgba(0, 100, 150, 0.3);
  border: 1px solid rgba(0, 255, 200, 0.2);
  border-radius: 3px;
  color: #88ccff;
  cursor: pointer;
  font-size: 10px;
  font-family: monospace;
  transition: all 0.2s;
}

.instruction-item:hover {
  background: rgba(0, 150, 200, 0.4);
  border-color: rgba(0, 255, 200, 0.4);
}

.instruction-item.selected {
  background: rgba(0, 255, 200, 0.2);
  border-color: #00ffc8;
  color: #00ffc8;
}

.instruction-detail {
  background: rgba(0, 50, 80, 0.5);
  border: 1px solid rgba(0, 255, 200, 0.3);
  border-radius: 4px;
  padding: 8px;
}

.instruction-detail h4 {
  color: #00ffc8;
  margin: 0 0 8px 0;
  font-size: 14px;
}

.detail-row {
  display: flex;
  gap: 8px;
  margin-bottom: 4px;
}

.label {
  color: #666;
  min-width: 50px;
}

.value {
  color: #ddd;
  flex: 1;
}

.value.mono {
  font-family: monospace;
  color: #88ccff;
}

.value.example {
  color: #4ecdc4;
}

.format-badge {
  background: rgba(0, 255, 200, 0.2);
  padding: 1px 6px;
  border-radius: 3px;
  color: #00ffc8;
}

.encoding-section {
  margin-top: 8px;
}

.encoding {
  font-family: monospace;
  font-size: 10px;
  color: #88ccff;
  background: rgba(0, 30, 50, 0.8);
  padding: 4px 8px;
  border-radius: 3px;
  margin-top: 4px;
  word-break: break-all;
}

.instruction-panel::-webkit-scrollbar {
  width: 6px;
}

.instruction-panel::-webkit-scrollbar-track {
  background: rgba(0, 20, 40, 0.5);
}

.instruction-panel::-webkit-scrollbar-thumb {
  background: rgba(0, 255, 200, 0.3);
  border-radius: 3px;
}
</style>
