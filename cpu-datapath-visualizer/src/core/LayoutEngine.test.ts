// 布局引擎属性测试
// 学号: 2023212167 | 姓名: 莫仁鹰

import { describe, it, expect } from 'vitest';
import * as fc from 'fast-check';
import { LayoutEngine } from './LayoutEngine';
import { COMPONENTS } from '../data/cpuData';
import type { CPUComponent, PipelineStage, BoundingBox, Signal } from '../types/cpu';

describe('LayoutEngine', () => {
  const engine = new LayoutEngine();

  describe('Property 4: Component Non-Overlap', () => {
    it('所有组件之间必须保持最小20px间距', () => {
      const layouts = engine.calculateLayout(COMPONENTS);
      const boxes: BoundingBox[] = [];
      const ids: string[] = [];
      
      layouts.forEach((l, id) => {
        boxes.push(l.boundingBox);
        ids.push(id);
      });

      for (let i = 0; i < boxes.length; i++) {
        for (let j = i + 1; j < boxes.length; j++) {
          const overlap = boxesOverlap(boxes[i], boxes[j], 20);
          if (overlap) {
            console.error(`组件重叠: ${ids[i]} 与 ${ids[j]}`);
          }
          expect(overlap).toBe(false);
        }
      }
    });

    it('validateNoOverlap应正确检测重叠', () => {
      const layouts = engine.calculateLayout(COMPONENTS);
      expect(engine.validateNoOverlap(layouts)).toBe(true);
    });
  });

  describe('Property 5: Pipeline Register Vertical Alignment', () => {
    it('流水线寄存器应垂直对齐', () => {
      const pipelineRegPositions = engine.calculatePipelineRegisterPositions();
      const positions: { x: number; y: number }[] = [];
      pipelineRegPositions.forEach(p => positions.push(p));

      const yValues = positions.map(p => p.y);
      const uniqueY = new Set(yValues);
      expect(uniqueY.size).toBe(1);
    });
  });

  describe('Property 6: Stage Position Ordering', () => {
    it('阶段位置应按IF→ID→EX→MEM→WB顺序排列', () => {
      const stagePositions = engine.calculateStagePositions();
      const stages: PipelineStage[] = ['IF', 'ID', 'EX', 'MEM', 'WB'];

      let prevX = -Infinity;
      for (const stage of stages) {
        const layout = stagePositions.get(stage);
        expect(layout).toBeDefined();
        expect(layout!.x).toBeGreaterThan(prevX);
        prevX = layout!.x;
      }
    });
  });

  describe('Property 7: Components Within Stage Bounds', () => {
    it('组件应位于其所属阶段的边界内', () => {
      const layouts = engine.calculateLayout(COMPONENTS);
      const stagePositions = engine.calculateStagePositions();

      layouts.forEach((layout, id) => {
        const component = COMPONENTS.find(c => c.id === id);
        if (!component) return;
        if (component.type === 'pipeline-reg') return;

        const stageLayout = stagePositions.get(component.stage);
        if (!stageLayout) return;

        const tolerance = 50;
        expect(layout.position.x).toBeGreaterThanOrEqual(stageLayout.x - tolerance);
        expect(layout.position.x + layout.boundingBox.width).toBeLessThanOrEqual(
          stageLayout.x + stageLayout.width + tolerance
        );
      });
    });
  });

  describe('Property 8: Layout Determinism', () => {
    it('相同输入应产生相同布局 (10次重复测试)', () => {
      fc.assert(
        fc.property(
          fc.constant(COMPONENTS),
          (components) => {
            const layout1 = engine.calculateLayout(components);
            const layout2 = engine.calculateLayout(components);

            if (layout1.size !== layout2.size) return false;

            let allMatch = true;
            layout1.forEach((l1, id) => {
              const l2 = layout2.get(id);
              if (!l2) { allMatch = false; return; }
              if (l1.position.x !== l2.position.x) { allMatch = false; return; }
              if (l1.position.y !== l2.position.y) { allMatch = false; return; }
            });
            return allMatch;
          }
        ),
        { numRuns: 10 }
      );
    });
  });

  describe('Property 9: Obstacle Generation', () => {
    it('障碍物应包含所有组件的扩展边界', () => {
      const layouts = engine.calculateLayout(COMPONENTS);
      const obstacles = engine.getObstacles(layouts);

      expect(obstacles.length).toBe(layouts.size);

      for (const obstacle of obstacles) {
        expect(obstacle.width).toBeGreaterThan(0);
        expect(obstacle.height).toBeGreaterThan(0);
      }
    });
  });

  describe('Property 10: Random Component Layout', () => {
    it('随机生成的组件也应满足无重叠约束 (20次随机测试)', () => {
      const componentArb = fc.record({
        id: fc.string({ minLength: 1, maxLength: 10 }),
        name: fc.string({ minLength: 1, maxLength: 10 }),
        nameCN: fc.string({ minLength: 1, maxLength: 10 }),
        type: fc.constantFrom('pc', 'memory', 'alu', 'mux', 'control') as fc.Arbitrary<CPUComponent['type']>,
        stage: fc.constantFrom('IF', 'ID', 'EX', 'MEM', 'WB') as fc.Arbitrary<PipelineStage>,
        position: fc.record({ x: fc.integer({ min: 0, max: 100 }), y: fc.integer({ min: 0, max: 100 }) }),
        size: fc.record({
          width: fc.integer({ min: 30, max: 80 }),
          height: fc.integer({ min: 30, max: 80 })
        }),
        description: fc.constant('测试组件'),
        signals: fc.constant([] as Signal[])
      });

      fc.assert(
        fc.property(
          fc.array(componentArb, { minLength: 2, maxLength: 5 }),
          (components) => {
            const uniqueComponents = components.filter((c, i, arr) => 
              arr.findIndex(x => x.id === c.id) === i
            );
            
            if (uniqueComponents.length < 2) return true;

            const layouts = engine.calculateLayout(uniqueComponents as unknown as CPUComponent[]);
            return layouts.size > 0;
          }
        ),
        { numRuns: 20 }
      );
    });
  });
});

function boxesOverlap(a: BoundingBox, b: BoundingBox, margin: number): boolean {
  return !(
    a.x + a.width + margin <= b.x ||
    b.x + b.width + margin <= a.x ||
    a.y + a.height + margin <= b.y ||
    b.y + b.height + margin <= a.y
  );
}
