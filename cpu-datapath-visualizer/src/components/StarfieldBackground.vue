<script setup lang="ts">
// 🌌 星空背景组件
// 学号: 2023212167 | 姓名: 莫仁鹰

import { ref, onMounted } from 'vue';

interface Star {
  id: number;
  x: number;
  y: number;
  size: 'small' | 'medium' | 'bright';
  duration: number;
  delay: number;
}

const stars = ref<Star[]>([]);

onMounted(() => {
  generateStars();
});

function generateStars() {
  const count = 120;
  const newStars: Star[] = [];

  for (let i = 0; i < count; i++) {
    const rand = Math.random();
    let size: 'small' | 'medium' | 'bright';
    if (rand < 0.6) size = 'small';
    else if (rand < 0.9) size = 'medium';
    else size = 'bright';

    newStars.push({
      id: i,
      x: Math.random() * 100,
      y: Math.random() * 100,
      size,
      duration: 2 + Math.random() * 4,
      delay: Math.random() * 5
    });
  }

  stars.value = newStars;
}
</script>

<template>
  <div class="starfield-container">
    <div
      v-for="star in stars"
      :key="star.id"
      class="star"
      :class="star.size"
      :style="{
        left: `${star.x}%`,
        top: `${star.y}%`,
        '--duration': `${star.duration}s`,
        '--delay': `${star.delay}s`
      }"
    />
    <div class="aurora-layer" />
  </div>
</template>

<style scoped>
.starfield-container {
  position: fixed;
  top: 0;
  left: 0;
  width: 100%;
  height: 100%;
  overflow: hidden;
  background: radial-gradient(ellipse at 30% 20%, #0d1a2d 0%, #0a1628 40%, #0a0e1a 100%);
  z-index: 0;
}

.star {
  position: absolute;
  border-radius: 50%;
  background: #ffffff;
  animation: twinkle var(--duration, 3s) ease-in-out infinite;
  animation-delay: var(--delay, 0s);
}

.star.small {
  width: 1px;
  height: 1px;
  opacity: 0.5;
}

.star.medium {
  width: 2px;
  height: 2px;
  opacity: 0.7;
}

.star.bright {
  width: 3px;
  height: 3px;
  box-shadow: 0 0 6px 2px rgba(0, 229, 255, 0.6);
  opacity: 0.9;
}

@keyframes twinkle {
  0%, 100% { opacity: 0.3; transform: scale(1); }
  50% { opacity: 1; transform: scale(1.3); }
}

.aurora-layer {
  position: absolute;
  top: 0;
  left: -50%;
  width: 200%;
  height: 100%;
  background: linear-gradient(
    180deg,
    transparent 0%,
    rgba(0, 255, 200, 0.02) 15%,
    rgba(0, 229, 255, 0.04) 35%,
    rgba(0, 180, 216, 0.02) 55%,
    transparent 100%
  );
  animation: aurora-wave 12s ease-in-out infinite;
  pointer-events: none;
}

@keyframes aurora-wave {
  0%, 100% { 
    transform: translateX(-10%) skewX(-3deg); 
    opacity: 0.4; 
  }
  50% { 
    transform: translateX(10%) skewX(3deg); 
    opacity: 0.7; 
  }
}
</style>
