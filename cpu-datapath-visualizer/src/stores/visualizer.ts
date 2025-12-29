// Pinia状态管理
// 学号: 2023212167 | 姓名: 莫仁鹰

import { defineStore } from 'pinia';
import { ref, computed } from 'vue';
import type { PipelineStage, CPUComponent } from '../types/cpu';
import type { AnimationSpeed, ComponentLayout } from '../types/layout';
import type { Point } from '../types/cpu';
import { COMPONENTS, STAGE_INFO } from '../data/cpuData';
import { CONNECTIONS } from '../data/connections';
import { LayoutEngine } from '../core/LayoutEngine';
import { OrthogonalRouter } from '../core/OrthogonalRouter';

export const useVisualizerStore = defineStore('visualizer', () => {
  // 交互状态
  const hoveredComponent = ref<string | null>(null);
  const hoveredConnection = ref<string | null>(null);
  const selectedComponent = ref<string | null>(null);
  const highlightedStage = ref<PipelineStage | null>(null);

  // 视图状态
  const zoom = ref(1);
  const pan = ref<Point>({ x: 0, y: 0 });

  // 动画状态
  const animationEnabled = ref(false);
  const animationSpeed = ref<AnimationSpeed>('normal');

  // 布局引擎
  const layoutEngine = new LayoutEngine();
  const router = new OrthogonalRouter();

  // 计算布局
  const componentLayouts = computed(() => {
    return layoutEngine.calculateLayout(COMPONENTS);
  });

  const stageLayouts = computed(() => {
    return layoutEngine.calculateStagePositions();
  });

  // 计算连线路径
  const connectionPaths = computed(() => {
    const layouts = componentLayouts.value;
    const obstacles = layoutEngine.getObstacles(layouts);
    const paths = new Map<string, Point[]>();

    for (const conn of CONNECTIONS) {
      const fromLayout = layouts.get(conn.from.componentId);
      const toLayout = layouts.get(conn.to.componentId);

      if (fromLayout && toLayout) {
        const start = getPortPosition(fromLayout, 'output');
        const end = getPortPosition(toLayout, 'input');

        const path = router.calculatePath({
          id: conn.id,
          start,
          end,
          obstacles: obstacles.filter(o => 
            o.x !== fromLayout.boundingBox.x && o.x !== toLayout.boundingBox.x
          )
        });

        paths.set(conn.id, path);
      }
    }

    return paths;
  });

  // 获取端口位置
  function getPortPosition(layout: ComponentLayout, type: 'input' | 'output'): Point {
    const { boundingBox } = layout;
    if (type === 'output') {
      return {
        x: boundingBox.x + boundingBox.width,
        y: boundingBox.y + boundingBox.height / 2
      };
    } else {
      return {
        x: boundingBox.x,
        y: boundingBox.y + boundingBox.height / 2
      };
    }
  }

  // 获取组件信息
  function getComponent(id: string): CPUComponent | undefined {
    return COMPONENTS.find(c => c.id === id);
  }

  function getConnection(id: string) {
    return CONNECTIONS.find(c => c.id === id);
  }

  // 交互方法
  function setHoveredComponent(id: string | null) {
    hoveredComponent.value = id;
  }

  function setHoveredConnection(id: string | null) {
    hoveredConnection.value = id;
  }

  function setSelectedComponent(id: string | null) {
    selectedComponent.value = id;
  }

  function setHighlightedStage(stage: PipelineStage | null) {
    highlightedStage.value = stage;
  }

  function toggleAnimation() {
    animationEnabled.value = !animationEnabled.value;
  }

  function setAnimationSpeed(speed: AnimationSpeed) {
    animationSpeed.value = speed;
  }

  function setZoom(newZoom: number) {
    zoom.value = Math.max(0.25, Math.min(4, newZoom));
  }

  function setPan(newPan: Point) {
    pan.value = newPan;
  }

  function resetView() {
    zoom.value = 1;
    pan.value = { x: 0, y: 0 };
  }

  // 获取选中组件的详细信息
  const selectedComponentInfo = computed(() => {
    if (!selectedComponent.value) return null;
    return getComponent(selectedComponent.value);
  });

  // 获取阶段信息
  function getStageInfo(stage: PipelineStage) {
    return STAGE_INFO[stage];
  }

  return {
    // 状态
    hoveredComponent,
    hoveredConnection,
    selectedComponent,
    highlightedStage,
    zoom,
    pan,
    animationEnabled,
    animationSpeed,

    // 计算属性
    componentLayouts,
    stageLayouts,
    connectionPaths,
    selectedComponentInfo,

    // 方法
    getComponent,
    getConnection,
    getStageInfo,
    setHoveredComponent,
    setHoveredConnection,
    setSelectedComponent,
    setHighlightedStage,
    toggleAnimation,
    setAnimationSpeed,
    setZoom,
    setPan,
    resetView
  };
});
