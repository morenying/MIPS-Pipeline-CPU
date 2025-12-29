// 正交布线引擎 - 改进的A*算法，避免穿过器件和线交叉
// 学号: 2023212167 | 姓名: 莫仁鹰

import type { Point, BoundingBox } from '../types/cpu';
import type { RouterConfig, RouteRequest, Direction } from '../types/layout';

interface GridNode {
  x: number;
  y: number;
  g: number;
  h: number;
  f: number;
  parent: GridNode | null;
  direction: Direction | null;
}

interface LineSegment {
  p1: Point;
  p2: Point;
}

const DEFAULT_CONFIG: RouterConfig = {
  gridSize: 10,
  minSpacing: 12,
  turnPenalty: 25,
  obstaclePadding: 15
};

export class OrthogonalRouter {
  private config: RouterConfig;
  private existingPaths: LineSegment[] = [];

  constructor(config: Partial<RouterConfig> = {}) {
    this.config = { ...DEFAULT_CONFIG, ...config };
  }

  // 重置已有路径（每次重新计算所有连线时调用）
  resetExistingPaths(): void {
    this.existingPaths = [];
  }

  // 添加已布好的路径作为障碍
  addExistingPath(path: Point[]): void {
    for (let i = 0; i < path.length - 1; i++) {
      this.existingPaths.push({ p1: path[i], p2: path[i + 1] });
    }
  }

  calculatePath(request: RouteRequest): Point[] {
    const { start, end, obstacles } = request;
    
    // 如果起点终点相同，直接返回
    if (Math.abs(start.x - end.x) < 1 && Math.abs(start.y - end.y) < 1) {
      return [start, end];
    }

    // 扩展障碍物边界
    const expandedObstacles = obstacles.map(obs => this.expandObstacle(obs));

    // 首先尝试简单路径
    const simplePath = this.trySimplePaths(start, end, expandedObstacles);
    if (simplePath) {
      return simplePath;
    }

    // 使用改进的A*算法
    const path = this.aStarRoute(start, end, expandedObstacles);
    return this.simplifyPath(path);
  }

  private expandObstacle(obs: BoundingBox): BoundingBox {
    const padding = this.config.obstaclePadding;
    return {
      x: obs.x - padding,
      y: obs.y - padding,
      width: obs.width + padding * 2,
      height: obs.height + padding * 2
    };
  }

  private trySimplePaths(start: Point, end: Point, obstacles: BoundingBox[]): Point[] | null {
    // 如果已经是正交的（水平或垂直），检查是否穿过障碍物
    if (Math.abs(start.x - end.x) < 1) {
      // 垂直线
      if (!this.lineIntersectsAnyObstacle(start, end, obstacles)) {
        return [start, end];
      }
    } else if (Math.abs(start.y - end.y) < 1) {
      // 水平线
      if (!this.lineIntersectsAnyObstacle(start, end, obstacles)) {
        return [start, end];
      }
    }

    // 尝试多种L形和Z形路径
    const paths = this.generateCandidatePaths(start, end);
    
    for (const path of paths) {
      if (!this.pathIntersectsObstacles(path, obstacles) && 
          !this.pathIntersectsExistingPaths(path)) {
        return path;
      }
    }

    return null;
  }

  private generateCandidatePaths(start: Point, end: Point): Point[][] {
    const paths: Point[][] = [];
    const { minSpacing } = this.config;

    // L形路径 - 先水平后垂直
    paths.push([start, { x: end.x, y: start.y }, end]);
    
    // L形路径 - 先垂直后水平
    paths.push([start, { x: start.x, y: end.y }, end]);

    // Z形路径 - 多个中间点位置
    const offsets = [0, -minSpacing * 2, minSpacing * 2, -minSpacing * 4, minSpacing * 4];
    
    for (const offset of offsets) {
      const midX = (start.x + end.x) / 2 + offset;
      paths.push([
        start,
        { x: midX, y: start.y },
        { x: midX, y: end.y },
        end
      ]);

      const midY = (start.y + end.y) / 2 + offset;
      paths.push([
        start,
        { x: start.x, y: midY },
        { x: end.x, y: midY },
        end
      ]);
    }

    // U形路径 - 绕过障碍物
    const detourOffsets = [-50, 50, -80, 80, -120, 120];
    for (const detour of detourOffsets) {
      // 向上/下绕
      paths.push([
        start,
        { x: start.x, y: start.y + detour },
        { x: end.x, y: start.y + detour },
        end
      ]);
      // 向左/右绕
      paths.push([
        start,
        { x: start.x + detour, y: start.y },
        { x: start.x + detour, y: end.y },
        end
      ]);
    }

    return paths;
  }

  private pathIntersectsObstacles(path: Point[], obstacles: BoundingBox[]): boolean {
    for (let i = 0; i < path.length - 1; i++) {
      if (this.lineIntersectsAnyObstacle(path[i], path[i + 1], obstacles)) {
        return true;
      }
    }
    return false;
  }

  private lineIntersectsAnyObstacle(p1: Point, p2: Point, obstacles: BoundingBox[]): boolean {
    for (const obs of obstacles) {
      if (this.lineIntersectsBox(p1, p2, obs)) {
        return true;
      }
    }
    return false;
  }

  private lineIntersectsBox(p1: Point, p2: Point, box: BoundingBox): boolean {
    const minX = Math.min(p1.x, p2.x);
    const maxX = Math.max(p1.x, p2.x);
    const minY = Math.min(p1.y, p2.y);
    const maxY = Math.max(p1.y, p2.y);

    const boxRight = box.x + box.width;
    const boxBottom = box.y + box.height;

    // 快速排除 - 线段完全在盒子外
    if (maxX < box.x || minX > boxRight) return false;
    if (maxY < box.y || minY > boxBottom) return false;

    // 检查线段是否穿过盒子内部
    if (Math.abs(p1.x - p2.x) < 1) {
      // 垂直线 - 检查x是否在盒子范围内，且y范围与盒子重叠
      return p1.x > box.x && p1.x < boxRight &&
             maxY > box.y && minY < boxBottom;
    } else if (Math.abs(p1.y - p2.y) < 1) {
      // 水平线 - 检查y是否在盒子范围内，且x范围与盒子重叠
      return p1.y > box.y && p1.y < boxBottom &&
             maxX > box.x && minX < boxRight;
    }

    return false;
  }

  private pathIntersectsExistingPaths(path: Point[]): boolean {
    for (let i = 0; i < path.length - 1; i++) {
      const seg1 = { p1: path[i], p2: path[i + 1] };
      for (const seg2 of this.existingPaths) {
        if (this.segmentsIntersect(seg1, seg2)) {
          return true;
        }
      }
    }
    return false;
  }

  private segmentsIntersect(seg1: LineSegment, seg2: LineSegment): boolean {
    // 检查两条正交线段是否相交（不包括端点重合）
    const { p1: a1, p2: a2 } = seg1;
    const { p1: b1, p2: b2 } = seg2;

    const a1x = Math.min(a1.x, a2.x);
    const a2x = Math.max(a1.x, a2.x);
    const a1y = Math.min(a1.y, a2.y);
    const a2y = Math.max(a1.y, a2.y);

    const b1x = Math.min(b1.x, b2.x);
    const b2x = Math.max(b1.x, b2.x);
    const b1y = Math.min(b1.y, b2.y);
    const b2y = Math.max(b1.y, b2.y);

    const aIsHorizontal = Math.abs(a1.y - a2.y) < 1;
    const bIsHorizontal = Math.abs(b1.y - b2.y) < 1;

    // 如果两条线都是水平或都是垂直，检查是否重叠
    if (aIsHorizontal === bIsHorizontal) {
      if (aIsHorizontal) {
        // 两条水平线
        if (Math.abs(a1.y - b1.y) < 3) {
          // 同一水平线上，检查x范围是否重叠
          return a1x < b2x && a2x > b1x;
        }
      } else {
        // 两条垂直线
        if (Math.abs(a1.x - b1.x) < 3) {
          // 同一垂直线上，检查y范围是否重叠
          return a1y < b2y && a2y > b1y;
        }
      }
      return false;
    }

    // 一条水平一条垂直 - 检查是否十字交叉
    const hSeg = aIsHorizontal ? { x1: a1x, x2: a2x, y: a1.y } : { x1: b1x, x2: b2x, y: b1.y };
    const vSeg = aIsHorizontal ? { y1: b1y, y2: b2y, x: b1.x } : { y1: a1y, y2: a2y, x: a1.x };

    // 检查交点是否在两条线段的内部（不包括端点）
    const margin = 2;
    return vSeg.x > hSeg.x1 + margin && vSeg.x < hSeg.x2 - margin &&
           hSeg.y > vSeg.y1 + margin && hSeg.y < vSeg.y2 - margin;
  }

  private aStarRoute(start: Point, end: Point, obstacles: BoundingBox[]): Point[] {
    const { gridSize } = this.config;
    const startNode = this.snapToGrid(start);
    const endNode = this.snapToGrid(end);

    const openSet: GridNode[] = [];
    const closedSet = new Map<string, GridNode>();

    const startGridNode: GridNode = {
      x: startNode.x,
      y: startNode.y,
      g: 0,
      h: this.heuristic(startNode, endNode),
      f: 0,
      parent: null,
      direction: null
    };
    startGridNode.f = startGridNode.g + startGridNode.h;
    openSet.push(startGridNode);

    const directions: { dx: number; dy: number; dir: Direction }[] = [
      { dx: gridSize, dy: 0, dir: 'right' },
      { dx: -gridSize, dy: 0, dir: 'left' },
      { dx: 0, dy: gridSize, dir: 'down' },
      { dx: 0, dy: -gridSize, dir: 'up' }
    ];

    let iterations = 0;
    const maxIterations = 8000;

    while (openSet.length > 0 && iterations < maxIterations) {
      iterations++;

      // 找到f值最小的节点
      openSet.sort((a, b) => a.f - b.f);
      const current = openSet.shift()!;
      const currentKey = `${current.x},${current.y}`;

      // 到达终点附近
      if (Math.abs(current.x - endNode.x) <= gridSize && 
          Math.abs(current.y - endNode.y) <= gridSize) {
        return this.reconstructPath(current, start, end);
      }

      closedSet.set(currentKey, current);

      // 探索邻居
      for (const { dx, dy, dir } of directions) {
        const nx = current.x + dx;
        const ny = current.y + dy;
        const key = `${nx},${ny}`;

        if (closedSet.has(key)) continue;
        
        // 检查这一步是否穿过障碍物
        if (this.lineIntersectsAnyObstacle(
          { x: current.x, y: current.y },
          { x: nx, y: ny },
          obstacles
        )) continue;

        // 检查是否与已有路径交叉
        if (this.segmentIntersectsExistingPaths(
          { x: current.x, y: current.y },
          { x: nx, y: ny }
        )) continue;

        // 计算代价
        let g = current.g + gridSize;
        
        // 转弯惩罚
        if (current.direction && current.direction !== dir) {
          g += this.config.turnPenalty;
        }

        // 靠近已有路径的惩罚
        g += this.proximityPenalty({ x: nx, y: ny });

        const existingIdx = openSet.findIndex(n => n.x === nx && n.y === ny);
        if (existingIdx >= 0) {
          if (g < openSet[existingIdx].g) {
            openSet[existingIdx].g = g;
            openSet[existingIdx].f = g + openSet[existingIdx].h;
            openSet[existingIdx].parent = current;
            openSet[existingIdx].direction = dir;
          }
        } else {
          const h = this.heuristic({ x: nx, y: ny }, endNode);
          openSet.push({
            x: nx,
            y: ny,
            g,
            h,
            f: g + h,
            parent: current,
            direction: dir
          });
        }
      }
    }

    // 如果A*找不到路径，使用绕行路径
    return this.createDetourPath(start, end, obstacles);
  }

  private segmentIntersectsExistingPaths(p1: Point, p2: Point): boolean {
    const seg = { p1, p2 };
    for (const existing of this.existingPaths) {
      if (this.segmentsIntersect(seg, existing)) {
        return true;
      }
    }
    return false;
  }

  private proximityPenalty(point: Point): number {
    let penalty = 0;
    const threshold = 20;
    
    for (const seg of this.existingPaths) {
      const dist = this.pointToSegmentDistance(point, seg);
      if (dist < threshold) {
        penalty += (threshold - dist) * 0.5;
      }
    }
    
    return penalty;
  }

  private pointToSegmentDistance(point: Point, seg: LineSegment): number {
    const { p1, p2 } = seg;
    
    if (Math.abs(p1.x - p2.x) < 1) {
      // 垂直线段
      const minY = Math.min(p1.y, p2.y);
      const maxY = Math.max(p1.y, p2.y);
      if (point.y >= minY && point.y <= maxY) {
        return Math.abs(point.x - p1.x);
      }
      return Math.min(
        Math.hypot(point.x - p1.x, point.y - p1.y),
        Math.hypot(point.x - p2.x, point.y - p2.y)
      );
    } else {
      // 水平线段
      const minX = Math.min(p1.x, p2.x);
      const maxX = Math.max(p1.x, p2.x);
      if (point.x >= minX && point.x <= maxX) {
        return Math.abs(point.y - p1.y);
      }
      return Math.min(
        Math.hypot(point.x - p1.x, point.y - p1.y),
        Math.hypot(point.x - p2.x, point.y - p2.y)
      );
    }
  }

  private createDetourPath(start: Point, end: Point, obstacles: BoundingBox[]): Point[] {
    // 创建一个大幅绕行的路径
    const detourAmount = 150;
    
    // 尝试向上绕
    const pathUp = [
      start,
      { x: start.x, y: Math.min(start.y, end.y) - detourAmount },
      { x: end.x, y: Math.min(start.y, end.y) - detourAmount },
      end
    ];
    if (!this.pathIntersectsObstacles(pathUp, obstacles)) {
      return pathUp;
    }

    // 尝试向下绕
    const pathDown = [
      start,
      { x: start.x, y: Math.max(start.y, end.y) + detourAmount },
      { x: end.x, y: Math.max(start.y, end.y) + detourAmount },
      end
    ];
    if (!this.pathIntersectsObstacles(pathDown, obstacles)) {
      return pathDown;
    }

    // 最后的备选方案 - L形
    return [start, { x: end.x, y: start.y }, end];
  }

  private snapToGrid(point: Point): Point {
    const { gridSize } = this.config;
    return {
      x: Math.round(point.x / gridSize) * gridSize,
      y: Math.round(point.y / gridSize) * gridSize
    };
  }

  private heuristic(a: Point, b: Point): number {
    // 曼哈顿距离 + 转弯估计
    const dx = Math.abs(a.x - b.x);
    const dy = Math.abs(a.y - b.y);
    const turns = (dx > 0 && dy > 0) ? 1 : 0;
    return dx + dy + turns * this.config.turnPenalty;
  }

  private reconstructPath(node: GridNode, start: Point, end: Point): Point[] {
    const path: Point[] = [];
    let current: GridNode | null = node;

    while (current) {
      path.unshift({ x: current.x, y: current.y });
      current = current.parent;
    }

    // 确保起点和终点精确
    if (path.length > 0) {
      path[0] = start;
      path[path.length - 1] = end;
    }

    // 确保路径是正交的
    return this.ensureOrthogonal(path);
  }

  private ensureOrthogonal(path: Point[]): Point[] {
    if (path.length < 2) return path;
    
    const result: Point[] = [path[0]];
    
    for (let i = 1; i < path.length; i++) {
      const prev = result[result.length - 1];
      const curr = path[i];
      
      // 如果不是正交的，添加中间点
      if (Math.abs(prev.x - curr.x) > 1 && Math.abs(prev.y - curr.y) > 1) {
        result.push({ x: curr.x, y: prev.y });
      }
      result.push(curr);
    }
    
    return result;
  }

  simplifyPath(path: Point[]): Point[] {
    if (path.length < 3) return path;

    const simplified: Point[] = [path[0]];

    for (let i = 1; i < path.length - 1; i++) {
      const prev = path[i - 1];
      const curr = path[i];
      const next = path[i + 1];

      // 检查方向是否改变
      const dx1 = Math.sign(curr.x - prev.x);
      const dy1 = Math.sign(curr.y - prev.y);
      const dx2 = Math.sign(next.x - curr.x);
      const dy2 = Math.sign(next.y - curr.y);

      if (dx1 !== dx2 || dy1 !== dy2) {
        simplified.push(curr);
      }
    }

    simplified.push(path[path.length - 1]);
    return simplified;
  }

  // 验证路径是否全部正交
  isOrthogonal(path: Point[]): boolean {
    for (let i = 0; i < path.length - 1; i++) {
      const p1 = path[i];
      const p2 = path[i + 1];
      if (Math.abs(p1.x - p2.x) > 1 && Math.abs(p1.y - p2.y) > 1) {
        return false;
      }
    }
    return true;
  }
}
