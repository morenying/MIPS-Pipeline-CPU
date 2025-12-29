// 布局相关类型定义
// 学号: 2023212167 | 姓名: 莫仁鹰

import type { BoundingBox, CPUComponent, PipelineStage, Point } from './cpu';

export type { Point };

export type Direction = 'up' | 'down' | 'left' | 'right';

export interface RouterConfig {
  gridSize: number;
  minSpacing: number;
  turnPenalty: number;
  obstaclePadding: number;
}

export interface RouteRequest {
  id: string;
  start: Point;
  end: Point;
  startDirection?: Direction;
  endDirection?: Direction;
  obstacles: BoundingBox[];
}

export interface LayoutConfig {
  canvasWidth: number;
  canvasHeight: number;
  stageWidths: Record<PipelineStage, number>;
  componentMargin: number;
  pipelineRegWidth: number;
  stagePadding: number;
}

export interface StageLayout {
  stage: PipelineStage;
  x: number;
  width: number;
  label: string;
  labelCN: string;
}

export interface ComponentLayout {
  component: CPUComponent;
  position: Point;
  boundingBox: BoundingBox;
  stage: PipelineStage;
}

export interface ViewportState {
  zoom: number;
  pan: Point;
}

export type AnimationSpeed = 'slow' | 'normal' | 'fast';

export interface InteractionState {
  hoveredComponent: string | null;
  hoveredConnection: string | null;
  selectedComponent: string | null;
  highlightedStage: PipelineStage | null;
  zoom: number;
  pan: Point;
  animationEnabled: boolean;
  animationSpeed: AnimationSpeed;
}

export interface TooltipData {
  visible: boolean;
  position: Point;
  content: {
    title: string;
    titleCN?: string;
    description: string;
    signals?: Array<{ name: string; width: number; direction: string; description: string }>;
    bitWidth?: number;
  };
}

export interface GridCell {
  x: number;
  y: number;
  blocked: boolean;
  cost: number;
}
