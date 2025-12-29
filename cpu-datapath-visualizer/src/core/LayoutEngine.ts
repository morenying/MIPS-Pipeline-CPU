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
    // 预定义每个阶段的组件位置 - 确保无重叠，最小20px间距
    // 组件尺寸参考:
    // pc: 60x50, pc-adder: 50x45, imem: 80x100, pc-mux: 40x60, branch-predictor: 70x55
    // control-unit: 90x70, register-file: 100x110, sign-extend: 70x40, hazard-unit: 80x55
    // branch-comp: 60x45, branch-adder: 55x45
    // alu: 80x100, alu-control: 70x45, forward-unit: 80x55, fwd-mux-a/b: 40x50, alu-src-mux: 40x50
    // reg-dst-mux: 40x45, dmem: 90x110, wb-mux: 50x55
    // pipeline-reg: 30x400
    const layouts: Record<PipelineStage, Record<string, { relX: number; y: number }>> = {
      IF: {
        // pc: 60x50 at (20, 280)
        'pc': { relX: 20, y: 280 },
        // pc-adder: 50x45 at (20, 160) - 上方，与pc间距 280-160-45=75 > 20 ✓
        'pc-adder': { relX: 20, y: 160 },
        // imem: 80x100 at (110, 250) - pc右侧，间距 110-20-60=30 > 20 ✓
        'imem': { relX: 110, y: 250 },
        // pc-mux: 40x60 at (20, 80) - 最上方
        'pc-mux': { relX: 20, y: 80 },
        // branch-predictor: 70x55 at (20, 380) - pc下方，间距 380-280-50=50 > 20 ✓
        'branch-predictor': { relX: 20, y: 380 },
        // if-id-reg: 30x400 at (210, 80) - 右侧
        'if-id-reg': { relX: 210, y: 80 }
      },
      ID: {
        // control-unit: 90x70 at (20, 80)
        'control-unit': { relX: 20, y: 80 },
        // hazard-unit: 80x55 at (20, 180) - control下方，间距 180-80-70=30 > 20 ✓
        'hazard-unit': { relX: 20, y: 180 },
        // register-file: 100x110 at (130, 80) - control右侧，间距 130-20-90=20 ✓
        'register-file': { relX: 130, y: 80 },
        // sign-extend: 70x40 at (20, 280) - hazard下方，间距 280-180-55=45 > 20 ✓
        'sign-extend': { relX: 20, y: 280 },
        // branch-comp: 60x45 at (130, 220) - register下方，间距 220-80-110=30 > 20 ✓
        'branch-comp': { relX: 130, y: 220 },
        // branch-adder: 55x45 at (130, 300) - branch-comp下方，间距 300-220-45=35 > 20 ✓
        'branch-adder': { relX: 130, y: 300 },
        // id-ex-reg: 30x400 at (260, 80) - 右侧
        'id-ex-reg': { relX: 260, y: 80 }
      },
      EX: {
        // alu-control: 70x45 at (20, 80)
        'alu-control': { relX: 20, y: 80 },
        // fwd-mux-a: 40x50 at (20, 160) - alu-control下方，间距 160-80-45=35 > 20 ✓
        'fwd-mux-a': { relX: 20, y: 160 },
        // fwd-mux-b: 40x50 at (20, 240) - fwd-mux-a下方，间距 240-160-50=30 > 20 ✓
        'fwd-mux-b': { relX: 20, y: 240 },
        // alu-src-mux: 40x50 at (20, 320) - fwd-mux-b下方，间距 320-240-50=30 > 20 ✓
        'alu-src-mux': { relX: 20, y: 320 },
        // forward-unit: 80x55 at (20, 400) - alu-src-mux下方，间距 400-320-50=30 > 20 ✓
        'forward-unit': { relX: 20, y: 400 },
        // alu: 80x100 at (120, 160) - 右侧列
        'alu': { relX: 120, y: 160 },
        // reg-dst-mux: 40x45 at (120, 300) - alu下方，间距 300-160-100=40 > 20 ✓
        'reg-dst-mux': { relX: 120, y: 300 },
        // ex-mem-reg: 30x400 at (230, 80) - 右侧
        'ex-mem-reg': { relX: 230, y: 80 }
      },
      MEM: {
        // dmem: 90x110 at (40, 180)
        'dmem': { relX: 40, y: 180 },
        // mem-wb-reg: 30x400 at (160, 80) - 右侧
        'mem-wb-reg': { relX: 160, y: 80 }
      },
      WB: {
        // wb-mux: 50x55 at (40, 220)
        'wb-mux': { relX: 40, y: 220 }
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
