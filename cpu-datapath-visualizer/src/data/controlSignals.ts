// 控制信号数据
// 学号: 2023212167 | 姓名: 莫仁鹰

import type { ControlSignalRow } from '../types/cpu';

export const CONTROL_SIGNAL_TABLE: ControlSignalRow[] = [
  { instruction: 'R-type', regWrite: 1, regDst: 1, aluSrc: 0, aluOp: '10',
    memRead: 0, memWrite: 0, memToReg: 0, branch: 0, jump: 0 },
  { instruction: 'ADDI', regWrite: 1, regDst: 0, aluSrc: 1, aluOp: '00',
    memRead: 0, memWrite: 0, memToReg: 0, branch: 0, jump: 0 },
  { instruction: 'ADDIU', regWrite: 1, regDst: 0, aluSrc: 1, aluOp: '00',
    memRead: 0, memWrite: 0, memToReg: 0, branch: 0, jump: 0 },
  { instruction: 'ANDI', regWrite: 1, regDst: 0, aluSrc: 1, aluOp: '11',
    memRead: 0, memWrite: 0, memToReg: 0, branch: 0, jump: 0 },
  { instruction: 'ORI', regWrite: 1, regDst: 0, aluSrc: 1, aluOp: '11',
    memRead: 0, memWrite: 0, memToReg: 0, branch: 0, jump: 0 },
  { instruction: 'XORI', regWrite: 1, regDst: 0, aluSrc: 1, aluOp: '11',
    memRead: 0, memWrite: 0, memToReg: 0, branch: 0, jump: 0 },
  { instruction: 'SLTI', regWrite: 1, regDst: 0, aluSrc: 1, aluOp: '11',
    memRead: 0, memWrite: 0, memToReg: 0, branch: 0, jump: 0 },
  { instruction: 'SLTIU', regWrite: 1, regDst: 0, aluSrc: 1, aluOp: '11',
    memRead: 0, memWrite: 0, memToReg: 0, branch: 0, jump: 0 },
  { instruction: 'LUI', regWrite: 1, regDst: 0, aluSrc: 1, aluOp: '00',
    memRead: 0, memWrite: 0, memToReg: 0, branch: 0, jump: 0 },
  { instruction: 'LW', regWrite: 1, regDst: 0, aluSrc: 1, aluOp: '00',
    memRead: 1, memWrite: 0, memToReg: 1, branch: 0, jump: 0 },
  { instruction: 'SW', regWrite: 0, regDst: 'X', aluSrc: 1, aluOp: '00',
    memRead: 0, memWrite: 1, memToReg: 'X', branch: 0, jump: 0 },
  { instruction: 'BEQ', regWrite: 0, regDst: 'X', aluSrc: 0, aluOp: '01',
    memRead: 0, memWrite: 0, memToReg: 'X', branch: 1, jump: 0 },
  { instruction: 'BNE', regWrite: 0, regDst: 'X', aluSrc: 0, aluOp: '01',
    memRead: 0, memWrite: 0, memToReg: 'X', branch: 1, jump: 0 },
  { instruction: 'J', regWrite: 0, regDst: 'X', aluSrc: 'X', aluOp: 'XX',
    memRead: 0, memWrite: 0, memToReg: 'X', branch: 0, jump: 1 },
  { instruction: 'JAL', regWrite: 1, regDst: 'X', aluSrc: 'X', aluOp: 'XX',
    memRead: 0, memWrite: 0, memToReg: 'X', branch: 0, jump: 1 },
  { instruction: 'JR', regWrite: 0, regDst: 'X', aluSrc: 'X', aluOp: 'XX',
    memRead: 0, memWrite: 0, memToReg: 'X', branch: 0, jump: 1 }
];

export const HAZARD_TYPES = {
  dataHazard: {
    name: '数据冒险',
    nameEN: 'Data Hazard',
    description: '当一条指令需要使用前面指令的结果，但该结果还没有写回寄存器堆时发生',
    solution: '前推(Forwarding)或停顿(Stall)',
    examples: [
      'ADD $1, $2, $3  # 周期5才写回$1',
      'SUB $4, $1, $5  # 周期3就需要读$1'
    ]
  },
  loadUseHazard: {
    name: 'Load-Use冒险',
    nameEN: 'Load-Use Hazard',
    description: 'LW指令在MEM阶段才能得到数据，如果下一条指令立即使用，前推也来不及',
    solution: '必须停顿1个周期',
    examples: [
      'LW  $1, 0($2)   # MEM阶段才读出$1',
      'ADD $3, $1, $4  # EX阶段就需要$1'
    ]
  },
  controlHazard: {
    name: '控制冒险',
    nameEN: 'Control Hazard',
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
    priority: 1,
    color: '#a78bfa'
  },
  memWbToEx: {
    name: 'MEM/WB → EX',
    description: '从WB阶段前推到EX阶段',
    condition: 'MEM/WB.RegWrite && MEM/WB.Rd != 0 && MEM/WB.Rd == ID/EX.Rs',
    priority: 2,
    color: '#c4b5fd'
  }
};

export const BRANCH_PREDICTOR_STATES = [
  { state: 'SNT', value: '00', name: 'Strongly Not Taken', nameCN: '强不跳转', prediction: false },
  { state: 'WNT', value: '01', name: 'Weakly Not Taken', nameCN: '弱不跳转', prediction: false },
  { state: 'WT', value: '10', name: 'Weakly Taken', nameCN: '弱跳转', prediction: true },
  { state: 'ST', value: '11', name: 'Strongly Taken', nameCN: '强跳转', prediction: true }
];

export const ALU_OPERATIONS = [
  { ctrl: '0000', operation: 'AND', description: '按位与' },
  { ctrl: '0001', operation: 'OR', description: '按位或' },
  { ctrl: '0010', operation: 'ADD', description: '加法' },
  { ctrl: '0110', operation: 'SUB', description: '减法' },
  { ctrl: '0111', operation: 'SLT', description: '小于置位' },
  { ctrl: '1100', operation: 'NOR', description: '按位或非' }
];
