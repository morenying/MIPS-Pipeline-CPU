# Design Document: CPU Datapath Visualizer

## Overview

本设计文档描述了一个专业级的MIPS 5级流水线CPU数据通路可视化前端应用。该应用采用Vue 3 + TypeScript + SVG技术栈，实现正交直角布线、智能布局、交互式信息展示等核心功能。

**项目信息**:
- 学号: 2023212167
- 姓名: 莫仁鹰

## Architecture

### 整体架构图

```mermaid
graph TB
    subgraph "Frontend Application"
        App[App.vue]
        
        subgraph "Core Components"
            DV[DatapathViewer]
            IP[InfoPanel]
            TB[Toolbar]
            MM[Minimap]
        end
        
        subgraph "Rendering Layer"
            SVG[SVG Canvas]
            CMP[ComponentRenderer]
            CON[ConnectionRenderer]
            ANI[AnimationController]
        end
        
        subgraph "Logic Layer"
            LE[LayoutEngine]
            OR[OrthogonalRouter]
            IM[InteractionManager]
            SM[StateManager]
        end
        
        subgraph "Data Layer"
            CD[CPUData]
            IS[InstructionSet]
            CS[ControlSignals]
        end
    end
    
    App --> DV
    App --> IP
    App --> TB
    App --> MM
    
    DV --> SVG
    SVG --> CMP
    SVG --> CON
    SVG --> ANI
    
    CMP --> LE
    CON --> OR
    DV --> IM
    IM --> SM
    
    LE --> CD
    IP --> IS
    IP --> CS
```


### 技术栈选择

| 技术 | 用途 | 理由 |
|------|------|------|
| Vue 3 | 前端框架 | Composition API提供更好的代码组织，响应式系统高效 |
| TypeScript | 类型系统 | 类型安全，IDE支持好，减少运行时错误 |
| SVG | 图形渲染 | 矢量图形，支持缩放，DOM操作方便 |
| Pinia | 状态管理 | Vue 3官方推荐，轻量级，TypeScript友好 |
| Vite | 构建工具 | 快速热更新，原生ESM支持 |

## Components and Interfaces

### 1. 核心组件结构

```typescript
// types/cpu.ts - CPU数据类型定义

interface Point {
  x: number;
  y: number;
}

interface BoundingBox {
  x: number;
  y: number;
  width: number;
  height: number;
}

interface CPUComponent {
  id: string;
  name: string;
  nameCN: string;
  type: ComponentType;
  stage: PipelineStage;
  position: Point;
  size: { width: number; height: number };
  description: string;
  signals: Signal[];
}

type ComponentType = 
  | 'pc' | 'memory' | 'register-file' | 'alu' 
  | 'control' | 'mux' | 'pipeline-reg' | 'adder'
  | 'hazard' | 'forward' | 'predictor' | 'extend';

type PipelineStage = 'IF' | 'ID' | 'EX' | 'MEM' | 'WB';

interface Signal {
  name: string;
  width: number;
  direction: 'input' | 'output' | 'bidirectional';
  description: string;
}

interface Connection {
  id: string;
  from: { componentId: string; port: string };
  to: { componentId: string; port: string };
  type: ConnectionType;
  signalName: string;
  bitWidth: number;
  path: Point[];  // 计算后的路径点
}

type ConnectionType = 'data' | 'control' | 'forward' | 'writeback';
```


### 2. 正交布线引擎 (OrthogonalRouter)

```typescript
// core/OrthogonalRouter.ts

interface RouterConfig {
  gridSize: number;           // 网格大小，默认8px
  minSpacing: number;         // 最小线间距，默认8px
  turnPenalty: number;        // 转弯惩罚系数
  obstaclePadding: number;    // 障碍物边距
}

interface RouteRequest {
  start: Point;
  end: Point;
  startDirection?: Direction;
  endDirection?: Direction;
  obstacles: BoundingBox[];
}

type Direction = 'up' | 'down' | 'left' | 'right';

class OrthogonalRouter {
  private config: RouterConfig;
  private grid: Grid;
  
  constructor(config: Partial<RouterConfig> = {}) {
    this.config = {
      gridSize: 8,
      minSpacing: 8,
      turnPenalty: 10,
      obstaclePadding: 4,
      ...config
    };
  }
  
  /**
   * 计算从起点到终点的正交路径
   * 使用A*算法变体，只允许水平和垂直移动
   */
  calculatePath(request: RouteRequest): Point[] {
    // 1. 构建网格，标记障碍物
    this.buildGrid(request.obstacles);
    
    // 2. A*寻路，只允许正交移动
    const path = this.aStarOrthogonal(
      this.snapToGrid(request.start),
      this.snapToGrid(request.end),
      request.startDirection,
      request.endDirection
    );
    
    // 3. 路径简化，合并共线段
    return this.simplifyPath(path);
  }
  
  /**
   * 批量计算多条路径，考虑线间距
   */
  calculatePaths(requests: RouteRequest[]): Map<string, Point[]> {
    const results = new Map<string, Point[]>();
    const occupiedChannels: Set<string> = new Set();
    
    for (const req of requests) {
      const path = this.calculatePathWithChannels(req, occupiedChannels);
      results.set(req.id, path);
      this.markOccupiedChannels(path, occupiedChannels);
    }
    
    return results;
  }
  
  private aStarOrthogonal(
    start: Point, 
    end: Point,
    startDir?: Direction,
    endDir?: Direction
  ): Point[] {
    // A*算法实现，启发式函数使用曼哈顿距离
    // 只允许上下左右四个方向移动
    // 转弯时增加额外代价以减少转弯次数
  }
  
  private snapToGrid(point: Point): Point {
    const { gridSize } = this.config;
    return {
      x: Math.round(point.x / gridSize) * gridSize,
      y: Math.round(point.y / gridSize) * gridSize
    };
  }
  
  private simplifyPath(path: Point[]): Point[] {
    // 合并共线的连续点，只保留转折点
    if (path.length < 3) return path;
    
    const simplified: Point[] = [path[0]];
    for (let i = 1; i < path.length - 1; i++) {
      const prev = path[i - 1];
      const curr = path[i];
      const next = path[i + 1];
      
      // 如果方向改变，保留该点
      const dx1 = curr.x - prev.x;
      const dy1 = curr.y - prev.y;
      const dx2 = next.x - curr.x;
      const dy2 = next.y - curr.y;
      
      if (dx1 * dy2 !== dx2 * dy1) {
        simplified.push(curr);
      }
    }
    simplified.push(path[path.length - 1]);
    
    return simplified;
  }
}
```


### 3. 布局引擎 (LayoutEngine)

```typescript
// core/LayoutEngine.ts

interface LayoutConfig {
  canvasWidth: number;
  canvasHeight: number;
  stageWidths: Record<PipelineStage, number>;
  componentMargin: number;      // 器件间最小间距
  pipelineRegWidth: number;     // 流水线寄存器宽度
  stagePadding: number;         // 阶段内边距
}

interface StageLayout {
  stage: PipelineStage;
  x: number;
  width: number;
  components: ComponentLayout[];
}

interface ComponentLayout {
  component: CPUComponent;
  position: Point;
  boundingBox: BoundingBox;
}

class LayoutEngine {
  private config: LayoutConfig;
  
  constructor(config: Partial<LayoutConfig> = {}) {
    this.config = {
      canvasWidth: 1800,
      canvasHeight: 900,
      stageWidths: {
        IF: 220,
        ID: 340,
        EX: 360,
        MEM: 260,
        WB: 240
      },
      componentMargin: 20,
      pipelineRegWidth: 30,
      stagePadding: 40,
      ...config
    };
  }
  
  /**
   * 计算所有器件的布局位置
   */
  calculateLayout(components: CPUComponent[]): Map<string, ComponentLayout> {
    const layouts = new Map<string, ComponentLayout>();
    
    // 按阶段分组
    const byStage = this.groupByStage(components);
    
    // 计算每个阶段的起始X坐标
    const stageX = this.calculateStagePositions();
    
    // 为每个阶段内的器件计算位置
    for (const [stage, stageComponents] of byStage) {
      const stageLayout = this.layoutStage(
        stage, 
        stageComponents, 
        stageX.get(stage)!
      );
      
      for (const layout of stageLayout) {
        layouts.set(layout.component.id, layout);
      }
    }
    
    // 验证无重叠
    this.validateNoOverlap(layouts);
    
    return layouts;
  }
  
  /**
   * 验证所有器件不重叠
   */
  private validateNoOverlap(layouts: Map<string, ComponentLayout>): void {
    const boxes = Array.from(layouts.values()).map(l => l.boundingBox);
    
    for (let i = 0; i < boxes.length; i++) {
      for (let j = i + 1; j < boxes.length; j++) {
        if (this.boxesOverlap(boxes[i], boxes[j])) {
          throw new Error(`Components overlap: ${i} and ${j}`);
        }
      }
    }
  }
  
  private boxesOverlap(a: BoundingBox, b: BoundingBox): boolean {
    return !(
      a.x + a.width + this.config.componentMargin <= b.x ||
      b.x + b.width + this.config.componentMargin <= a.x ||
      a.y + a.height + this.config.componentMargin <= b.y ||
      b.y + b.height + this.config.componentMargin <= a.y
    );
  }
  
  /**
   * 计算流水线寄存器位置（垂直对齐）
   */
  calculatePipelineRegisterPositions(): Map<string, Point> {
    const positions = new Map<string, Point>();
    const stageX = this.calculateStagePositions();
    
    const pipelineRegs = ['IF/ID', 'ID/EX', 'EX/MEM', 'MEM/WB'];
    const stageOrder: PipelineStage[] = ['IF', 'ID', 'EX', 'MEM', 'WB'];
    
    for (let i = 0; i < pipelineRegs.length; i++) {
      const leftStage = stageOrder[i];
      const rightStage = stageOrder[i + 1];
      
      const x = stageX.get(leftStage)! + 
                this.config.stageWidths[leftStage] - 
                this.config.pipelineRegWidth / 2;
      
      positions.set(pipelineRegs[i], { x, y: 100 });
    }
    
    return positions;
  }
}
```


### 4. 交互管理器 (InteractionManager)

```typescript
// core/InteractionManager.ts

interface InteractionState {
  hoveredComponent: string | null;
  hoveredConnection: string | null;
  selectedComponent: string | null;
  highlightedStage: PipelineStage | null;
  zoom: number;
  pan: Point;
  animationEnabled: boolean;
  animationSpeed: AnimationSpeed;
}

type AnimationSpeed = 'slow' | 'normal' | 'fast';

interface TooltipData {
  visible: boolean;
  position: Point;
  content: {
    title: string;
    description: string;
    signals?: Signal[];
  };
}

class InteractionManager {
  private state: Ref<InteractionState>;
  private tooltip: Ref<TooltipData>;
  
  constructor() {
    this.state = ref({
      hoveredComponent: null,
      hoveredConnection: null,
      selectedComponent: null,
      highlightedStage: null,
      zoom: 1,
      pan: { x: 0, y: 0 },
      animationEnabled: false,
      animationSpeed: 'normal'
    });
    
    this.tooltip = ref({
      visible: false,
      position: { x: 0, y: 0 },
      content: { title: '', description: '' }
    });
  }
  
  /**
   * 处理鼠标悬停事件
   */
  handleMouseEnter(
    type: 'component' | 'connection',
    id: string,
    event: MouseEvent
  ): void {
    if (type === 'component') {
      this.state.value.hoveredComponent = id;
    } else {
      this.state.value.hoveredConnection = id;
    }
    
    this.showTooltip(type, id, event);
  }
  
  /**
   * 显示Tooltip，确保不超出视口
   */
  private showTooltip(
    type: 'component' | 'connection',
    id: string,
    event: MouseEvent
  ): void {
    const content = this.getTooltipContent(type, id);
    const position = this.calculateTooltipPosition(event);
    
    this.tooltip.value = {
      visible: true,
      position,
      content
    };
  }
  
  /**
   * 计算Tooltip位置，避免超出视口
   */
  private calculateTooltipPosition(event: MouseEvent): Point {
    const tooltipWidth = 320;
    const tooltipHeight = 200;
    const margin = 15;
    
    let x = event.clientX + margin;
    let y = event.clientY + margin;
    
    // 检查右边界
    if (x + tooltipWidth > window.innerWidth) {
      x = event.clientX - tooltipWidth - margin;
    }
    
    // 检查下边界
    if (y + tooltipHeight > window.innerHeight) {
      y = event.clientY - tooltipHeight - margin;
    }
    
    return { x, y };
  }
  
  /**
   * 处理缩放
   */
  handleZoom(delta: number, center: Point): void {
    const oldZoom = this.state.value.zoom;
    const newZoom = Math.max(0.25, Math.min(4, oldZoom * (1 + delta * 0.1)));
    
    // 以鼠标位置为中心缩放
    const scale = newZoom / oldZoom;
    this.state.value.pan = {
      x: center.x - (center.x - this.state.value.pan.x) * scale,
      y: center.y - (center.y - this.state.value.pan.y) * scale
    };
    
    this.state.value.zoom = newZoom;
  }
  
  /**
   * 处理平移
   */
  handlePan(delta: Point): void {
    this.state.value.pan = {
      x: this.state.value.pan.x + delta.x,
      y: this.state.value.pan.y + delta.y
    };
  }
}
```


## Data Models

### CPU架构数据模型

```typescript
// data/cpuData.ts

export const CPU_ARCHITECTURE = {
  dataWidth: 32,
  addressWidth: 32,
  registerCount: 32,
  instructionMemorySize: 1024,  // words
  dataMemorySize: 1024,         // words
  bhtSize: 64,                  // entries
  bhtStateWidth: 2,             // bits
  
  stages: ['IF', 'ID', 'EX', 'MEM', 'WB'] as const,
  
  pipelineRegisters: [
    { id: 'if-id', name: 'IF/ID', between: ['IF', 'ID'] },
    { id: 'id-ex', name: 'ID/EX', between: ['ID', 'EX'] },
    { id: 'ex-mem', name: 'EX/MEM', between: ['EX', 'MEM'] },
    { id: 'mem-wb', name: 'MEM/WB', between: ['MEM', 'WB'] }
  ]
};

export const COMPONENTS: CPUComponent[] = [
  // IF Stage
  {
    id: 'pc',
    name: 'PC',
    nameCN: '程序计数器',
    type: 'pc',
    stage: 'IF',
    position: { x: 0, y: 0 },  // 由LayoutEngine计算
    size: { width: 70, height: 60 },
    description: '程序计数器，存储当前指令地址。复位值为0x00000000，每个时钟周期更新（除非停顿）',
    signals: [
      { name: 'pc', width: 32, direction: 'output', description: '当前PC值' },
      { name: 'next_pc', width: 32, direction: 'input', description: '下一PC值' },
      { name: 'stall', width: 1, direction: 'input', description: '停顿信号' }
    ]
  },
  {
    id: 'pc-adder',
    name: 'PC+4',
    nameCN: 'PC+4加法器',
    type: 'adder',
    stage: 'IF',
    position: { x: 0, y: 0 },
    size: { width: 50, height: 60 },
    description: '计算顺序执行的下一条指令地址，PC值加4',
    signals: [
      { name: 'pc', width: 32, direction: 'input', description: 'PC输入' },
      { name: 'pc_plus4', width: 32, direction: 'output', description: 'PC+4输出' }
    ]
  },
  {
    id: 'imem',
    name: 'Instruction Memory',
    nameCN: '指令存储器',
    type: 'memory',
    stage: 'IF',
    position: { x: 0, y: 0 },
    size: { width: 100, height: 120 },
    description: '存储程序指令的只读存储器。容量1024字（4KB），根据PC地址输出32位指令',
    signals: [
      { name: 'addr', width: 32, direction: 'input', description: '指令地址' },
      { name: 'instruction', width: 32, direction: 'output', description: '32位指令' }
    ]
  },
  {
    id: 'branch-predictor',
    name: 'Branch Predictor',
    nameCN: '分支预测器',
    type: 'predictor',
    stage: 'IF',
    position: { x: 0, y: 0 },
    size: { width: 100, height: 70 },
    description: '2位饱和计数器分支预测器，64条目BHT。状态：SNT(00)→WNT(01)→WT(10)→ST(11)',
    signals: [
      { name: 'pred_pc', width: 32, direction: 'input', description: '预测用PC' },
      { name: 'pred_taken', width: 1, direction: 'output', description: '预测结果' },
      { name: 'update_en', width: 1, direction: 'input', description: '更新使能' },
      { name: 'actual_taken', width: 1, direction: 'input', description: '实际结果' }
    ]
  },
  // ID Stage
  {
    id: 'control-unit',
    name: 'Control Unit',
    nameCN: '主控制单元',
    type: 'control',
    stage: 'ID',
    position: { x: 0, y: 0 },
    size: { width: 120, height: 80 },
    description: '根据指令的opcode和funct字段生成所有控制信号',
    signals: [
      { name: 'opcode', width: 6, direction: 'input', description: '操作码' },
      { name: 'funct', width: 6, direction: 'input', description: '功能码' },
      { name: 'reg_write', width: 1, direction: 'output', description: '寄存器写使能' },
      { name: 'reg_dst', width: 1, direction: 'output', description: '目标寄存器选择' },
      { name: 'alu_src', width: 1, direction: 'output', description: 'ALU源选择' },
      { name: 'alu_op', width: 2, direction: 'output', description: 'ALU操作类型' },
      { name: 'mem_read', width: 1, direction: 'output', description: '内存读使能' },
      { name: 'mem_write', width: 1, direction: 'output', description: '内存写使能' },
      { name: 'mem_to_reg', width: 1, direction: 'output', description: '写回数据选择' },
      { name: 'branch', width: 1, direction: 'output', description: '分支指令' },
      { name: 'jump', width: 1, direction: 'output', description: '跳转指令' }
    ]
  },
  // ... 更多组件定义
];
```


### 指令集数据模型

```typescript
// data/instructionSet.ts

export interface Instruction {
  name: string;
  format: 'R' | 'I' | 'J';
  opcode: string;      // 6-bit binary
  funct?: string;      // 6-bit binary (R-type only)
  description: string;
  example: string;
  encoding: string;    // Full 32-bit encoding example
}

export const INSTRUCTION_FORMATS = {
  R: {
    name: 'R-Type',
    nameCN: 'R型指令',
    fields: [
      { name: 'opcode', bits: '31:26', width: 6, description: '操作码 (000000)' },
      { name: 'rs', bits: '25:21', width: 5, description: '源寄存器1' },
      { name: 'rt', bits: '20:16', width: 5, description: '源寄存器2' },
      { name: 'rd', bits: '15:11', width: 5, description: '目标寄存器' },
      { name: 'shamt', bits: '10:6', width: 5, description: '移位量' },
      { name: 'funct', bits: '5:0', width: 6, description: '功能码' }
    ]
  },
  I: {
    name: 'I-Type',
    nameCN: 'I型指令',
    fields: [
      { name: 'opcode', bits: '31:26', width: 6, description: '操作码' },
      { name: 'rs', bits: '25:21', width: 5, description: '源寄存器' },
      { name: 'rt', bits: '20:16', width: 5, description: '目标寄存器' },
      { name: 'immediate', bits: '15:0', width: 16, description: '立即数' }
    ]
  },
  J: {
    name: 'J-Type',
    nameCN: 'J型指令',
    fields: [
      { name: 'opcode', bits: '31:26', width: 6, description: '操作码' },
      { name: 'address', bits: '25:0', width: 26, description: '跳转地址' }
    ]
  }
};

export const INSTRUCTIONS: Instruction[] = [
  // R-Type 算术运算 (23条)
  { name: 'ADD', format: 'R', opcode: '000000', funct: '100000',
    description: 'rd = rs + rt (有符号加法)', 
    example: 'ADD $3, $1, $2',
    encoding: '000000_00001_00010_00011_00000_100000' },
  { name: 'ADDU', format: 'R', opcode: '000000', funct: '100001',
    description: 'rd = rs + rt (无符号加法)',
    example: 'ADDU $3, $1, $2',
    encoding: '000000_00001_00010_00011_00000_100001' },
  { name: 'SUB', format: 'R', opcode: '000000', funct: '100010',
    description: 'rd = rs - rt (有符号减法)',
    example: 'SUB $3, $1, $2',
    encoding: '000000_00001_00010_00011_00000_100010' },
  // ... 更多指令
  
  // I-Type 指令 (12条)
  { name: 'ADDI', format: 'I', opcode: '001000',
    description: 'rt = rs + sign_ext(imm)',
    example: 'ADDI $2, $1, 100',
    encoding: '001000_00001_00010_0000000001100100' },
  { name: 'LW', format: 'I', opcode: '100011',
    description: 'rt = Memory[rs + sign_ext(offset)]',
    example: 'LW $2, 4($1)',
    encoding: '100011_00001_00010_0000000000000100' },
  { name: 'SW', format: 'I', opcode: '101011',
    description: 'Memory[rs + sign_ext(offset)] = rt',
    example: 'SW $2, 4($1)',
    encoding: '101011_00001_00010_0000000000000100' },
  { name: 'BEQ', format: 'I', opcode: '000100',
    description: 'if (rs == rt) PC += offset*4',
    example: 'BEQ $1, $2, label',
    encoding: '000100_00001_00010_0000000000001000' },
  
  // J-Type 指令 (2条)
  { name: 'J', format: 'J', opcode: '000010',
    description: 'PC = {PC[31:28], target, 00}',
    example: 'J label',
    encoding: '000010_00000000000000000000001000' },
  { name: 'JAL', format: 'J', opcode: '000011',
    description: '$ra = PC+4; PC = {PC[31:28], target, 00}',
    example: 'JAL function',
    encoding: '000011_00000000000000000000001000' }
];

export const INSTRUCTION_CATEGORIES = {
  arithmetic: {
    name: '算术运算',
    instructions: ['ADD', 'ADDU', 'SUB', 'SUBU', 'ADDI', 'ADDIU', 'MULT', 'MULTU', 'DIV', 'DIVU']
  },
  logical: {
    name: '逻辑运算',
    instructions: ['AND', 'OR', 'XOR', 'NOR', 'ANDI', 'ORI', 'XORI']
  },
  shift: {
    name: '移位运算',
    instructions: ['SLL', 'SRL', 'SRA', 'SLLV', 'SRLV', 'SRAV']
  },
  compare: {
    name: '比较运算',
    instructions: ['SLT', 'SLTU', 'SLTI', 'SLTIU']
  },
  memory: {
    name: '访存指令',
    instructions: ['LW', 'SW']
  },
  branch: {
    name: '分支跳转',
    instructions: ['BEQ', 'BNE', 'J', 'JAL', 'JR']
  },
  special: {
    name: '特殊指令',
    instructions: ['LUI', 'MFHI', 'MFLO']
  }
};
```


### 控制信号数据模型

```typescript
// data/controlSignals.ts

export interface ControlSignalRow {
  instruction: string;
  regWrite: 0 | 1;
  regDst: 0 | 1 | 'X';
  aluSrc: 0 | 1;
  aluOp: '00' | '01' | '10' | '11';
  memRead: 0 | 1;
  memWrite: 0 | 1;
  memToReg: 0 | 1 | 'X';
  branch: 0 | 1;
  jump: 0 | 1;
}

export const CONTROL_SIGNAL_TABLE: ControlSignalRow[] = [
  { instruction: 'R-type', regWrite: 1, regDst: 1, aluSrc: 0, aluOp: '10',
    memRead: 0, memWrite: 0, memToReg: 0, branch: 0, jump: 0 },
  { instruction: 'ADDI', regWrite: 1, regDst: 0, aluSrc: 1, aluOp: '00',
    memRead: 0, memWrite: 0, memToReg: 0, branch: 0, jump: 0 },
  { instruction: 'LW', regWrite: 1, regDst: 0, aluSrc: 1, aluOp: '00',
    memRead: 1, memWrite: 0, memToReg: 1, branch: 0, jump: 0 },
  { instruction: 'SW', regWrite: 0, regDst: 'X', aluSrc: 1, aluOp: '00',
    memRead: 0, memWrite: 1, memToReg: 'X', branch: 0, jump: 0 },
  { instruction: 'BEQ', regWrite: 0, regDst: 'X', aluSrc: 0, aluOp: '01',
    memRead: 0, memWrite: 0, memToReg: 'X', branch: 1, jump: 0 },
  { instruction: 'J', regWrite: 0, regDst: 'X', aluSrc: 'X', aluOp: 'XX',
    memRead: 0, memWrite: 0, memToReg: 'X', branch: 0, jump: 1 },
  { instruction: 'JAL', regWrite: 1, regDst: 'X', aluSrc: 'X', aluOp: 'XX',
    memRead: 0, memWrite: 0, memToReg: 'X', branch: 0, jump: 1 }
];

export const HAZARD_TYPES = {
  dataHazard: {
    name: '数据冒险',
    description: '当一条指令需要使用前面指令的结果，但该结果还没有写回寄存器堆时发生',
    solution: '前推(Forwarding)或停顿(Stall)',
    examples: [
      'ADD $1, $2, $3  # 周期5才写回$1',
      'SUB $4, $1, $5  # 周期3就需要读$1'
    ]
  },
  loadUseHazard: {
    name: 'Load-Use冒险',
    description: 'LW指令在MEM阶段才能得到数据，如果下一条指令立即使用，前推也来不及',
    solution: '必须停顿1个周期',
    examples: [
      'LW  $1, 0($2)   # MEM阶段才读出$1',
      'ADD $3, $1, $4  # EX阶段就需要$1'
    ]
  },
  controlHazard: {
    name: '控制冒险',
    description: '当遇到分支指令时，CPU不知道下一条该执行哪条指令，直到分支结果确定',
    solution: '分支预测 + 预测错误时冲刷流水线',
    examples: [
      'BEQ $1, $2, target  # 分支指令',
      'ADD $3, $4, $5      # 如果分支跳转，这条不该执行'
    ]
  }
};

export const FORWARDING_PATHS = {
  exMemToEx: {
    name: 'EX/MEM → EX',
    description: '从MEM阶段前推到EX阶段',
    condition: 'EX/MEM.RegWrite && EX/MEM.Rd != 0 && EX/MEM.Rd == ID/EX.Rs',
    priority: 1
  },
  memWbToEx: {
    name: 'MEM/WB → EX',
    description: '从WB阶段前推到EX阶段',
    condition: 'MEM/WB.RegWrite && MEM/WB.Rd != 0 && MEM/WB.Rd == ID/EX.Rs',
    priority: 2
  }
};
```


## Correctness Properties

*A property is a characteristic or behavior that should hold true across all valid executions of a system-essentially, a formal statement about what the system should do. Properties serve as the bridge between human-readable specifications and machine-verifiable correctness guarantees.*

### Property 1: Orthogonal Path Segments

*For any* connection path generated by the OrthogonalRouter, *all* line segments in the path SHALL be either horizontal (same y-coordinate for both endpoints) or vertical (same x-coordinate for both endpoints).

**Validates: Requirements 1.1**

### Property 2: Path Obstacle Avoidance

*For any* connection path and *any* component bounding box in the layout, the path SHALL NOT intersect the interior of the bounding box (paths may touch edges but not cross through).

**Validates: Requirements 1.2**

### Property 3: Parallel Line Spacing

*For any* two parallel line segments in the same routing channel, the perpendicular distance between them SHALL be at least 8 pixels.

**Validates: Requirements 1.3**

### Property 4: Component Non-Overlap

*For any* two distinct components in the layout, their bounding boxes (including 20px margin) SHALL NOT overlap.

**Validates: Requirements 2.1, 2.2**

### Property 5: Pipeline Register Vertical Alignment

*For all* pipeline registers, their x-coordinates SHALL be consistent with their designated stage boundary positions (within 1px tolerance).

**Validates: Requirements 2.3**

### Property 6: Layout Constraint Preservation

*For any* viewport resize event, *all* layout constraints (non-overlap, minimum spacing, stage boundaries) SHALL remain satisfied after recalculation.

**Validates: Requirements 2.4**

### Property 7: Font Scaling Readability

*For any* zoom level between 25% and 400%, the effective font size SHALL remain within readable bounds (minimum 8px, maximum 48px at screen resolution).

**Validates: Requirements 9.4**

### Property 8: Component Color Consistency

*For all* components of the same type, the assigned color scheme SHALL be identical.

**Validates: Requirements 15.3**

## Error Handling

### 错误类型与处理策略

| 错误类型 | 触发条件 | 处理策略 |
|---------|---------|---------|
| LayoutError | 器件无法放置不重叠 | 显示警告，使用备用布局 |
| RoutingError | 无法找到有效路径 | 使用直线连接，标记为警告 |
| ExportError | 导出图片失败 | 显示错误消息，提供重试选项 |
| DataError | CPU数据加载失败 | 显示错误页面，提供刷新选项 |

```typescript
// core/ErrorHandler.ts

class ErrorHandler {
  handleLayoutError(error: LayoutError): void {
    console.error('Layout calculation failed:', error);
    // 使用备用简化布局
    this.applyFallbackLayout();
    // 显示用户提示
    this.showWarning('布局计算遇到问题，已使用简化布局');
  }
  
  handleRoutingError(error: RoutingError): void {
    console.warn('Routing failed for connection:', error.connectionId);
    // 使用直线连接作为后备
    return this.createDirectPath(error.start, error.end);
  }
  
  handleExportError(error: ExportError): void {
    this.showError({
      title: '导出失败',
      message: error.message,
      actions: [
        { label: '重试', handler: () => this.retryExport() },
        { label: '取消', handler: () => this.dismissError() }
      ]
    });
  }
}
```


## Testing Strategy

### 双重测试方法

本项目采用单元测试和属性测试相结合的测试策略：

1. **单元测试**: 验证特定示例、边界情况和错误条件
2. **属性测试**: 验证所有输入的通用属性

### 测试框架选择

- **单元测试**: Vitest (Vue 3生态系统推荐)
- **属性测试**: fast-check (JavaScript/TypeScript属性测试库)
- **组件测试**: @vue/test-utils

### 属性测试配置

```typescript
// tests/properties/router.property.test.ts
import { fc } from 'fast-check';
import { OrthogonalRouter } from '@/core/OrthogonalRouter';

describe('OrthogonalRouter Properties', () => {
  const router = new OrthogonalRouter();
  
  // Feature: cpu-datapath-visualizer, Property 1: Orthogonal Path Segments
  // Validates: Requirements 1.1
  it('should generate only orthogonal path segments', () => {
    fc.assert(
      fc.property(
        fc.record({
          start: fc.record({ x: fc.integer(0, 1000), y: fc.integer(0, 800) }),
          end: fc.record({ x: fc.integer(0, 1000), y: fc.integer(0, 800) })
        }),
        (request) => {
          const path = router.calculatePath({
            start: request.start,
            end: request.end,
            obstacles: []
          });
          
          // 验证所有线段都是水平或垂直的
          for (let i = 0; i < path.length - 1; i++) {
            const p1 = path[i];
            const p2 = path[i + 1];
            const isHorizontal = p1.y === p2.y;
            const isVertical = p1.x === p2.x;
            expect(isHorizontal || isVertical).toBe(true);
          }
        }
      ),
      { numRuns: 100 }
    );
  });
  
  // Feature: cpu-datapath-visualizer, Property 2: Path Obstacle Avoidance
  // Validates: Requirements 1.2
  it('should avoid all obstacles', () => {
    fc.assert(
      fc.property(
        fc.record({
          start: fc.record({ x: fc.integer(0, 100), y: fc.integer(0, 100) }),
          end: fc.record({ x: fc.integer(400, 500), y: fc.integer(400, 500) }),
          obstacles: fc.array(
            fc.record({
              x: fc.integer(150, 350),
              y: fc.integer(150, 350),
              width: fc.integer(50, 100),
              height: fc.integer(50, 100)
            }),
            { minLength: 1, maxLength: 5 }
          )
        }),
        (request) => {
          const path = router.calculatePath(request);
          
          // 验证路径不穿过任何障碍物
          for (const obstacle of request.obstacles) {
            for (let i = 0; i < path.length - 1; i++) {
              const intersects = lineIntersectsBox(
                path[i], path[i + 1], obstacle
              );
              expect(intersects).toBe(false);
            }
          }
        }
      ),
      { numRuns: 100 }
    );
  });
});
```

### 单元测试示例

```typescript
// tests/unit/LayoutEngine.test.ts
import { describe, it, expect } from 'vitest';
import { LayoutEngine } from '@/core/LayoutEngine';
import { COMPONENTS } from '@/data/cpuData';

describe('LayoutEngine', () => {
  const engine = new LayoutEngine();
  
  it('should position all components without overlap', () => {
    const layouts = engine.calculateLayout(COMPONENTS);
    const boxes = Array.from(layouts.values()).map(l => l.boundingBox);
    
    for (let i = 0; i < boxes.length; i++) {
      for (let j = i + 1; j < boxes.length; j++) {
        expect(boxesOverlap(boxes[i], boxes[j])).toBe(false);
      }
    }
  });
  
  it('should align pipeline registers vertically', () => {
    const positions = engine.calculatePipelineRegisterPositions();
    
    // 验证所有流水线寄存器的y坐标一致
    const yValues = Array.from(positions.values()).map(p => p.y);
    expect(new Set(yValues).size).toBe(1);
  });
  
  it('should maintain minimum margin between components', () => {
    const layouts = engine.calculateLayout(COMPONENTS);
    const boxes = Array.from(layouts.values()).map(l => l.boundingBox);
    
    for (let i = 0; i < boxes.length; i++) {
      for (let j = i + 1; j < boxes.length; j++) {
        const distance = calculateMinDistance(boxes[i], boxes[j]);
        expect(distance).toBeGreaterThanOrEqual(20);
      }
    }
  });
});
```

### 组件测试示例

```typescript
// tests/components/Tooltip.test.ts
import { mount } from '@vue/test-utils';
import Tooltip from '@/components/Tooltip.vue';

describe('Tooltip Component', () => {
  it('should display component information on hover', async () => {
    const wrapper = mount(Tooltip, {
      props: {
        visible: true,
        content: {
          title: 'ALU',
          description: '算术逻辑单元',
          signals: [
            { name: 'operand_a', width: 32, direction: 'input' }
          ]
        }
      }
    });
    
    expect(wrapper.text()).toContain('ALU');
    expect(wrapper.text()).toContain('算术逻辑单元');
    expect(wrapper.text()).toContain('operand_a');
    expect(wrapper.text()).toContain('32');
  });
  
  it('should position within viewport bounds', async () => {
    // 测试Tooltip不超出视口边界
  });
});
```


## Visual Design Specifications

### 🌌 绿蓝极光星空银河风格颜色方案

```typescript
// styles/theme.ts

export const THEME = {
  // 星空银河背景色 - 深邃宇宙黑蓝
  background: {
    primary: '#0a0e1a',      // 深空黑蓝
    secondary: '#0d1525',    // 星云暗蓝
    tertiary: '#111d2e',     // 银河深蓝
    gradient: 'linear-gradient(135deg, #0a0e1a 0%, #0d1a2d 25%, #0a1628 50%, #061220 75%, #0a0e1a 100%)'
  },
  
  // 极光文字色 - 冰蓝到翠绿渐变
  text: {
    primary: '#e0f7fa',      // 冰晶白蓝
    secondary: '#80deea',    // 极光青
    accent: '#00e5ff',       // 极光亮蓝
    aurora: '#00ffc8',       // 极光翠绿
    star: '#ffffff'          // 星光白
  },
  
  // 极光星空器件颜色 - 绿蓝极光渐变系
  components: {
    pc: { 
      fill: 'linear-gradient(135deg, #00b4d8, #0096c7)', 
      stroke: '#48cae4',
      glow: '0 0 20px rgba(0, 180, 216, 0.6)'
    },
    memory: { 
      fill: 'linear-gradient(135deg, #0077b6, #023e8a)', 
      stroke: '#00b4d8',
      glow: '0 0 20px rgba(0, 119, 182, 0.6)'
    },
    registerFile: { 
      fill: 'linear-gradient(135deg, #00c896, #00a878)', 
      stroke: '#00ffaa',
      glow: '0 0 20px rgba(0, 200, 150, 0.6)'
    },
    alu: { 
      fill: 'linear-gradient(135deg, #00d9ff, #00b4d8)', 
      stroke: '#7df9ff',
      glow: '0 0 25px rgba(0, 217, 255, 0.7)'
    },
    control: { 
      fill: 'linear-gradient(135deg, #00ffc8, #00d9a0)', 
      stroke: '#7fffd4',
      glow: '0 0 20px rgba(0, 255, 200, 0.6)'
    },
    mux: { 
      fill: 'linear-gradient(135deg, #00e5cc, #00c9b7)', 
      stroke: '#64ffda',
      glow: '0 0 15px rgba(0, 229, 204, 0.5)'
    },
    pipelineReg: { 
      fill: 'linear-gradient(135deg, #0891b2, #0e7490)', 
      stroke: '#22d3ee',
      glow: '0 0 20px rgba(8, 145, 178, 0.6)'
    },
    adder: { 
      fill: 'linear-gradient(135deg, #06b6d4, #0891b2)', 
      stroke: '#67e8f9',
      glow: '0 0 15px rgba(6, 182, 212, 0.5)'
    },
    hazard: { 
      fill: 'linear-gradient(135deg, #f472b6, #ec4899)', 
      stroke: '#f9a8d4',
      glow: '0 0 20px rgba(244, 114, 182, 0.6)'
    },
    forward: { 
      fill: 'linear-gradient(135deg, #a78bfa, #8b5cf6)', 
      stroke: '#c4b5fd',
      glow: '0 0 20px rgba(167, 139, 250, 0.6)'
    },
    predictor: { 
      fill: 'linear-gradient(135deg, #818cf8, #6366f1)', 
      stroke: '#a5b4fc',
      glow: '0 0 20px rgba(129, 140, 248, 0.6)'
    },
    extend: { 
      fill: 'linear-gradient(135deg, #34d399, #10b981)', 
      stroke: '#6ee7b7',
      glow: '0 0 15px rgba(52, 211, 153, 0.5)'
    }
  },
  
  // 极光连线颜色 - 流动的极光
  connections: {
    data: '#00e5ff',         // 极光蓝
    dataMain: '#7df9ff',     // 亮极光蓝
    control: '#00ffc8',      // 极光绿
    forward: '#a78bfa',      // 星云紫
    writeback: '#00ffaa'     // 翠绿极光
  },
  
  // 阶段背景色 - 星云渐变
  stages: {
    IF: 'radial-gradient(ellipse at center, rgba(0, 229, 255, 0.08) 0%, rgba(0, 180, 216, 0.03) 70%, transparent 100%)',
    ID: 'radial-gradient(ellipse at center, rgba(0, 255, 200, 0.08) 0%, rgba(0, 200, 150, 0.03) 70%, transparent 100%)',
    EX: 'radial-gradient(ellipse at center, rgba(0, 217, 255, 0.10) 0%, rgba(0, 180, 216, 0.04) 70%, transparent 100%)',
    MEM: 'radial-gradient(ellipse at center, rgba(0, 119, 182, 0.08) 0%, rgba(2, 62, 138, 0.03) 70%, transparent 100%)',
    WB: 'radial-gradient(ellipse at center, rgba(0, 255, 170, 0.08) 0%, rgba(0, 200, 150, 0.03) 70%, transparent 100%)'
  },
  
  // 星空特效
  effects: {
    starfield: true,                    // 启用星空背景
    aurora: true,                       // 启用极光动画
    nebula: 'rgba(0, 229, 255, 0.03)',  // 星云效果
    glowIntensity: 0.8,                 // 发光强度
    particleCount: 100                  // 星星粒子数量
  }
};
```

### 🌌 SVG极光星空渐变定义

```xml
<defs>
  <!-- 星空背景渐变 -->
  <radialGradient id="starfield-bg" cx="50%" cy="50%" r="70%">
    <stop offset="0%" style="stop-color:#0d1a2d;stop-opacity:1"/>
    <stop offset="50%" style="stop-color:#0a1628;stop-opacity:1"/>
    <stop offset="100%" style="stop-color:#0a0e1a;stop-opacity:1"/>
  </radialGradient>
  
  <!-- 极光绿蓝渐变 - PC寄存器 -->
  <linearGradient id="grad-pc" x1="0%" y1="0%" x2="100%" y2="100%">
    <stop offset="0%" style="stop-color:#00b4d8;stop-opacity:0.9"/>
    <stop offset="100%" style="stop-color:#0096c7;stop-opacity:0.95"/>
  </linearGradient>
  
  <!-- 深海蓝渐变 - 存储器 -->
  <linearGradient id="grad-memory" x1="0%" y1="0%" x2="100%" y2="100%">
    <stop offset="0%" style="stop-color:#0077b6;stop-opacity:0.9"/>
    <stop offset="100%" style="stop-color:#023e8a;stop-opacity:0.95"/>
  </linearGradient>
  
  <!-- 翠绿极光渐变 - 寄存器堆 -->
  <linearGradient id="grad-regfile" x1="0%" y1="0%" x2="100%" y2="100%">
    <stop offset="0%" style="stop-color:#00c896;stop-opacity:0.9"/>
    <stop offset="100%" style="stop-color:#00a878;stop-opacity:0.95"/>
  </linearGradient>
  
  <!-- 冰蓝极光渐变 - ALU -->
  <linearGradient id="grad-alu" x1="0%" y1="0%" x2="100%" y2="100%">
    <stop offset="0%" style="stop-color:#00d9ff;stop-opacity:0.9"/>
    <stop offset="100%" style="stop-color:#00b4d8;stop-opacity:0.95"/>
  </linearGradient>
  
  <!-- 极光绿渐变 - 控制单元 -->
  <linearGradient id="grad-control" x1="0%" y1="0%" x2="100%" y2="100%">
    <stop offset="0%" style="stop-color:#00ffc8;stop-opacity:0.9"/>
    <stop offset="100%" style="stop-color:#00d9a0;stop-opacity:0.95"/>
  </linearGradient>
  
  <!-- 青绿极光渐变 - MUX -->
  <linearGradient id="grad-mux" x1="0%" y1="0%" x2="100%" y2="100%">
    <stop offset="0%" style="stop-color:#00e5cc;stop-opacity:0.85"/>
    <stop offset="100%" style="stop-color:#00c9b7;stop-opacity:0.9"/>
  </linearGradient>
  
  <!-- 深青渐变 - 流水线寄存器 -->
  <linearGradient id="grad-pipe" x1="0%" y1="0%" x2="100%" y2="100%">
    <stop offset="0%" style="stop-color:#0891b2;stop-opacity:0.9"/>
    <stop offset="100%" style="stop-color:#0e7490;stop-opacity:0.95"/>
  </linearGradient>
  
  <!-- 星云紫渐变 - 前推单元 -->
  <linearGradient id="grad-forward" x1="0%" y1="0%" x2="100%" y2="100%">
    <stop offset="0%" style="stop-color:#a78bfa;stop-opacity:0.9"/>
    <stop offset="100%" style="stop-color:#8b5cf6;stop-opacity:0.95"/>
  </linearGradient>
  
  <!-- 粉紫星云渐变 - 冒险检测 -->
  <linearGradient id="grad-hazard" x1="0%" y1="0%" x2="100%" y2="100%">
    <stop offset="0%" style="stop-color:#f472b6;stop-opacity:0.9"/>
    <stop offset="100%" style="stop-color:#ec4899;stop-opacity:0.95"/>
  </linearGradient>
  
  <!-- 极光发光滤镜 -->
  <filter id="aurora-glow" x="-50%" y="-50%" width="200%" height="200%">
    <feGaussianBlur stdDeviation="3" result="blur"/>
    <feComposite in="SourceGraphic" in2="blur" operator="over"/>
  </filter>
  
  <filter id="star-glow" x="-100%" y="-100%" width="300%" height="300%">
    <feGaussianBlur stdDeviation="2" result="blur"/>
    <feMerge>
      <feMergeNode in="blur"/>
      <feMergeNode in="SourceGraphic"/>
    </feMerge>
  </filter>
  
  <!-- 极光蓝箭头 -->
  <marker id="arrow-data" markerWidth="10" markerHeight="7" 
          refX="9" refY="3.5" orient="auto">
    <polygon points="0 0, 10 3.5, 0 7" fill="#00e5ff"/>
  </marker>
  
  <!-- 极光绿箭头 -->
  <marker id="arrow-control" markerWidth="8" markerHeight="6" 
          refX="7" refY="3" orient="auto">
    <polygon points="0 0, 8 3, 0 6" fill="#00ffc8"/>
  </marker>
  
  <!-- 星云紫箭头 -->
  <marker id="arrow-forward" markerWidth="8" markerHeight="6" 
          refX="7" refY="3" orient="auto">
    <polygon points="0 0, 8 3, 0 6" fill="#a78bfa"/>
  </marker>
  
  <!-- 翠绿箭头 -->
  <marker id="arrow-writeback" markerWidth="8" markerHeight="6" 
          refX="7" refY="3" orient="auto">
    <polygon points="0 0, 8 3, 0 6" fill="#00ffaa"/>
  </marker>
</defs>
```

### 🌠 星空背景动画CSS

```css
/* 星空背景 */
.starfield-container {
  position: absolute;
  top: 0;
  left: 0;
  width: 100%;
  height: 100%;
  overflow: hidden;
  background: radial-gradient(ellipse at center, #0d1a2d 0%, #0a1628 50%, #0a0e1a 100%);
}

/* 星星粒子 */
.star {
  position: absolute;
  width: 2px;
  height: 2px;
  background: #ffffff;
  border-radius: 50%;
  animation: twinkle 3s ease-in-out infinite;
}

.star.bright {
  width: 3px;
  height: 3px;
  box-shadow: 0 0 6px 2px rgba(0, 229, 255, 0.8);
}

@keyframes twinkle {
  0%, 100% { opacity: 0.3; transform: scale(1); }
  50% { opacity: 1; transform: scale(1.2); }
}

/* 极光动画 */
.aurora {
  position: absolute;
  width: 200%;
  height: 100%;
  background: linear-gradient(
    180deg,
    transparent 0%,
    rgba(0, 255, 200, 0.03) 20%,
    rgba(0, 229, 255, 0.05) 40%,
    rgba(0, 180, 216, 0.03) 60%,
    transparent 100%
  );
  animation: aurora-wave 8s ease-in-out infinite;
  transform-origin: center top;
}

@keyframes aurora-wave {
  0%, 100% { transform: translateX(-25%) skewX(-5deg); opacity: 0.5; }
  50% { transform: translateX(0%) skewX(5deg); opacity: 0.8; }
}

/* 器件发光效果 */
.component:hover {
  filter: drop-shadow(0 0 15px rgba(0, 229, 255, 0.7));
}

/* 数据线流动动画 - 极光效果 */
@keyframes data-flow-aurora {
  0% { stroke-dashoffset: 20; filter: drop-shadow(0 0 3px rgba(0, 229, 255, 0.8)); }
  50% { filter: drop-shadow(0 0 8px rgba(0, 255, 200, 0.9)); }
  100% { stroke-dashoffset: 0; filter: drop-shadow(0 0 3px rgba(0, 229, 255, 0.8)); }
}

.data-line.animated {
  stroke-dasharray: 10, 5;
  animation: data-flow-aurora 1.5s linear infinite;
}
```

### 布局参数

```typescript
// config/layout.ts

export const LAYOUT_CONFIG = {
  canvas: {
    width: 1800,
    height: 900,
    padding: 40
  },
  
  stages: {
    IF: { width: 220, label: 'IF', labelCN: '取指阶段' },
    ID: { width: 340, label: 'ID', labelCN: '译码阶段' },
    EX: { width: 360, label: 'EX', labelCN: '执行阶段' },
    MEM: { width: 260, label: 'MEM', labelCN: '访存阶段' },
    WB: { width: 240, label: 'WB', labelCN: '写回阶段' }
  },
  
  pipelineRegister: {
    width: 30,
    height: 600,
    cornerRadius: 4
  },
  
  component: {
    minMargin: 20,
    cornerRadius: 8,
    strokeWidth: 2
  },
  
  connection: {
    dataWidth: 2,
    dataMainWidth: 3,
    controlWidth: 1.5,
    forwardWidth: 2,
    gridSize: 8,
    minSpacing: 8
  },
  
  animation: {
    speeds: {
      slow: 2000,
      normal: 1000,
      fast: 500
    },
    dashArray: '10,5'
  },
  
  zoom: {
    min: 0.25,
    max: 4,
    step: 0.1
  }
};
```

## Project Structure

```
cpu-datapath-visualizer/
├── index.html
├── package.json
├── tsconfig.json
├── vite.config.ts
├── src/
│   ├── main.ts
│   ├── App.vue
│   ├── components/
│   │   ├── DatapathViewer.vue      # 主数据通路视图
│   │   ├── InfoPanel.vue           # 信息面板
│   │   ├── Toolbar.vue             # 工具栏
│   │   ├── Minimap.vue             # 小地图
│   │   ├── Tooltip.vue             # 悬浮提示
│   │   ├── StageBackground.vue     # 阶段背景
│   │   ├── ComponentRenderer.vue   # 器件渲染器
│   │   ├── ConnectionRenderer.vue  # 连线渲染器
│   │   └── InstructionPanel.vue    # 指令面板
│   ├── core/
│   │   ├── LayoutEngine.ts         # 布局引擎
│   │   ├── OrthogonalRouter.ts     # 正交布线器
│   │   ├── InteractionManager.ts   # 交互管理器
│   │   ├── AnimationController.ts  # 动画控制器
│   │   └── ExportManager.ts        # 导出管理器
│   ├── data/
│   │   ├── cpuData.ts              # CPU架构数据
│   │   ├── instructionSet.ts       # 指令集数据
│   │   ├── controlSignals.ts       # 控制信号数据
│   │   └── connections.ts          # 连接定义
│   ├── stores/
│   │   └── visualizer.ts           # Pinia状态管理
│   ├── types/
│   │   ├── cpu.ts                  # CPU类型定义
│   │   └── layout.ts               # 布局类型定义
│   ├── styles/
│   │   ├── theme.ts                # 主题配置
│   │   └── global.css              # 全局样式
│   └── utils/
│       ├── geometry.ts             # 几何计算工具
│       └── svg.ts                  # SVG工具函数
└── tests/
    ├── unit/
    │   ├── LayoutEngine.test.ts
    │   └── OrthogonalRouter.test.ts
    ├── properties/
    │   ├── router.property.test.ts
    │   └── layout.property.test.ts
    └── components/
        ├── Tooltip.test.ts
        └── InfoPanel.test.ts
```
