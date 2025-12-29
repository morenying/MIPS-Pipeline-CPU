<script setup lang="ts">
// SVG渐变和滤镜定义
// 学号: 2023212167 | 姓名: 莫仁鹰
</script>

<template>
  <defs>
    <!-- 星空背景渐变 -->
    <radialGradient id="starfield-bg" cx="50%" cy="50%" r="70%">
      <stop offset="0%" style="stop-color:#0d1a2d;stop-opacity:1"/>
      <stop offset="50%" style="stop-color:#0a1628;stop-opacity:1"/>
      <stop offset="100%" style="stop-color:#0a0e1a;stop-opacity:1"/>
    </radialGradient>
    
    <!-- PC寄存器渐变 -->
    <linearGradient id="grad-pc" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" style="stop-color:#00b4d8;stop-opacity:0.9"/>
      <stop offset="100%" style="stop-color:#0096c7;stop-opacity:0.95"/>
    </linearGradient>
    
    <!-- 存储器渐变 -->
    <linearGradient id="grad-memory" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" style="stop-color:#0077b6;stop-opacity:0.9"/>
      <stop offset="100%" style="stop-color:#023e8a;stop-opacity:0.95"/>
    </linearGradient>
    
    <!-- 寄存器堆渐变 -->
    <linearGradient id="grad-regfile" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" style="stop-color:#00c896;stop-opacity:0.9"/>
      <stop offset="100%" style="stop-color:#00a878;stop-opacity:0.95"/>
    </linearGradient>
    
    <!-- ALU渐变 -->
    <linearGradient id="grad-alu" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" style="stop-color:#00d9ff;stop-opacity:0.9"/>
      <stop offset="100%" style="stop-color:#00b4d8;stop-opacity:0.95"/>
    </linearGradient>
    
    <!-- 控制单元渐变 -->
    <linearGradient id="grad-control" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" style="stop-color:#00ffc8;stop-opacity:0.9"/>
      <stop offset="100%" style="stop-color:#00d9a0;stop-opacity:0.95"/>
    </linearGradient>
    
    <!-- MUX渐变 -->
    <linearGradient id="grad-mux" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" style="stop-color:#00e5cc;stop-opacity:0.85"/>
      <stop offset="100%" style="stop-color:#00c9b7;stop-opacity:0.9"/>
    </linearGradient>
    
    <!-- 流水线寄存器渐变 -->
    <linearGradient id="grad-pipe" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" style="stop-color:#0891b2;stop-opacity:0.9"/>
      <stop offset="100%" style="stop-color:#0e7490;stop-opacity:0.95"/>
    </linearGradient>
    
    <!-- 加法器渐变 -->
    <linearGradient id="grad-adder" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" style="stop-color:#06b6d4;stop-opacity:0.9"/>
      <stop offset="100%" style="stop-color:#0891b2;stop-opacity:0.95"/>
    </linearGradient>
    
    <!-- 前推单元渐变 -->
    <linearGradient id="grad-forward" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" style="stop-color:#a78bfa;stop-opacity:0.9"/>
      <stop offset="100%" style="stop-color:#8b5cf6;stop-opacity:0.95"/>
    </linearGradient>
    
    <!-- 冒险检测渐变 -->
    <linearGradient id="grad-hazard" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" style="stop-color:#f472b6;stop-opacity:0.9"/>
      <stop offset="100%" style="stop-color:#ec4899;stop-opacity:0.95"/>
    </linearGradient>
    
    <!-- 分支预测器渐变 -->
    <linearGradient id="grad-predictor" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" style="stop-color:#818cf8;stop-opacity:0.9"/>
      <stop offset="100%" style="stop-color:#6366f1;stop-opacity:0.95"/>
    </linearGradient>
    
    <!-- 扩展单元渐变 -->
    <linearGradient id="grad-extend" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" style="stop-color:#34d399;stop-opacity:0.9"/>
      <stop offset="100%" style="stop-color:#10b981;stop-opacity:0.95"/>
    </linearGradient>
    
    <!-- 极光发光滤镜 -->
    <filter id="aurora-glow" x="-50%" y="-50%" width="200%" height="200%">
      <feGaussianBlur stdDeviation="3" result="blur"/>
      <feComposite in="SourceGraphic" in2="blur" operator="over"/>
    </filter>
    
    <filter id="component-glow" x="-30%" y="-30%" width="160%" height="160%">
      <feGaussianBlur stdDeviation="4" result="blur"/>
      <feMerge>
        <feMergeNode in="blur"/>
        <feMergeNode in="SourceGraphic"/>
      </feMerge>
    </filter>
    
    <!-- 箭头标记 - 精细化设计 -->
    <marker id="arrow-data" markerWidth="6" markerHeight="4" refX="5" refY="2" orient="auto">
      <polygon points="0 0, 6 2, 0 4" fill="#00e5ff"/>
    </marker>
    
    <marker id="arrow-control" markerWidth="5" markerHeight="4" refX="4" refY="2" orient="auto">
      <polygon points="0 0, 5 2, 0 4" fill="#00ffc8"/>
    </marker>
    
    <marker id="arrow-forward" markerWidth="5" markerHeight="4" refX="4" refY="2" orient="auto">
      <polygon points="0 0, 5 2, 0 4" fill="#a78bfa"/>
    </marker>
    
    <marker id="arrow-writeback" markerWidth="5" markerHeight="4" refX="4" refY="2" orient="auto">
      <polygon points="0 0, 5 2, 0 4" fill="#00ffaa"/>
    </marker>
    
    <!-- 输入连线箭头（红色） -->
    <marker id="arrow-input" markerWidth="6" markerHeight="4" refX="5" refY="2" orient="auto">
      <polygon points="0 0, 6 2, 0 4" fill="#ff6b6b"/>
    </marker>
    
    <!-- 输出连线箭头（青色） -->
    <marker id="arrow-output" markerWidth="6" markerHeight="4" refX="5" refY="2" orient="auto">
      <polygon points="0 0, 6 2, 0 4" fill="#4ecdc4"/>
    </marker>
  </defs>
</template>
