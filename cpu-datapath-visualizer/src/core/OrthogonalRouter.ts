// 正交布线引擎 - A*算法实现正交路径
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

const DEFAULT_CONFIG: RouterConfig = {
  gridSize: 8,
  minSpacing: 8,
  turnPenalty: 15,
  obstaclePadding: 4
};

export class OrthogonalRouter {
  private config: RouterConfig;

  constructor(config: Partial<RouterConfig> = {}) {
    this.config = { ...DEFAULT_CONFIG, ...config };
  }

  calculatePath(request: RouteRequest): Point[] {
    const { start, end, obstacles } = request;
    
    // 如果起点终点相同，直接返回
    if (start.x === end.x && start.y === end.y) {
      return [start, end];
    }

    // 如果已经是正交的（水平或垂直），直接返回
    if (start.x === end.x || start.y === end.y) {
      return [start, end];
    }

    // 使用L形或Z形路径
    const simplePath = this.calculateSimplePath(start, end, obstacles);
    if (simplePath && !this.pathIntersectsObstacles(simplePath, obstacles)) {
      return simplePath;
    }

    // 如果简单路径不行，使用A*
    const path = this.aStarOrthogonal(start, end, obstacles);
    return this.simplifyPath(path);
  }

  private calculateSimplePath(start: Point, end: Point, obstacles: BoundingBox[]): Point[] | null {
    // 尝试L形路径（先水平后垂直）
    const midPoint1: Point = { x: end.x, y: start.y };
    const lPath1 = [start, midPoint1, end];
    if (!this.pathIntersectsObstacles(lPath1, obstacles)) {
      return lPath1;
    }

    // 尝试L形路径（先垂直后水平）
    const midPoint2: Point = { x: start.x, y: end.y };
    const lPath2 = [start, midPoint2, end];
    if (!this.pathIntersectsObstacles(lPath2, obstacles)) {
      return lPath2;
    }

    // 尝试Z形路径
    const midX = (start.x + end.x) / 2;
    const zPath1 = [
      start,
      { x: midX, y: start.y },
      { x: midX, y: end.y },
      end
    ];
    if (!this.pathIntersectsObstacles(zPath1, obstacles)) {
      return zPath1;
    }

    const midY = (start.y + end.y) / 2;
    const zPath2 = [
      start,
      { x: start.x, y: midY },
      { x: end.x, y: midY },
      end
    ];
    if (!this.pathIntersectsObstacles(zPath2, obstacles)) {
      return zPath2;
    }

    return null;
  }

  private pathIntersectsObstacles(path: Point[], obstacles: BoundingBox[]): boolean {
    for (let i = 0; i < path.length - 1; i++) {
      for (const obstacle of obstacles) {
        if (this.lineIntersectsBox(path[i], path[i + 1], obstacle)) {
          return true;
        }
      }
    }
    return false;
  }

  private lineIntersectsBox(p1: Point, p2: Point, box: BoundingBox): boolean {
    const padding = this.config.obstaclePadding;
    const expandedBox = {
      x: box.x - padding,
      y: box.y - padding,
      width: box.width + padding * 2,
      height: box.height + padding * 2
    };

    // 检查线段是否与扩展后的盒子相交
    const minX = Math.min(p1.x, p2.x);
    const maxX = Math.max(p1.x, p2.x);
    const minY = Math.min(p1.y, p2.y);
    const maxY = Math.max(p1.y, p2.y);

    // 快速排除
    if (maxX < expandedBox.x || minX > expandedBox.x + expandedBox.width) return false;
    if (maxY < expandedBox.y || minY > expandedBox.y + expandedBox.height) return false;

    // 检查线段是否穿过盒子内部
    if (p1.x === p2.x) {
      // 垂直线
      return p1.x > expandedBox.x && p1.x < expandedBox.x + expandedBox.width &&
             !(maxY <= expandedBox.y || minY >= expandedBox.y + expandedBox.height);
    } else {
      // 水平线
      return p1.y > expandedBox.y && p1.y < expandedBox.y + expandedBox.height &&
             !(maxX <= expandedBox.x || minX >= expandedBox.x + expandedBox.width);
    }
  }

  private aStarOrthogonal(start: Point, end: Point, obstacles: BoundingBox[]): Point[] {
    const { gridSize } = this.config;
    const startNode = this.snapToGrid(start);
    const endNode = this.snapToGrid(end);

    const openSet: GridNode[] = [];
    const closedSet = new Set<string>();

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
    const maxIterations = 5000;

    while (openSet.length > 0 && iterations < maxIterations) {
      iterations++;

      // 找到f值最小的节点
      openSet.sort((a, b) => a.f - b.f);
      const current = openSet.shift()!;

      // 到达终点
      if (Math.abs(current.x - endNode.x) < gridSize && 
          Math.abs(current.y - endNode.y) < gridSize) {
        return this.reconstructPath(current, start, end);
      }

      closedSet.add(`${current.x},${current.y}`);

      // 探索邻居
      for (const { dx, dy, dir } of directions) {
        const nx = current.x + dx;
        const ny = current.y + dy;
        const key = `${nx},${ny}`;

        if (closedSet.has(key)) continue;
        if (this.isBlocked({ x: nx, y: ny }, obstacles)) continue;

        // 计算代价
        let g = current.g + gridSize;
        
        // 转弯惩罚
        if (current.direction && current.direction !== dir) {
          g += this.config.turnPenalty;
        }

        const existingNode = openSet.find(n => n.x === nx && n.y === ny);
        if (existingNode) {
          if (g < existingNode.g) {
            existingNode.g = g;
            existingNode.f = g + existingNode.h;
            existingNode.parent = current;
            existingNode.direction = dir;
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

    // 如果找不到路径，返回L形路径（保证正交）
    const midPoint: Point = { x: end.x, y: start.y };
    return [start, midPoint, end];
  }

  private snapToGrid(point: Point): Point {
    const { gridSize } = this.config;
    return {
      x: Math.round(point.x / gridSize) * gridSize,
      y: Math.round(point.y / gridSize) * gridSize
    };
  }

  private heuristic(a: Point, b: Point): number {
    // 曼哈顿距离
    return Math.abs(a.x - b.x) + Math.abs(a.y - b.y);
  }

  private isBlocked(point: Point, obstacles: BoundingBox[]): boolean {
    const padding = this.config.obstaclePadding;
    for (const obs of obstacles) {
      if (point.x >= obs.x - padding && 
          point.x <= obs.x + obs.width + padding &&
          point.y >= obs.y - padding && 
          point.y <= obs.y + obs.height + padding) {
        return true;
      }
    }
    return false;
  }

  private reconstructPath(node: GridNode, start: Point, end: Point): Point[] {
    const path: Point[] = [];
    let current: GridNode | null = node;

    while (current) {
      path.unshift({ x: current.x, y: current.y });
      current = current.parent;
    }

    // 确保起点和终点精确，但保持正交性
    if (path.length > 0) {
      // 起点：如果不在同一行或列，添加中间点
      if (path[0].x !== start.x && path[0].y !== start.y) {
        // 添加一个中间点使路径正交
        path.unshift({ x: start.x, y: path[0].y });
      }
      path[0] = start;
      
      // 终点：如果不在同一行或列，添加中间点
      const lastIdx = path.length - 1;
      if (path[lastIdx].x !== end.x && path[lastIdx].y !== end.y) {
        // 添加一个中间点使路径正交
        path.push({ x: end.x, y: path[lastIdx].y });
      }
      path[path.length - 1] = end;
    }

    // 确保路径是正交的
    return this.ensureOrthogonal(path);
  }

  // 确保路径完全正交
  private ensureOrthogonal(path: Point[]): Point[] {
    if (path.length < 2) return path;
    
    const result: Point[] = [path[0]];
    
    for (let i = 1; i < path.length; i++) {
      const prev = result[result.length - 1];
      const curr = path[i];
      
      // 如果不是正交的，添加中间点
      if (prev.x !== curr.x && prev.y !== curr.y) {
        // 先水平后垂直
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
      if (p1.x !== p2.x && p1.y !== p2.y) {
        return false;
      }
    }
    return true;
  }
}
