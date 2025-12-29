// 正交布线引擎属性测试
// 学号: 2023212167 | 姓名: 莫仁鹰

import { describe, it } from 'vitest';
import * as fc from 'fast-check';
import { OrthogonalRouter } from './OrthogonalRouter';
import type { Point, BoundingBox } from '../types/cpu';

describe('OrthogonalRouter', () => {
  const router = new OrthogonalRouter();

  // 生成有效点的arbitrary
  const pointArb = fc.record({
    x: fc.integer({ min: 0, max: 1800 }),
    y: fc.integer({ min: 0, max: 900 })
  });

  // 生成障碍物的arbitrary
  const obstacleArb = fc.record({
    x: fc.integer({ min: 50, max: 1700 }),
    y: fc.integer({ min: 50, max: 800 }),
    width: fc.integer({ min: 20, max: 100 }),
    height: fc.integer({ min: 20, max: 100 })
  });

  describe('Property 1: Orthogonal Path Segments', () => {
    it('所有路径段必须是水平或垂直的 (100次随机测试)', () => {
      fc.assert(
        fc.property(
          pointArb,
          pointArb,
          fc.array(obstacleArb, { minLength: 0, maxLength: 5 }),
          (start, end, obstacles) => {
            // 确保起点终点不在障碍物内
            const validObstacles = obstacles.filter(obs => 
              !isPointInBox(start, obs) && !isPointInBox(end, obs)
            );

            const path = router.calculatePath({
              id: 'test',
              start,
              end,
              obstacles: validObstacles
            });

            // 验证所有路径段都是正交的
            return router.isOrthogonal(path);
          }
        ),
        { numRuns: 100 }
      );
    });
  });

  describe('Property 2: Path Obstacle Avoidance', () => {
    it('路径不应穿过障碍物内部 (50次随机测试)', () => {
      fc.assert(
        fc.property(
          pointArb,
          pointArb,
          fc.array(obstacleArb, { minLength: 1, maxLength: 3 }),
          (start, end, obstacles) => {
            // 确保起点终点不在障碍物内
            const validObstacles = obstacles.filter(obs => 
              !isPointInBox(start, obs) && !isPointInBox(end, obs)
            );

            if (validObstacles.length === 0) return true;

            const path = router.calculatePath({
              id: 'test',
              start,
              end,
              obstacles: validObstacles
            });

            // 验证路径不穿过障碍物内部
            for (let i = 0; i < path.length - 1; i++) {
              for (const obs of validObstacles) {
                if (linePassesThroughBox(path[i], path[i + 1], obs)) {
                  return false;
                }
              }
            }
            return true;
          }
        ),
        { numRuns: 50 }
      );
    });
  });

  describe('Property 3: Path Connectivity', () => {
    it('路径必须连接起点和终点 (100次随机测试)', () => {
      fc.assert(
        fc.property(
          pointArb,
          pointArb,
          (start, end) => {
            const path = router.calculatePath({
              id: 'test',
              start,
              end,
              obstacles: []
            });

            // 路径至少有2个点
            if (path.length < 2) return false;
            
            // 起点匹配
            if (path[0].x !== start.x || path[0].y !== start.y) return false;
            
            // 终点匹配
            if (path[path.length - 1].x !== end.x || path[path.length - 1].y !== end.y) return false;

            return true;
          }
        ),
        { numRuns: 100 }
      );
    });
  });

  describe('Property 4: Path Simplification', () => {
    it('简化后的路径不应有共线的连续段 (50次随机测试)', () => {
      fc.assert(
        fc.property(
          pointArb,
          pointArb,
          (start, end) => {
            const path = router.calculatePath({
              id: 'test',
              start,
              end,
              obstacles: []
            });

            const simplified = router.simplifyPath(path);

            // 检查没有共线的连续段
            for (let i = 1; i < simplified.length - 1; i++) {
              const prev = simplified[i - 1];
              const curr = simplified[i];
              const next = simplified[i + 1];

              const dx1 = Math.sign(curr.x - prev.x);
              const dy1 = Math.sign(curr.y - prev.y);
              const dx2 = Math.sign(next.x - curr.x);
              const dy2 = Math.sign(next.y - curr.y);

              // 如果方向相同，说明可以合并，这是不允许的
              if (dx1 === dx2 && dy1 === dy2) return false;
            }
            return true;
          }
        ),
        { numRuns: 50 }
      );
    });
  });

  describe('Property 5: Path Continuity', () => {
    it('路径中相邻点必须连续（无跳跃）(50次随机测试)', () => {
      fc.assert(
        fc.property(
          pointArb,
          pointArb,
          (start, end) => {
            const path = router.calculatePath({
              id: 'test',
              start,
              end,
              obstacles: []
            });

            // 检查相邻点是否连续（只能水平或垂直移动）
            for (let i = 0; i < path.length - 1; i++) {
              const curr = path[i];
              const next = path[i + 1];
              
              // 必须是水平或垂直移动
              const isHorizontal = curr.y === next.y;
              const isVertical = curr.x === next.x;
              
              if (!isHorizontal && !isVertical) return false;
            }
            return true;
          }
        ),
        { numRuns: 50 }
      );
    });
  });
});

// 辅助函数
function isPointInBox(point: Point, box: BoundingBox): boolean {
  return point.x >= box.x && point.x <= box.x + box.width &&
         point.y >= box.y && point.y <= box.y + box.height;
}

function linePassesThroughBox(p1: Point, p2: Point, box: BoundingBox): boolean {
  // 检查线段是否穿过盒子内部（不只是边缘）
  const padding = 5; // 内部边距
  const innerBox = {
    x: box.x + padding,
    y: box.y + padding,
    width: Math.max(0, box.width - padding * 2),
    height: Math.max(0, box.height - padding * 2)
  };

  if (innerBox.width <= 0 || innerBox.height <= 0) return false;

  const minX = Math.min(p1.x, p2.x);
  const maxX = Math.max(p1.x, p2.x);
  const minY = Math.min(p1.y, p2.y);
  const maxY = Math.max(p1.y, p2.y);

  // 检查线段是否与内部盒子相交
  if (maxX < innerBox.x || minX > innerBox.x + innerBox.width) return false;
  if (maxY < innerBox.y || minY > innerBox.y + innerBox.height) return false;

  // 水平线段
  if (p1.y === p2.y) {
    return p1.y > innerBox.y && p1.y < innerBox.y + innerBox.height &&
           !(maxX <= innerBox.x || minX >= innerBox.x + innerBox.width);
  }
  
  // 垂直线段
  if (p1.x === p2.x) {
    return p1.x > innerBox.x && p1.x < innerBox.x + innerBox.width &&
           !(maxY <= innerBox.y || minY >= innerBox.y + innerBox.height);
  }

  return false;
}
