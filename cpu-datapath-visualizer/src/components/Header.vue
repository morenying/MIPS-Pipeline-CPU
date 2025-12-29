<script setup lang="ts">
// 头部组件 - 显示标题和学生信息
// 学号: 2023212167 | 姓名: 莫仁鹰
</script>

<template>
  <header class="header">
    <div class="header-left">
      <h1 class="header-title">
        <span class="title-icon">🌌</span>
        MIPS 5级流水线CPU数据通路
      </h1>
      <span class="header-subtitle">Pipeline Datapath Visualizer</span>
    </div>
    
    <div class="header-right">
      <div class="student-info">
        <div class="info-item">
          <span class="label">学号</span>
          <span class="value">2023212167</span>
        </div>
        <div class="info-item">
          <span class="label">姓名</span>
          <span class="value">莫仁鹰</span>
        </div>
      </div>
    </div>
  </header>
</template>

<style scoped>
.header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 12px 24px;
  background: linear-gradient(180deg, rgba(13, 26, 45, 0.98) 0%, rgba(10, 14, 26, 0.95) 100%);
  border-bottom: 1px solid rgba(0, 229, 255, 0.15);
  backdrop-filter: blur(10px);
}

.header-left {
  display: flex;
  flex-direction: column;
}

.header-title {
  display: flex;
  align-items: center;
  gap: 10px;
  font-size: 1.4rem;
  font-weight: 700;
  background: linear-gradient(135deg, #00e5ff 0%, #00ffc8 50%, #00e5ff 100%);
  background-size: 200% auto;
  -webkit-background-clip: text;
  -webkit-text-fill-color: transparent;
  background-clip: text;
  animation: aurora-text 4s linear infinite;
  margin: 0;
}

.title-icon {
  font-size: 1.5rem;
  -webkit-text-fill-color: initial;
}

@keyframes aurora-text {
  0% { background-position: 0% center; }
  100% { background-position: 200% center; }
}

.header-subtitle {
  font-size: 0.8rem;
  color: #64748b;
  margin-top: 2px;
  margin-left: 32px;
}

.header-right {
  display: flex;
  align-items: center;
}

.student-info {
  display: flex;
  gap: 24px;
}

.info-item {
  display: flex;
  flex-direction: column;
  align-items: flex-end;
}

.info-item .label {
  font-size: 0.7rem;
  color: #64748b;
  text-transform: uppercase;
  letter-spacing: 0.5px;
}

.info-item .value {
  font-size: 1rem;
  color: #00ffc8;
  font-weight: 600;
}
</style>
