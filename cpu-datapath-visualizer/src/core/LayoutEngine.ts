// 布局引擎 - 计算器件位置
// 学号: 2023212167 | 姓名: 莫仁鹰

import type { Point, BoundingBox, CPUComponent, PipelineStage } from '../types/cpu';
import type { LayoutConfig, ComponentLayout, StageLayout } from '../types/layout';
import { LAYOUT_CONFIG } from '../styles/theme';

const DEFAULT_CONFIG: LayoutConfig = {
  canvasWidth: LAYOUT_CONFIG.canvas.width,
  canvasHeight: LAYOUT_CONFIG.canvas.height,
  stageWidths: {
    IF: LAYOUT_CONFIG.stages.IF.width,
    ID: LAYOUT_CONFIG.stages.ID.width,
    EX: LAYOUT_CONFIG.stages.EX.width,
    MEM: LAYOUT_CONFIG.stages.MEM.width,
    WB: LAYOUT_CONFIG.stages.WB.width
  },
  componentMargin: LAYOUT_CONFIG.component.minMargin,
  pipelineRegWidth: LAYOUT_CONFIG.pipelineRegister.width,
  stagePadding: 40
};

export class LayoutEngine {
  private config: LayoutConfig;

  constructor(config: Partial<LayoutConfig> = {}) {
    this.config = { ...DEFAULT_CONFIG, ...config };
  }

  calculateStagePositions(): Map<PipelineStage, StageLayout> {
    const stages: PipelineStage[] = ['IF', 'ID', 'EX', 'MEM', 'WB'];
    const stageLabels: Record<PipelineStage, { label: string; labelCN: string }> = {
      IF: { label: 'IF', labelCN: '取指' },
      ID: { label: 'ID', labelCN: '译码' },
      EX: { label: 'EX', labelCN: '执行' },
      MEM: { label: 'MEM', labelCN: '访存' },
      WB: { label: 'WB', labelCN: '写回' }
    };

    const positions = new Map<PipelineStage, StageLayout>();
    let currentX = this.config.stagePadding;

    for (const stage of stages) {
      const width = this.config.stageWidths[stage];
      positions.set(stage, {
        stage,
        x: currentX,
        width,
        ...stageLabels[stage]
      });
      currentX += width + this.config.pipelineRegWidth;
    }

    return positions;
  }

  calculateLayout(components: CPUComponent[]): Map<string, ComponentLayout> {
    const layouts = new Map<string, ComponentLayout>();
    const stagePositions = this.calculateStagePositions();
    const byStage = this.groupByStage(components);

    for (const [stage, stageComponents] of byStage) {
      const stageLayout = stagePositions.get(stage)!;
      const stageLayouts = this.layoutStageComponents(stageComponents, stageLayout);
      
      for (const layout of stageLayouts) {
        layouts.set(layout.component.id, layout);
      }
    }

    return layouts;
  }

  private groupByStage(components: CPUComponent[]): Map<PipelineStage, CPUComponent[]> {
    const groups = new Map<PipelineStage, CPUComponent[]>();
    
    for (const comp of components) {
      if (!groups.has(comp.stage)) {
        groups.set(comp.stage, []);
      }
      groups.get(comp.stage)!.push(comp);
    }

    return groups;
  }

  private layoutStageComponents(components: CPUComponent[], stageLayout: StageLayout): ComponentLayout[] {
    const layouts: ComponentLayout[] = [];
    const { stage, x: stageX, width: stageWidth } = stageLayout;
    const centerX = stageX + stageWidth / 2;

    // 根据阶段定制布局
    const layoutMap = this.getStageLayoutMap(stage);
    
    for (const comp of components) {
      const layoutInfo = layoutMap[comp.id];
      if (layoutInfo) {
        const position: Point = {
          x: stageX + layoutInfo.relX,
          y: layoutInfo.y
        };
        
        layouts.push({
          component: comp,
          position,
          boundingBox: {
            x: position.x,
            y: position.y,
            width: comp.size.width,
            height: comp.size.height
          },
          stage: comp.stage
        });
      } else {
        // 默认居中布局
        layouts.push({
          component: comp,
          position: { x: centerX - comp.size.width / 2, y: 300 },
          boundingBox: {
            x: centerX - comp.size.width / 2,
            y: 300,
            width: comp.size.width,
            height: comp.size.height
          },
          stage: comp.stage
        });
      }
    }

    return layouts;
  }

  private getStageLayoutMap(stage: PipelineStage): Record<string, { relX: number; y: number }> {
    // 预定义每个阶段的组件位置 - 优化间距，让布局更宽松美观
    // 黄金比例间距：组件间垂直间距 50-80px，水平间距 60-100px
    const layouts: Record<PipelineStage, Record<string, { relX: number; y: number }>> = {
      IF: {
        // 左列
        'pc': { relX: 30, y: 320 },
        'pc-adder': { relX: 30, y: 180 },
        'pc-mux': { relX: 30, y: 80 },
        'branch-predictor': { relX: 30, y: 450 },
        // 右列
        'imem': { relX: 150, y: 280 },
        // 流水线寄存器
        'if-id-reg': { relX: 260, y: 80 }
      },
      ID: {
        // 左列 - 控制相关
        'control-unit': { relX: 30, y: 80 },
        'hazard-unit': { relX: 30, y: 200 },
        'sign-extend': { relX: 30, y: 320 },
        // 中列 - 寄存器堆
        'register-file': { relX: 180, y: 80 },
        // 右列 - 分支相关
        'branch-comp': { relX: 180, y: 250 },
        'branch-adder': { relX: 180, y: 360 },
        // 流水线寄存器
        'id-ex-reg': { relX: 340, y: 80 }
      },
      EX: {
        // 左列 - MUX和控制
        'alu-control': { relX: 30, y: 80 },
        'fwd-mux-a': { relX: 30, y: 180 },
        'fwd-mux-b': { relX: 30, y: 280 },
        'alu-src-mux': { relX: 30, y: 380 },
        'forward-unit': { relX: 30, y: 500 },
        // 中列 - ALU
        'alu': { relX: 180, y: 180 },
        'reg-dst-mux': { relX: 180, y: 360 },
        // 流水线寄存器
        'ex-mem-reg': { relX: 340, y: 80 }
      },
      MEM: {
        // 数据存储器居中
        'dmem': { relX: 80, y: 200 },
        // 流水线寄存器
        'mem-wb-reg': { relX: 240, y: 80 }
      },
      WB: {
        // 写回MUX居中
        'wb-mux': { relX: 100, y: 250 }
      }
    };

    return layouts[stage] || {};
  }

  calculatePipelineRegisterPositions(): Map<string, Point> {
    const positions = new Map<string, Point>();
    const stagePositions = this.calculateStagePositions();
    const stages: PipelineStage[] = ['IF', 'ID', 'EX', 'MEM'];
    const regNames = ['IF/ID', 'ID/EX', 'EX/MEM', 'MEM/WB'];

    for (let i = 0; i < stages.length; i++) {
      const stageLayout = stagePositions.get(stages[i])!;
      const x = stageLayout.x + stageLayout.width;
      positions.set(regNames[i], { x, y: 100 });
    }

    return positions;
  }

  validateNoOverlap(layouts: Map<string, ComponentLayout>): boolean {
    const boxes = Array.from(layouts.values()).map(l => l.boundingBox);
    
    for (let i = 0; i < boxes.length; i++) {
      for (let j = i + 1; j < boxes.length; j++) {
        if (this.boxesOverlap(boxes[i], boxes[j])) {
          return false;
        }
      }
    }
    return true;
  }

  private boxesOverlap(a: BoundingBox, b: BoundingBox): boolean {
    const margin = this.config.componentMargin;
    return !(
      a.x + a.width + margin <= b.x ||
      b.x + b.width + margin <= a.x ||
      a.y + a.height + margin <= b.y ||
      b.y + b.height + margin <= a.y
    );
  }

  getObstacles(layouts: Map<string, ComponentLayout>): BoundingBox[] {
    return Array.from(layouts.values()).map(l => ({
      x: l.boundingBox.x - 8,
      y: l.boundingBox.y - 8,
      width: l.boundingBox.width + 16,
      height: l.boundingBox.height + 16
    }));
  }
}
