// 指令集数据 - MIPS 37条指令
// 学号: 2023212167 | 姓名: 莫仁鹰

import type { Instruction, InstructionFormatDef } from '../types/cpu';

export const INSTRUCTION_FORMATS: Record<'R' | 'I' | 'J', InstructionFormatDef> = {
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
  // ========== R-Type 算术运算 ==========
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
  { name: 'SUBU', format: 'R', opcode: '000000', funct: '100011',
    description: 'rd = rs - rt (无符号减法)',
    example: 'SUBU $3, $1, $2',
    encoding: '000000_00001_00010_00011_00000_100011' },
  { name: 'MULT', format: 'R', opcode: '000000', funct: '011000',
    description: '{HI,LO} = rs * rt (有符号乘法)',
    example: 'MULT $1, $2',
    encoding: '000000_00001_00010_00000_00000_011000' },
  { name: 'MULTU', format: 'R', opcode: '000000', funct: '011001',
    description: '{HI,LO} = rs * rt (无符号乘法)',
    example: 'MULTU $1, $2',
    encoding: '000000_00001_00010_00000_00000_011001' },
  { name: 'DIV', format: 'R', opcode: '000000', funct: '011010',
    description: 'LO = rs / rt, HI = rs % rt (有符号除法)',
    example: 'DIV $1, $2',
    encoding: '000000_00001_00010_00000_00000_011010' },
  { name: 'DIVU', format: 'R', opcode: '000000', funct: '011011',
    description: 'LO = rs / rt, HI = rs % rt (无符号除法)',
    example: 'DIVU $1, $2',
    encoding: '000000_00001_00010_00000_00000_011011' },

  // ========== R-Type 逻辑运算 ==========
  { name: 'AND', format: 'R', opcode: '000000', funct: '100100',
    description: 'rd = rs & rt (按位与)',
    example: 'AND $3, $1, $2',
    encoding: '000000_00001_00010_00011_00000_100100' },
  { name: 'OR', format: 'R', opcode: '000000', funct: '100101',
    description: 'rd = rs | rt (按位或)',
    example: 'OR $3, $1, $2',
    encoding: '000000_00001_00010_00011_00000_100101' },
  { name: 'XOR', format: 'R', opcode: '000000', funct: '100110',
    description: 'rd = rs ^ rt (按位异或)',
    example: 'XOR $3, $1, $2',
    encoding: '000000_00001_00010_00011_00000_100110' },
  { name: 'NOR', format: 'R', opcode: '000000', funct: '100111',
    description: 'rd = ~(rs | rt) (按位或非)',
    example: 'NOR $3, $1, $2',
    encoding: '000000_00001_00010_00011_00000_100111' },

  // ========== R-Type 移位运算 ==========
  { name: 'SLL', format: 'R', opcode: '000000', funct: '000000',
    description: 'rd = rt << shamt (逻辑左移)',
    example: 'SLL $3, $2, 4',
    encoding: '000000_00000_00010_00011_00100_000000' },
  { name: 'SRL', format: 'R', opcode: '000000', funct: '000010',
    description: 'rd = rt >> shamt (逻辑右移)',
    example: 'SRL $3, $2, 4',
    encoding: '000000_00000_00010_00011_00100_000010' },
  { name: 'SRA', format: 'R', opcode: '000000', funct: '000011',
    description: 'rd = rt >>> shamt (算术右移)',
    example: 'SRA $3, $2, 4',
    encoding: '000000_00000_00010_00011_00100_000011' },
  { name: 'SLLV', format: 'R', opcode: '000000', funct: '000100',
    description: 'rd = rt << rs[4:0] (变量逻辑左移)',
    example: 'SLLV $3, $2, $1',
    encoding: '000000_00001_00010_00011_00000_000100' },
  { name: 'SRLV', format: 'R', opcode: '000000', funct: '000110',
    description: 'rd = rt >> rs[4:0] (变量逻辑右移)',
    example: 'SRLV $3, $2, $1',
    encoding: '000000_00001_00010_00011_00000_000110' },
  { name: 'SRAV', format: 'R', opcode: '000000', funct: '000111',
    description: 'rd = rt >>> rs[4:0] (变量算术右移)',
    example: 'SRAV $3, $2, $1',
    encoding: '000000_00001_00010_00011_00000_000111' },

  // ========== R-Type 比较运算 ==========
  { name: 'SLT', format: 'R', opcode: '000000', funct: '101010',
    description: 'rd = (rs < rt) ? 1 : 0 (有符号比较)',
    example: 'SLT $3, $1, $2',
    encoding: '000000_00001_00010_00011_00000_101010' },
  { name: 'SLTU', format: 'R', opcode: '000000', funct: '101011',
    description: 'rd = (rs < rt) ? 1 : 0 (无符号比较)',
    example: 'SLTU $3, $1, $2',
    encoding: '000000_00001_00010_00011_00000_101011' },

  // ========== R-Type 特殊指令 ==========
  { name: 'JR', format: 'R', opcode: '000000', funct: '001000',
    description: 'PC = rs (跳转到寄存器地址)',
    example: 'JR $31',
    encoding: '000000_11111_00000_00000_00000_001000' },
  { name: 'MFHI', format: 'R', opcode: '000000', funct: '010000',
    description: 'rd = HI (读取HI寄存器)',
    example: 'MFHI $3',
    encoding: '000000_00000_00000_00011_00000_010000' },
  { name: 'MFLO', format: 'R', opcode: '000000', funct: '010010',
    description: 'rd = LO (读取LO寄存器)',
    example: 'MFLO $3',
    encoding: '000000_00000_00000_00011_00000_010010' },

  // ========== I-Type 算术运算 ==========
  { name: 'ADDI', format: 'I', opcode: '001000',
    description: 'rt = rs + sign_ext(imm) (有符号立即数加法)',
    example: 'ADDI $2, $1, 100',
    encoding: '001000_00001_00010_0000000001100100' },
  { name: 'ADDIU', format: 'I', opcode: '001001',
    description: 'rt = rs + sign_ext(imm) (无符号立即数加法)',
    example: 'ADDIU $2, $1, 100',
    encoding: '001001_00001_00010_0000000001100100' },

  // ========== I-Type 逻辑运算 ==========
  { name: 'ANDI', format: 'I', opcode: '001100',
    description: 'rt = rs & zero_ext(imm) (立即数按位与)',
    example: 'ANDI $2, $1, 0xFF',
    encoding: '001100_00001_00010_0000000011111111' },
  { name: 'ORI', format: 'I', opcode: '001101',
    description: 'rt = rs | zero_ext(imm) (立即数按位或)',
    example: 'ORI $2, $1, 0xFF',
    encoding: '001101_00001_00010_0000000011111111' },
  { name: 'XORI', format: 'I', opcode: '001110',
    description: 'rt = rs ^ zero_ext(imm) (立即数按位异或)',
    example: 'XORI $2, $1, 0xFF',
    encoding: '001110_00001_00010_0000000011111111' },

  // ========== I-Type 比较运算 ==========
  { name: 'SLTI', format: 'I', opcode: '001010',
    description: 'rt = (rs < sign_ext(imm)) ? 1 : 0 (有符号立即数比较)',
    example: 'SLTI $2, $1, 100',
    encoding: '001010_00001_00010_0000000001100100' },
  { name: 'SLTIU', format: 'I', opcode: '001011',
    description: 'rt = (rs < sign_ext(imm)) ? 1 : 0 (无符号立即数比较)',
    example: 'SLTIU $2, $1, 100',
    encoding: '001011_00001_00010_0000000001100100' },

  // ========== I-Type 访存指令 ==========
  { name: 'LW', format: 'I', opcode: '100011',
    description: 'rt = Memory[rs + sign_ext(offset)] (加载字)',
    example: 'LW $2, 4($1)',
    encoding: '100011_00001_00010_0000000000000100' },
  { name: 'SW', format: 'I', opcode: '101011',
    description: 'Memory[rs + sign_ext(offset)] = rt (存储字)',
    example: 'SW $2, 4($1)',
    encoding: '101011_00001_00010_0000000000000100' },

  // ========== I-Type 分支指令 ==========
  { name: 'BEQ', format: 'I', opcode: '000100',
    description: 'if (rs == rt) PC += offset*4 (相等则分支)',
    example: 'BEQ $1, $2, label',
    encoding: '000100_00001_00010_0000000000001000' },
  { name: 'BNE', format: 'I', opcode: '000101',
    description: 'if (rs != rt) PC += offset*4 (不等则分支)',
    example: 'BNE $1, $2, label',
    encoding: '000101_00001_00010_0000000000001000' },

  // ========== I-Type 特殊指令 ==========
  { name: 'LUI', format: 'I', opcode: '001111',
    description: 'rt = imm << 16 (加载高位立即数)',
    example: 'LUI $2, 0x1234',
    encoding: '001111_00000_00010_0001001000110100' },

  // ========== J-Type 跳转指令 ==========
  { name: 'J', format: 'J', opcode: '000010',
    description: 'PC = {PC[31:28], target, 00} (无条件跳转)',
    example: 'J label',
    encoding: '000010_00000000000000000000001000' },
  { name: 'JAL', format: 'J', opcode: '000011',
    description: '$ra = PC+4; PC = {PC[31:28], target, 00} (跳转并链接)',
    example: 'JAL function',
    encoding: '000011_00000000000000000000001000' }
];

export const INSTRUCTION_CATEGORIES = {
  arithmetic: {
    name: '算术运算',
    nameEN: 'Arithmetic',
    instructions: ['ADD', 'ADDU', 'SUB', 'SUBU', 'ADDI', 'ADDIU', 'MULT', 'MULTU', 'DIV', 'DIVU']
  },
  logical: {
    name: '逻辑运算',
    nameEN: 'Logical',
    instructions: ['AND', 'OR', 'XOR', 'NOR', 'ANDI', 'ORI', 'XORI']
  },
  shift: {
    name: '移位运算',
    nameEN: 'Shift',
    instructions: ['SLL', 'SRL', 'SRA', 'SLLV', 'SRLV', 'SRAV']
  },
  compare: {
    name: '比较运算',
    nameEN: 'Compare',
    instructions: ['SLT', 'SLTU', 'SLTI', 'SLTIU']
  },
  memory: {
    name: '访存指令',
    nameEN: 'Memory',
    instructions: ['LW', 'SW']
  },
  branch: {
    name: '分支跳转',
    nameEN: 'Branch/Jump',
    instructions: ['BEQ', 'BNE', 'J', 'JAL', 'JR']
  },
  special: {
    name: '特殊指令',
    nameEN: 'Special',
    instructions: ['LUI', 'MFHI', 'MFLO']
  }
};
