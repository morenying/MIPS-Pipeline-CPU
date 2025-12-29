// 动画控制器 - 数据流动画管理
// 学号: 2023212167 | 姓名: 莫仁鹰

import type { AnimationSpeed } from '../types/layout';

export interface AnimationConfig {
  speed: AnimationSpeed;
  enabled: boolean;
  dashArray: string;
  dashOffset: number;
}

export class AnimationController {
  private animationFrame: number | null = null;
  private dashOffset = 0;
  private config: AnimationConfig = {
    speed: 'normal',
    enabled: false,
    dashArray: '10,5',
    dashOffset: 0
  };

  private speedMap: Record<AnimationSpeed, number> = {
    slow: 2000,
    normal: 1000,
    fast: 500
  };

  private callbacks: Set<(offset: number) => void> = new Set();

  start(): void {
    if (this.animationFrame) return;
    this.config.enabled = true;
    this.animate();
  }

  stop(): void {
    if (this.animationFrame) {
      cancelAnimationFrame(this.animationFrame);
      this.animationFrame = null;
    }
    this.config.enabled = false;
    this.dashOffset = 0;
    this.notifyCallbacks();
  }

  toggle(): void {
    if (this.config.enabled) {
      this.stop();
    } else {
      this.start();
    }
  }

  setSpeed(speed: AnimationSpeed): void {
    this.config.speed = speed;
  }

  getSpeed(): AnimationSpeed {
    return this.config.speed;
  }

  isEnabled(): boolean {
    return this.config.enabled;
  }

  getDashOffset(): number {
    return this.dashOffset;
  }

  getDashArray(): string {
    return this.config.dashArray;
  }

  getAnimationDuration(): string {
    return `${this.speedMap[this.config.speed]}ms`;
  }

  onUpdate(callback: (offset: number) => void): () => void {
    this.callbacks.add(callback);
    return () => this.callbacks.delete(callback);
  }

  private animate(): void {
    const duration = this.speedMap[this.config.speed];
    const step = 15 / (duration / 16.67); // 60fps

    const tick = () => {
      if (!this.config.enabled) return;

      this.dashOffset = (this.dashOffset + step) % 15;
      this.notifyCallbacks();

      this.animationFrame = requestAnimationFrame(tick);
    };

    this.animationFrame = requestAnimationFrame(tick);
  }

  private notifyCallbacks(): void {
    for (const callback of this.callbacks) {
      callback(this.dashOffset);
    }
  }

  // 获取CSS动画样式
  getAnimationStyle(): Record<string, string> {
    if (!this.config.enabled) {
      return {};
    }

    return {
      strokeDasharray: this.config.dashArray,
      strokeDashoffset: String(this.dashOffset),
      animation: `data-flow ${this.getAnimationDuration()} linear infinite`
    };
  }

  // 生成CSS关键帧
  static generateKeyframes(): string {
    return `
      @keyframes data-flow {
        from { stroke-dashoffset: 15; }
        to { stroke-dashoffset: 0; }
      }
      
      @keyframes aurora-pulse {
        0%, 100% { opacity: 0.6; filter: brightness(1); }
        50% { opacity: 1; filter: brightness(1.3); }
      }
      
      @keyframes signal-flow {
        0% { stroke-dashoffset: 20; opacity: 0.5; }
        50% { opacity: 1; }
        100% { stroke-dashoffset: 0; opacity: 0.5; }
      }
    `;
  }
}

export const animationController = new AnimationController();
