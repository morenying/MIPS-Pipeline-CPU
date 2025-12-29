// CPU架构数据 - MIPS 5级流水线
// 学号: 2023212167 | 姓名: 莫仁鹰

import type { CPUComponent, PipelineStage } from '../types/cpu';

export const CPU_ARCHITECTURE = {
  dataWidth: 32,
  addressWidth: 32,
  registerCount: 32,
  instructionMemorySize: 1024,
  dataMemorySize: 1024,
  bhtSize: 64,
  bhtStateWidth: 2,
  stages: ['IF', 'ID', 'EX', 'MEM', 'WB'] as const,
  pipelineRegisters: [
    { id: 'if-id', name: 'IF/ID', between: ['IF', 'ID'] },
    { id: 'id-ex', name: 'ID/EX', between: ['ID', 'EX'] },
    { id: 'ex-mem', name: 'EX/MEM', between: ['EX', 'MEM'] },
    { id: 'mem-wb', name: 'MEM/WB', between: ['MEM', 'WB'] }
  ]
};

export const COMPONENTS: CPUComponent[] = [
  // ========== IF Stage ==========
  {
    id: 'pc',
    name: 'PC',
    nameCN: '程序计数器',
    type: 'pc',
    stage: 'IF',
    position: { x: 0, y: 0 },
    size: { width: 60, height: 50 },
    description: '程序计数器，存储当前指令地址。复位值为0x00000000，每个时钟周期更新（除非停顿）',
    signals: [
      { name: 'pc_out', width: 32, direction: 'output', description: '当前PC值' },
      { name: 'next_pc', width: 32, direction: 'input', description: '下一PC值' },
      { name: 'stall', width: 1, direction: 'input', description: '停顿信号' }
    ]
  },
  {
    id: 'pc-adder',
    name: 'PC+4',
    nameCN: 'PC加法器',
    type: 'adder',
    stage: 'IF',
    position: { x: 0, y: 0 },
    size: { width: 50, height: 45 },
    description: '计算顺序执行的下一条指令地址，PC值加4',
    signals: [
      { name: 'pc', width: 32, direction: 'input', description: 'PC输入' },
      { name: 'pc_plus4', width: 32, direction: 'output', description: 'PC+4输出' }
    ]
  },
  {
    id: 'imem',
    name: 'IMEM',
    nameCN: '指令存储器',
    type: 'memory',
    stage: 'IF',
    position: { x: 0, y: 0 },
    size: { width: 80, height: 100 },
    description: '存储程序指令的只读存储器。容量1024字（4KB），根据PC地址输出32位指令',
    signals: [
      { name: 'addr', width: 32, direction: 'input', description: '指令地址' },
      { name: 'instruction', width: 32, direction: 'output', description: '32位指令' }
    ]
  },
  {
    id: 'pc-mux',
    name: 'PC MUX',
    nameCN: 'PC选择器',
    type: 'mux',
    stage: 'IF',
    position: { x: 0, y: 0 },
    size: { width: 40, height: 60 },
    description: '选择下一PC值：PC+4、分支目标或跳转目标',
    signals: [
      { name: 'pc_plus4', width: 32, direction: 'input', description: 'PC+4' },
      { name: 'branch_target', width: 32, direction: 'input', description: '分支目标' },
      { name: 'jump_target', width: 32, direction: 'input', description: '跳转目标' },
      { name: 'sel', width: 2, direction: 'input', description: '选择信号' },
      { name: 'next_pc', width: 32, direction: 'output', description: '下一PC' }
    ]
  },
  {
    id: 'branch-predictor',
    name: 'BHT',
    nameCN: '分支预测器',
    type: 'predictor',
    stage: 'IF',
    position: { x: 0, y: 0 },
    size: { width: 70, height: 55 },
    description: '2位饱和计数器分支预测器，64条目BHT。状态：SNT(00)→WNT(01)→WT(10)→ST(11)',
    signals: [
      { name: 'pred_pc', width: 32, direction: 'input', description: '预测用PC' },
      { name: 'pred_taken', width: 1, direction: 'output', description: '预测结果' },
      { name: 'update_en', width: 1, direction: 'input', description: '更新使能' },
      { name: 'actual_taken', width: 1, direction: 'input', description: '实际结果' }
    ]
  },

  // ========== ID Stage ==========
  {
    id: 'control-unit',
    name: 'Control',
    nameCN: '主控制单元',
    type: 'control',
    stage: 'ID',
    position: { x: 0, y: 0 },
    size: { width: 90, height: 70 },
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
  {
    id: 'register-file',
    name: 'Registers',
    nameCN: '寄存器堆',
    type: 'register-file',
    stage: 'ID',
    position: { x: 0, y: 0 },
    size: { width: 100, height: 110 },
    description: '32个32位通用寄存器。$0恒为0，支持同时读两个寄存器、写一个寄存器',
    signals: [
      { name: 'rs', width: 5, direction: 'input', description: '读寄存器1地址' },
      { name: 'rt', width: 5, direction: 'input', description: '读寄存器2地址' },
      { name: 'rd', width: 5, direction: 'input', description: '写寄存器地址' },
      { name: 'write_data', width: 32, direction: 'input', description: '写入数据' },
      { name: 'reg_write', width: 1, direction: 'input', description: '写使能' },
      { name: 'read_data1', width: 32, direction: 'output', description: '读数据1' },
      { name: 'read_data2', width: 32, direction: 'output', description: '读数据2' }
    ]
  },
  {
    id: 'sign-extend',
    name: 'Sign Ext',
    nameCN: '符号扩展',
    type: 'sign-extend',
    stage: 'ID',
    position: { x: 0, y: 0 },
    size: { width: 70, height: 40 },
    description: '将16位立即数符号扩展为32位',
    signals: [
      { name: 'imm16', width: 16, direction: 'input', description: '16位立即数' },
      { name: 'imm32', width: 32, direction: 'output', description: '32位扩展结果' }
    ]
  },
  {
    id: 'hazard-unit',
    name: 'Hazard',
    nameCN: '冒险检测',
    type: 'hazard',
    stage: 'ID',
    position: { x: 0, y: 0 },
    size: { width: 80, height: 55 },
    description: '检测数据冒险和控制冒险，生成停顿和冲刷信号',
    signals: [
      { name: 'if_id_rs', width: 5, direction: 'input', description: 'IF/ID.rs' },
      { name: 'if_id_rt', width: 5, direction: 'input', description: 'IF/ID.rt' },
      { name: 'id_ex_rt', width: 5, direction: 'input', description: 'ID/EX.rt' },
      { name: 'id_ex_mem_read', width: 1, direction: 'input', description: 'ID/EX.MemRead' },
      { name: 'stall', width: 1, direction: 'output', description: '停顿信号' },
      { name: 'flush', width: 1, direction: 'output', description: '冲刷信号' }
    ]
  },
  {
    id: 'branch-comp',
    name: 'Compare',
    nameCN: '分支比较器',
    type: 'comparator',
    stage: 'ID',
    position: { x: 0, y: 0 },
    size: { width: 60, height: 45 },
    description: '比较两个寄存器值，判断分支条件是否成立',
    signals: [
      { name: 'data1', width: 32, direction: 'input', description: '操作数1' },
      { name: 'data2', width: 32, direction: 'input', description: '操作数2' },
      { name: 'equal', width: 1, direction: 'output', description: '相等标志' }
    ]
  },
  {
    id: 'branch-adder',
    name: 'Branch+',
    nameCN: '分支地址计算',
    type: 'adder',
    stage: 'ID',
    position: { x: 0, y: 0 },
    size: { width: 55, height: 45 },
    description: '计算分支目标地址：PC+4 + (offset << 2)',
    signals: [
      { name: 'pc_plus4', width: 32, direction: 'input', description: 'PC+4' },
      { name: 'offset', width: 32, direction: 'input', description: '偏移量' },
      { name: 'target', width: 32, direction: 'output', description: '分支目标' }
    ]
  },

  // ========== EX Stage ==========
  {
    id: 'alu',
    name: 'ALU',
    nameCN: '算术逻辑单元',
    type: 'alu',
    stage: 'EX',
    position: { x: 0, y: 0 },
    size: { width: 80, height: 100 },
    description: '执行算术和逻辑运算：加减乘除、与或非异或、移位、比较等',
    signals: [
      { name: 'operand_a', width: 32, direction: 'input', description: '操作数A' },
      { name: 'operand_b', width: 32, direction: 'input', description: '操作数B' },
      { name: 'alu_ctrl', width: 4, direction: 'input', description: 'ALU控制' },
      { name: 'result', width: 32, direction: 'output', description: '运算结果' },
      { name: 'zero', width: 1, direction: 'output', description: '零标志' }
    ]
  },
  {
    id: 'alu-control',
    name: 'ALU Ctrl',
    nameCN: 'ALU控制器',
    type: 'control',
    stage: 'EX',
    position: { x: 0, y: 0 },
    size: { width: 70, height: 45 },
    description: '根据ALUOp和funct字段生成ALU控制信号',
    signals: [
      { name: 'alu_op', width: 2, direction: 'input', description: 'ALU操作类型' },
      { name: 'funct', width: 6, direction: 'input', description: '功能码' },
      { name: 'alu_ctrl', width: 4, direction: 'output', description: 'ALU控制' }
    ]
  },
  {
    id: 'forward-unit',
    name: 'Forward',
    nameCN: '前推单元',
    type: 'forward',
    stage: 'EX',
    position: { x: 0, y: 0 },
    size: { width: 80, height: 55 },
    description: '检测数据依赖，选择前推数据源：寄存器值、EX/MEM前推、MEM/WB前推',
    signals: [
      { name: 'id_ex_rs', width: 5, direction: 'input', description: 'ID/EX.rs' },
      { name: 'id_ex_rt', width: 5, direction: 'input', description: 'ID/EX.rt' },
      { name: 'ex_mem_rd', width: 5, direction: 'input', description: 'EX/MEM.rd' },
      { name: 'mem_wb_rd', width: 5, direction: 'input', description: 'MEM/WB.rd' },
      { name: 'ex_mem_reg_write', width: 1, direction: 'input', description: 'EX/MEM.RegWrite' },
      { name: 'mem_wb_reg_write', width: 1, direction: 'input', description: 'MEM/WB.RegWrite' },
      { name: 'forward_a', width: 2, direction: 'output', description: '前推选择A' },
      { name: 'forward_b', width: 2, direction: 'output', description: '前推选择B' }
    ]
  },
  {
    id: 'fwd-mux-a',
    name: 'Fwd A',
    nameCN: '前推MUX A',
    type: 'mux',
    stage: 'EX',
    position: { x: 0, y: 0 },
    size: { width: 40, height: 50 },
    description: '选择ALU操作数A：寄存器值(00)、EX/MEM前推(10)、MEM/WB前推(01)',
    signals: [
      { name: 'reg_data', width: 32, direction: 'input', description: '寄存器值' },
      { name: 'ex_mem_data', width: 32, direction: 'input', description: 'EX/MEM数据' },
      { name: 'mem_wb_data', width: 32, direction: 'input', description: 'MEM/WB数据' },
      { name: 'sel', width: 2, direction: 'input', description: '选择信号' },
      { name: 'out', width: 32, direction: 'output', description: '输出' }
    ]
  },
  {
    id: 'fwd-mux-b',
    name: 'Fwd B',
    nameCN: '前推MUX B',
    type: 'mux',
    stage: 'EX',
    position: { x: 0, y: 0 },
    size: { width: 40, height: 50 },
    description: '选择ALU操作数B：寄存器值(00)、EX/MEM前推(10)、MEM/WB前推(01)',
    signals: [
      { name: 'reg_data', width: 32, direction: 'input', description: '寄存器值' },
      { name: 'ex_mem_data', width: 32, direction: 'input', description: 'EX/MEM数据' },
      { name: 'mem_wb_data', width: 32, direction: 'input', description: 'MEM/WB数据' },
      { name: 'sel', width: 2, direction: 'input', description: '选择信号' },
      { name: 'out', width: 32, direction: 'output', description: '输出' }
    ]
  },
  {
    id: 'alu-src-mux',
    name: 'ALU Src',
    nameCN: 'ALU源选择',
    type: 'mux',
    stage: 'EX',
    position: { x: 0, y: 0 },
    size: { width: 40, height: 50 },
    description: '选择ALU第二操作数：寄存器值或立即数',
    signals: [
      { name: 'reg_data', width: 32, direction: 'input', description: '寄存器值' },
      { name: 'imm', width: 32, direction: 'input', description: '立即数' },
      { name: 'sel', width: 1, direction: 'input', description: 'ALUSrc' },
      { name: 'out', width: 32, direction: 'output', description: '输出' }
    ]
  },
  {
    id: 'reg-dst-mux',
    name: 'Reg Dst',
    nameCN: '目标寄存器选择',
    type: 'mux',
    stage: 'EX',
    position: { x: 0, y: 0 },
    size: { width: 40, height: 45 },
    description: '选择写入目标寄存器：rt(I型)或rd(R型)',
    signals: [
      { name: 'rt', width: 5, direction: 'input', description: 'rt字段' },
      { name: 'rd', width: 5, direction: 'input', description: 'rd字段' },
      { name: 'sel', width: 1, direction: 'input', description: 'RegDst' },
      { name: 'out', width: 5, direction: 'output', description: '目标寄存器' }
    ]
  },

  // ========== MEM Stage ==========
  {
    id: 'dmem',
    name: 'DMEM',
    nameCN: '数据存储器',
    type: 'memory',
    stage: 'MEM',
    position: { x: 0, y: 0 },
    size: { width: 90, height: 110 },
    description: '数据存储器，支持LW/SW指令。容量1024字（4KB）',
    signals: [
      { name: 'addr', width: 32, direction: 'input', description: '访问地址' },
      { name: 'write_data', width: 32, direction: 'input', description: '写入数据' },
      { name: 'mem_read', width: 1, direction: 'input', description: '读使能' },
      { name: 'mem_write', width: 1, direction: 'input', description: '写使能' },
      { name: 'read_data', width: 32, direction: 'output', description: '读出数据' }
    ]
  },

  // ========== WB Stage ==========
  {
    id: 'wb-mux',
    name: 'WB MUX',
    nameCN: '写回选择器',
    type: 'mux',
    stage: 'WB',
    position: { x: 0, y: 0 },
    size: { width: 50, height: 55 },
    description: '选择写回数据：ALU结果或内存读取数据',
    signals: [
      { name: 'alu_result', width: 32, direction: 'input', description: 'ALU结果' },
      { name: 'mem_data', width: 32, direction: 'input', description: '内存数据' },
      { name: 'sel', width: 1, direction: 'input', description: 'MemToReg' },
      { name: 'out', width: 32, direction: 'output', description: '写回数据' }
    ]
  },

  // ========== Pipeline Registers ==========
  {
    id: 'if-id-reg',
    name: 'IF/ID',
    nameCN: 'IF/ID寄存器',
    type: 'pipeline-reg',
    stage: 'IF',
    position: { x: 0, y: 0 },
    size: { width: 30, height: 400 },
    description: 'IF/ID流水线寄存器，保存PC+4和指令',
    signals: [
      { name: 'pc_plus4', width: 32, direction: 'bidirectional', description: 'PC+4' },
      { name: 'instruction', width: 32, direction: 'bidirectional', description: '指令' }
    ]
  },
  {
    id: 'id-ex-reg',
    name: 'ID/EX',
    nameCN: 'ID/EX寄存器',
    type: 'pipeline-reg',
    stage: 'ID',
    position: { x: 0, y: 0 },
    size: { width: 30, height: 400 },
    description: 'ID/EX流水线寄存器，保存控制信号、寄存器数据、立即数等',
    signals: [
      { name: 'read_data1', width: 32, direction: 'bidirectional', description: '读数据1' },
      { name: 'read_data2', width: 32, direction: 'bidirectional', description: '读数据2' },
      { name: 'imm32', width: 32, direction: 'bidirectional', description: '扩展立即数' },
      { name: 'rs', width: 5, direction: 'bidirectional', description: 'rs字段' },
      { name: 'rt', width: 5, direction: 'bidirectional', description: 'rt字段' },
      { name: 'rd', width: 5, direction: 'bidirectional', description: 'rd字段' },
      { name: 'ctrl_signals', width: 9, direction: 'bidirectional', description: '控制信号' }
    ]
  },
  {
    id: 'ex-mem-reg',
    name: 'EX/MEM',
    nameCN: 'EX/MEM寄存器',
    type: 'pipeline-reg',
    stage: 'EX',
    position: { x: 0, y: 0 },
    size: { width: 30, height: 400 },
    description: 'EX/MEM流水线寄存器，保存ALU结果、写数据、目标寄存器等',
    signals: [
      { name: 'alu_result', width: 32, direction: 'bidirectional', description: 'ALU结果' },
      { name: 'write_data', width: 32, direction: 'bidirectional', description: '写数据' },
      { name: 'write_reg', width: 5, direction: 'bidirectional', description: '目标寄存器' },
      { name: 'ctrl_signals', width: 5, direction: 'bidirectional', description: '控制信号' }
    ]
  },
  {
    id: 'mem-wb-reg',
    name: 'MEM/WB',
    nameCN: 'MEM/WB寄存器',
    type: 'pipeline-reg',
    stage: 'MEM',
    position: { x: 0, y: 0 },
    size: { width: 30, height: 400 },
    description: 'MEM/WB流水线寄存器，保存ALU结果、内存数据、目标寄存器等',
    signals: [
      { name: 'alu_result', width: 32, direction: 'bidirectional', description: 'ALU结果' },
      { name: 'mem_data', width: 32, direction: 'bidirectional', description: '内存数据' },
      { name: 'write_reg', width: 5, direction: 'bidirectional', description: '目标寄存器' },
      { name: 'ctrl_signals', width: 2, direction: 'bidirectional', description: '控制信号' }
    ]
  }
];

export const STAGE_INFO: Record<PipelineStage, { label: string; labelCN: string; description: string }> = {
  IF: { label: 'IF', labelCN: '取指', description: '从指令存储器取出指令，更新PC' },
  ID: { label: 'ID', labelCN: '译码', description: '解码指令，读取寄存器，生成控制信号' },
  EX: { label: 'EX', labelCN: '执行', description: '执行ALU运算，计算地址' },
  MEM: { label: 'MEM', labelCN: '访存', description: '访问数据存储器（LW/SW）' },
  WB: { label: 'WB', labelCN: '写回', description: '将结果写回寄存器堆' }
};
