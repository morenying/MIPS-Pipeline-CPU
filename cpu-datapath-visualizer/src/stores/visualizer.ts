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

  // 计算连线路径 - 避免穿过器件和线交叉
  const connectionPaths = computed(() => {
    const layouts = componentLayouts.value;
    const allObstacles = layoutEngine.getObstacles(layouts);
    const paths = new Map<string, Point[]>();

    // 重置路由器的已有路径记录
    router.resetExistingPaths();

    // 按优先级排序连接（数据线优先，然后是控制线）
    const sortedConnections = [...CONNECTIONS].sort((a, b) => {
      const priority: Record<string, number> = { data: 0, writeback: 1, forward: 2, control: 3 };
      return (priority[a.type] || 4) - (priority[b.type] || 4);
    });

    for (const conn of sortedConnections) {
      const fromLayout = layouts.get(conn.from.componentId);
      const toLayout = layouts.get(conn.to.componentId);

      if (fromLayout && toLayout) {
        // 智能计算最佳端口位置
        const { start, end } = getSmartPortPositions(fromLayout, toLayout, conn.type);

        // 过滤掉源和目标组件，保留其他所有组件作为障碍物
        const obstacles = allObstacles.filter(o => {
          const isSource = Math.abs(o.x - fromLayout.boundingBox.x + 4) < 1 && 
                          Math.abs(o.y - fromLayout.boundingBox.y + 4) < 1;
          const isTarget = Math.abs(o.x - toLayout.boundingBox.x + 4) < 1 && 
                          Math.abs(o.y - toLayout.boundingBox.y + 4) < 1;
          return !isSource && !isTarget;
        });

        const path = router.calculatePath({
          id: conn.id,
          start,
          end,
          obstacles
        });

        paths.set(conn.id, path);
        
        // 将这条路径添加到已有路径中，供后续路由避让
        router.addExistingPath(path);
      }
    }

    return paths;
  });

  // 智能计算端口位置 - 根据组件相对位置和连接类型选择最佳连接点
  function getSmartPortPositions(
    fromLayout: ComponentLayout, 
    toLayout: ComponentLayout,
    connectionType: string
  ): { start: Point; end: Point } {
    const from = fromLayout.boundingBox;
    const to = toLayout.boundingBox;
    
    // 计算组件中心
    const fromCenterX = from.x + from.width / 2;
    const fromCenterY = from.y + from.height / 2;
    const toCenterX = to.x + to.width / 2;
    const toCenterY = to.y + to.height / 2;
    
    // 计算相对位置
    const dx = toCenterX - fromCenterX;
    const dy = toCenterY - fromCenterY;
    
    let start: Point;
    let end: Point;
    
    // 对于写回和前推路径，使用特殊的端口选择
    if (connectionType === 'writeback' || connectionType === 'forward') {
      // 写回路径通常是从右向左，使用上下边缘避免与主数据流冲突
      if (dx < 0) {
        // 目标在左边（写回方向）
        const yOffset = connectionType === 'writeback' ? from.height * 0.3 : from.height * 0.7;
        start = { x: from.x, y: from.y + yOffset };
        end = { x: to.x + to.width, y: to.y + to.height * 0.7 };
      } else {
        start = { x: from.x + from.width, y: from.y + from.height * 0.3 };
        end = { x: to.x, y: to.y + to.height * 0.3 };
      }
      return { start, end };
    }
    
    // 根据主要方向选择端口
    if (Math.abs(dx) > Math.abs(dy) * 0.5) {
      // 主要是水平方向
      if (dx > 0) {
        // 目标在右边：从右边出，从左边进
        start = { x: from.x + from.width, y: from.y + from.height / 2 };
        end = { x: to.x, y: to.y + to.height / 2 };
      } else {
        // 目标在左边：从左边出，从右边进
        start = { x: from.x, y: from.y + from.height / 2 };
        end = { x: to.x + to.width, y: to.y + to.height / 2 };
      }
    } else {
      // 主要是垂直方向
      if (dy > 0) {
        // 目标在下方：从下边出，从上边进
        start = { x: from.x + from.width / 2, y: from.y + from.height };
        end = { x: to.x + to.width / 2, y: to.y };
      } else {
        // 目标在上方：从上边出，从下边进
        start = { x: from.x + from.width / 2, y: from.y };
        end = { x: to.x + to.width / 2, y: to.y + to.height };
      }
    }
    
    return { start, end };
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

  // 获取与悬停组件相关的连线（输入和输出）
  const hoveredComponentConnections = computed(() => {
    if (!hoveredComponent.value) return { inputs: [], outputs: [] };
    
    const componentId = hoveredComponent.value;
    const inputs = CONNECTIONS.filter(c => c.to.componentId === componentId);
    const outputs = CONNECTIONS.filter(c => c.from.componentId === componentId);
    
    return { inputs, outputs };
  });

  // 获取与悬停组件相关的所有连线ID
  const relatedConnectionIds = computed(() => {
    const { inputs, outputs } = hoveredComponentConnections.value;
    return new Set([...inputs.map(c => c.id), ...outputs.map(c => c.id)]);
  });

  // 是否有任何交互（用于让其他元素变淡）
  const hasInteraction = computed(() => {
    return hoveredComponent.value !== null || hoveredConnection.value !== null;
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
    hoveredComponentConnections,
    relatedConnectionIds,
    hasInteraction,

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
