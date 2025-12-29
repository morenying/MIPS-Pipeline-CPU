// CPU数据类型定义 - MIPS 5级流水线CPU数据通路可视化
// 学号: 2023212167 | 姓名: 莫仁鹰

export interface Point {
  x: number;
  y: number;
}

export interface BoundingBox {
  x: number;
  y: number;
  width: number;
  height: number;
}

export type ComponentType = 
  | 'pc' | 'memory' | 'register-file' | 'alu' 
  | 'control' | 'mux' | 'pipeline-reg' | 'adder'
  | 'hazard' | 'forward' | 'predictor' | 'extend'
  | 'comparator' | 'shift' | 'sign-extend';

export type PipelineStage = 'IF' | 'ID' | 'EX' | 'MEM' | 'WB';

export interface Signal {
  name: string;
  width: number;
  direction: 'input' | 'output' | 'bidirectional';
  description: string;
}

export interface CPUComponent {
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

export type ConnectionType = 'data' | 'control' | 'forward' | 'writeback';

export interface Connection {
  id: string;
  from: { componentId: string; port: string };
  to: { componentId: string; port: string };
  type: ConnectionType;
  signalName: string;
  bitWidth: number;
  description?: string;  // 连线功能描述
  path: Point[];
}

export type InstructionFormat = 'R' | 'I' | 'J';

export interface Instruction {
  name: string;
  format: InstructionFormat;
  opcode: string;
  funct?: string;
  description: string;
  example: string;
  encoding: string;
}

export interface InstructionField {
  name: string;
  bits: string;
  width: number;
  description: string;
}

export interface InstructionFormatDef {
  name: string;
  nameCN: string;
  fields: InstructionField[];
}

export interface ControlSignalRow {
  instruction: string;
  regWrite: 0 | 1;
  regDst: 0 | 1 | 'X';
  aluSrc: 0 | 1 | 'X';
  aluOp: string;
  memRead: 0 | 1;
  memWrite: 0 | 1;
  memToReg: 0 | 1 | 'X';
  branch: 0 | 1;
  jump: 0 | 1;
}
