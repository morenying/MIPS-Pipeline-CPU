# Design Document: MIPS 5-Stage Pipeline CPU

## Overview

本设计文档描述了一个基于MIPS架构的5级流水线CPU的详细设计。该CPU采用顺序执行方式，实现经典的IF-ID-EX-MEM-WB流水线架构，支持28条MIPS指令，并具备完整的数据前推、冒险检测和两位饱和计数器分支预测机制。

目标平台：Xilinx Artix-7 FPGA (xc7a35tcsg324-1)
开发工具：Vivado 2025.2
硬件描述语言：Verilog-2001

## Architecture

### 整体架构图

```
┌─────────────────────────────────────────────────────────────────────────────────────────┐
│                              MIPS 5-Stage Pipeline CPU                                   │
├─────────────────────────────────────────────────────────────────────────────────────────┤
│                                                                                          │
│  ┌─────────┐    ┌─────────┐    ┌─────────┐    ┌─────────┐    ┌─────────┐               │
│  │   IF    │───▶│   ID    │───▶│   EX    │───▶│   MEM   │───▶│   WB    │               │
│  │  Stage  │    │  Stage  │    │  Stage  │    │  Stage  │    │  Stage  │               │
│  └────┬────┘    └────┬────┘    └────┬────┘    └────┬────┘    └────┬────┘               │
│       │              │              │              │              │                      │
│  ┌────┴────┐    ┌────┴────┐    ┌────┴────┐    ┌────┴────┐         │                      │
│  │ IF/ID   │    │ ID/EX   │    │ EX/MEM  │    │ MEM/WB  │         │                      │
│  │   Reg   │    │   Reg   │    │   Reg   │    │   Reg   │         │                      │
│  └─────────┘    └─────────┘    └─────────┘    └─────────┘         │                      │
│       ▲              ▲              │              │              │                      │
│       │              │              └──────────────┴──────────────┘                      │
│       │              │                    Forwarding Path                                │
│       │              │                                                                   │
│  ┌────┴──────────────┴────────────────────────────────────────────┐                     │
│  │                    Hazard Detection Unit                        │                     │
│  │              (Stall, Flush, Forwarding Control)                 │                     │
│  └─────────────────────────────────────────────────────────────────┘                     │
│                                                                                          │
│  ┌─────────────────────────────────────────────────────────────────┐                     │
│  │                    Branch Predictor (2-bit BHT)                 │                     │
│  └─────────────────────────────────────────────────────────────────┘                     │
│                                                                                          │
└─────────────────────────────────────────────────────────────────────────────────────────┘
```


### 数据通路详细图

```
                                    ┌──────────────────────────────────────────────────────────────────────────────────────────────────────────────────┐
                                    │                                         FORWARDING UNIT                                                           │
                                    │   ┌─────────────────────────────────────────────────────────────────────────────────────────────────────────┐    │
                                    │   │  ForwardA: EX_MEM.RegWrite & (EX_MEM.Rd == ID_EX.Rs) → 10                                                │    │
                                    │   │            MEM_WB.RegWrite & (MEM_WB.Rd == ID_EX.Rs) → 01                                                │    │
                                    │   │  ForwardB: EX_MEM.RegWrite & (EX_MEM.Rd == ID_EX.Rt) → 10                                                │    │
                                    │   │            MEM_WB.RegWrite & (MEM_WB.Rd == ID_EX.Rt) → 01                                                │    │
                                    │   └─────────────────────────────────────────────────────────────────────────────────────────────────────────┘    │
                                    └──────────────────────────────────────────────────────────────────────────────────────────────────────────────────┘
                                                          │ForwardA                                    │ForwardB
                                                          ▼                                            ▼
┌─────────────────────┐     ┌─────────────────────┐     ┌─────────────────────────────────────────────────────────────────┐     ┌─────────────────────┐     ┌─────────────────────┐
│      IF Stage       │     │      ID Stage       │     │                        EX Stage                                  │     │      MEM Stage      │     │      WB Stage       │
├─────────────────────┤     ├─────────────────────┤     ├─────────────────────────────────────────────────────────────────┤     ├─────────────────────┤     ├─────────────────────┤
│                     │     │                     │     │                                                                   │     │                     │     │                     │
│  ┌───────────┐      │     │  ┌───────────┐      │     │  ┌───────────┐                                                   │     │  ┌───────────┐      │     │  ┌───────────┐      │
│  │    PC     │──┐   │     │  │  Control  │      │     │  │  MUX_A    │──┐                                                │     │  │   Data    │      │     │  │   MUX     │      │
│  └───────────┘  │   │     │  │   Unit    │      │     │  │ (Forward) │  │                                                │     │  │  Memory   │      │     │  │ (MemToReg)│      │
│       │         │   │     │  └───────────┘      │     │  └───────────┘  │                                                │     │  └───────────┘      │     │  └───────────┘      │
│       ▼         │   │     │       │             │     │       │         │                                                │     │       │             │     │       │             │
│  ┌───────────┐  │   │     │       ▼             │     │       ▼         │                                                │     │       ▼             │     │       ▼             │
│  │   Inst    │  │   │     │  ┌───────────┐      │     │  ┌───────────┐  │                                                │     │  ┌───────────┐      │     │  ┌───────────┐      │
│  │  Memory   │──┼───┼────▶│  │ Register  │──────┼────▶│  │    ALU    │──┼───────────────────────────────────────────────┼────▶│  │  Read/    │──────┼────▶│  │  Write    │      │
│  └───────────┘  │   │     │  │   File    │      │     │  │           │  │                                                │     │  │  Write    │      │     │  │  Back     │      │
│       │         │   │     │  └───────────┘      │     │  └───────────┘  │                                                │     │  └───────────┘      │     │  └───────────┘      │
│       │         │   │     │       │             │     │       │         │                                                │     │       │             │     │       │             │
│       │         │   │     │       ▼             │     │       ▼         │                                                │     │       │             │     │       │             │
│       │         │   │     │  ┌───────────┐      │     │  ┌───────────┐  │                                                │     │       │             │     │       │             │
│       │         │   │     │  │  Sign     │      │     │  │  MUX_B    │──┘                                                │     │       │             │     │       │             │
│       │         │   │     │  │  Extend   │──────┼────▶│  │ (Forward) │                                                   │     │       │             │     │       │             │
│       │         │   │     │  └───────────┘      │     │  └───────────┘                                                   │     │       │             │     │       │             │
│       │         │   │     │                     │     │                                                                   │     │       │             │     │       │             │
└───────┼─────────┼───┘     └─────────────────────┘     └───────────────────────────────────────────────────────────────────┘     └───────┼─────────────┘     └───────┼─────────────┘
        │         │                   │                                           │                                                       │                           │
        │         │                   │                                           │                                                       │                           │
        │         │              ┌────┴────┐                                 ┌────┴────┐                                            ┌────┴────┐                       │
        │         │              │ IF/ID   │                                 │ ID/EX   │                                            │ EX/MEM  │                       │
        │         │              │   Reg   │                                 │   Reg   │                                            │   Reg   │                       │
        │         │              └─────────┘                                 └─────────┘                                            └─────────┘                       │
        │         │                                                                                                                                                    │
        │         └────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┘
        │                                                                      Write Back Path
        │
        ▼
   ┌─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┐
   │                                                              HAZARD DETECTION UNIT                                                                                   │
   │   Load-Use Hazard: IF ID_EX.MemRead AND ((ID_EX.Rt == IF_ID.Rs) OR (ID_EX.Rt == IF_ID.Rt)) THEN Stall                                                               │
   │   Branch Hazard:   IF Branch_Taken AND Prediction_Wrong THEN Flush IF/ID                                                                                            │
   │   Jump Hazard:     IF Jump THEN Flush IF/ID                                                                                                                          │
   └─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┘
```


## Components and Interfaces

### 1. 顶层模块 (mips_cpu_top)

```verilog
module mips_cpu_top (
    input  wire        clk,           // 系统时钟
    input  wire        rst_n,         // 异步复位（低有效）
    // 调试接口
    output wire [31:0] debug_pc,      // 当前PC值
    output wire [31:0] debug_inst,    // 当前指令
    output wire [31:0] debug_reg_data // 调试寄存器数据
);
```

### 2. IF阶段模块 (if_stage)

```verilog
module if_stage (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        stall,         // 流水线停顿信号
    input  wire        flush,         // 流水线冲刷信号
    input  wire        branch_taken,  // 分支跳转信号
    input  wire [31:0] branch_target, // 分支目标地址
    input  wire        jump,          // 跳转信号
    input  wire [31:0] jump_target,   // 跳转目标地址
    input  wire        pred_taken,    // 分支预测结果
    input  wire [31:0] pred_target,   // 预测目标地址
    output wire [31:0] pc_out,        // 当前PC
    output wire [31:0] pc_plus4,      // PC+4
    output wire [31:0] instruction    // 取出的指令
);
```

### 3. ID阶段模块 (id_stage)

```verilog
module id_stage (
    input  wire        clk,
    input  wire        rst_n,
    input  wire [31:0] instruction,   // 来自IF/ID寄存器的指令
    input  wire [31:0] pc_plus4,      // PC+4
    input  wire [31:0] wb_data,       // 写回数据
    input  wire [4:0]  wb_addr,       // 写回寄存器地址
    input  wire        wb_en,         // 写回使能
    // 前推输入
    input  wire [31:0] ex_forward,    // EX级前推数据
    input  wire [31:0] mem_forward,   // MEM级前推数据
    input  wire [1:0]  forward_a,     // 操作数A前推选择
    input  wire [1:0]  forward_b,     // 操作数B前推选择
    // 输出
    output wire [31:0] read_data1,    // 寄存器读数据1
    output wire [31:0] read_data2,    // 寄存器读数据2
    output wire [31:0] imm_extended,  // 符号扩展后的立即数
    output wire [4:0]  rs,            // 源寄存器1地址
    output wire [4:0]  rt,            // 源寄存器2地址
    output wire [4:0]  rd,            // 目标寄存器地址
    output wire [5:0]  opcode,        // 操作码
    output wire [5:0]  funct,         // 功能码
    output wire [4:0]  shamt,         // 移位量
    // 控制信号
    output wire        reg_write,     // 寄存器写使能
    output wire        mem_to_reg,    // 存储器到寄存器
    output wire        mem_write,     // 存储器写使能
    output wire        mem_read,      // 存储器读使能
    output wire        alu_src,       // ALU源选择
    output wire [3:0]  alu_op,        // ALU操作码
    output wire        reg_dst,       // 目标寄存器选择
    output wire        branch,        // 分支指令
    output wire        jump_inst      // 跳转指令
);
```

### 4. EX阶段模块 (ex_stage)

```verilog
module ex_stage (
    input  wire [31:0] read_data1,    // 操作数1
    input  wire [31:0] read_data2,    // 操作数2
    input  wire [31:0] imm_extended,  // 扩展后立即数
    input  wire [4:0]  shamt,         // 移位量
    input  wire        alu_src,       // ALU源选择
    input  wire [3:0]  alu_op,        // ALU操作码
    input  wire [31:0] pc_plus4,      // PC+4（用于JAL）
    // 前推输入
    input  wire [31:0] ex_mem_data,   // EX/MEM前推数据
    input  wire [31:0] mem_wb_data,   // MEM/WB前推数据
    input  wire [1:0]  forward_a,     // 操作数A前推选择
    input  wire [1:0]  forward_b,     // 操作数B前推选择
    // 输出
    output wire [31:0] alu_result,    // ALU结果
    output wire        zero_flag,     // 零标志
    output wire [31:0] write_data     // 存储器写数据
);
```


### 5. MEM阶段模块 (mem_stage)

```verilog
module mem_stage (
    input  wire        clk,
    input  wire        mem_write,     // 存储器写使能
    input  wire        mem_read,      // 存储器读使能
    input  wire [31:0] alu_result,    // ALU结果（地址）
    input  wire [31:0] write_data,    // 写入数据
    output wire [31:0] read_data      // 读出数据
);
```

### 6. WB阶段模块 (wb_stage)

```verilog
module wb_stage (
    input  wire        mem_to_reg,    // 数据来源选择
    input  wire [31:0] alu_result,    // ALU结果
    input  wire [31:0] mem_data,      // 存储器数据
    output wire [31:0] wb_data        // 写回数据
);
```

### 7. 流水线寄存器

```verilog
// IF/ID 流水线寄存器
module if_id_reg (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        stall,
    input  wire        flush,
    input  wire [31:0] pc_plus4_in,
    input  wire [31:0] instruction_in,
    output reg  [31:0] pc_plus4_out,
    output reg  [31:0] instruction_out
);

// ID/EX 流水线寄存器
module id_ex_reg (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        flush,
    // 数据输入
    input  wire [31:0] pc_plus4_in,
    input  wire [31:0] read_data1_in,
    input  wire [31:0] read_data2_in,
    input  wire [31:0] imm_extended_in,
    input  wire [4:0]  rs_in,
    input  wire [4:0]  rt_in,
    input  wire [4:0]  rd_in,
    input  wire [4:0]  shamt_in,
    // 控制信号输入
    input  wire        reg_write_in,
    input  wire        mem_to_reg_in,
    input  wire        mem_write_in,
    input  wire        mem_read_in,
    input  wire        alu_src_in,
    input  wire [3:0]  alu_op_in,
    input  wire        reg_dst_in,
    // 输出（对应输入）
    output reg  [31:0] pc_plus4_out,
    output reg  [31:0] read_data1_out,
    output reg  [31:0] read_data2_out,
    output reg  [31:0] imm_extended_out,
    output reg  [4:0]  rs_out,
    output reg  [4:0]  rt_out,
    output reg  [4:0]  rd_out,
    output reg  [4:0]  shamt_out,
    output reg         reg_write_out,
    output reg         mem_to_reg_out,
    output reg         mem_write_out,
    output reg         mem_read_out,
    output reg         alu_src_out,
    output reg  [3:0]  alu_op_out,
    output reg         reg_dst_out
);

// EX/MEM 流水线寄存器
module ex_mem_reg (
    input  wire        clk,
    input  wire        rst_n,
    input  wire [31:0] alu_result_in,
    input  wire [31:0] write_data_in,
    input  wire [4:0]  write_reg_in,
    input  wire        reg_write_in,
    input  wire        mem_to_reg_in,
    input  wire        mem_write_in,
    input  wire        mem_read_in,
    output reg  [31:0] alu_result_out,
    output reg  [31:0] write_data_out,
    output reg  [4:0]  write_reg_out,
    output reg         reg_write_out,
    output reg         mem_to_reg_out,
    output reg         mem_write_out,
    output reg         mem_read_out
);

// MEM/WB 流水线寄存器
module mem_wb_reg (
    input  wire        clk,
    input  wire        rst_n,
    input  wire [31:0] alu_result_in,
    input  wire [31:0] mem_data_in,
    input  wire [4:0]  write_reg_in,
    input  wire        reg_write_in,
    input  wire        mem_to_reg_in,
    output reg  [31:0] alu_result_out,
    output reg  [31:0] mem_data_out,
    output reg  [4:0]  write_reg_out,
    output reg         reg_write_out,
    output reg         mem_to_reg_out
);
```


### 8. 冒险检测单元 (hazard_detection_unit)

```verilog
module hazard_detection_unit (
    // ID阶段信息
    input  wire [4:0]  id_rs,
    input  wire [4:0]  id_rt,
    input  wire        id_branch,
    input  wire        id_jump,
    // EX阶段信息
    input  wire [4:0]  ex_rt,
    input  wire        ex_mem_read,
    input  wire [4:0]  ex_write_reg,
    input  wire        ex_reg_write,
    // MEM阶段信息
    input  wire [4:0]  mem_write_reg,
    input  wire        mem_reg_write,
    // 分支预测信息
    input  wire        branch_taken,
    input  wire        pred_taken,
    // 输出控制信号
    output wire        stall_if,      // IF阶段停顿
    output wire        stall_id,      // ID阶段停顿
    output wire        flush_if_id,   // 冲刷IF/ID寄存器
    output wire        flush_id_ex    // 冲刷ID/EX寄存器
);
```

### 9. 前推单元 (forwarding_unit)

```verilog
module forwarding_unit (
    // EX阶段源寄存器
    input  wire [4:0]  ex_rs,
    input  wire [4:0]  ex_rt,
    // MEM阶段写回信息
    input  wire [4:0]  mem_write_reg,
    input  wire        mem_reg_write,
    // WB阶段写回信息
    input  wire [4:0]  wb_write_reg,
    input  wire        wb_reg_write,
    // 前推选择信号
    output wire [1:0]  forward_a,     // 00:寄存器, 01:WB, 10:MEM
    output wire [1:0]  forward_b      // 00:寄存器, 01:WB, 10:MEM
);
```

### 10. 分支预测器 (branch_predictor)

```verilog
module branch_predictor #(
    parameter BHT_SIZE = 64,          // 分支历史表大小
    parameter BHT_BITS = 6            // 索引位数
)(
    input  wire        clk,
    input  wire        rst_n,
    // 预测接口
    input  wire [31:0] pc,            // 当前PC
    output wire        pred_taken,    // 预测结果
    // 更新接口
    input  wire        update_en,     // 更新使能
    input  wire [31:0] update_pc,     // 更新PC
    input  wire        actual_taken   // 实际分支结果
);
```

### 11. ALU模块 (alu)

```verilog
module alu (
    input  wire [31:0] operand_a,     // 操作数A
    input  wire [31:0] operand_b,     // 操作数B
    input  wire [3:0]  alu_ctrl,      // ALU控制信号
    input  wire [4:0]  shamt,         // 移位量
    output wire [31:0] result,        // 运算结果
    output wire        zero,          // 零标志
    output wire        overflow       // 溢出标志
);
```

### 12. 乘除法单元 (mult_div_unit)

```verilog
module mult_div_unit (
    input  wire        clk,
    input  wire        rst_n,
    input  wire [31:0] operand_a,     // 操作数A
    input  wire [31:0] operand_b,     // 操作数B
    input  wire [2:0]  op,            // 操作类型: MULT/MULTU/DIV/DIVU/MFHI/MFLO
    input  wire        start,         // 开始信号
    output wire [31:0] result,        // 结果（MFHI/MFLO）
    output wire        busy,          // 忙信号
    output wire        done           // 完成信号
);
```

### 13. 寄存器堆 (register_file)

```verilog
module register_file (
    input  wire        clk,
    input  wire        rst_n,
    // 读端口1
    input  wire [4:0]  read_addr1,
    output wire [31:0] read_data1,
    // 读端口2
    input  wire [4:0]  read_addr2,
    output wire [31:0] read_data2,
    // 写端口
    input  wire        write_en,
    input  wire [4:0]  write_addr,
    input  wire [31:0] write_data
);
```


### 14. 控制单元 (control_unit)

```verilog
module control_unit (
    input  wire [5:0]  opcode,        // 操作码
    input  wire [5:0]  funct,         // 功能码
    output wire        reg_write,     // 寄存器写使能
    output wire        mem_to_reg,    // 存储器到寄存器
    output wire        mem_write,     // 存储器写使能
    output wire        mem_read,      // 存储器读使能
    output wire        alu_src,       // ALU源选择
    output wire [3:0]  alu_op,        // ALU操作码
    output wire        reg_dst,       // 目标寄存器选择
    output wire        branch,        // 分支指令
    output wire        jump,          // 跳转指令
    output wire        jump_reg,      // 寄存器跳转(JR)
    output wire        link           // 链接指令(JAL)
);
```

### 15. 存储器模块

```verilog
// 指令存储器
module instruction_memory #(
    parameter MEM_SIZE = 1024         // 存储器大小（字）
)(
    input  wire [31:0] addr,
    output wire [31:0] instruction
);

// 数据存储器
module data_memory #(
    parameter MEM_SIZE = 1024         // 存储器大小（字）
)(
    input  wire        clk,
    input  wire        mem_write,
    input  wire        mem_read,
    input  wire [31:0] addr,
    input  wire [31:0] write_data,
    output wire [31:0] read_data
);
```

## Data Models

### 指令格式

```
R-Type: | opcode(6) | rs(5) | rt(5) | rd(5) | shamt(5) | funct(6) |
I-Type: | opcode(6) | rs(5) | rt(5) |        immediate(16)         |
J-Type: | opcode(6) |              address(26)                      |
```

### 指令编码表

| 指令 | 类型 | Opcode | Funct | 描述 |
|------|------|--------|-------|------|
| ADD | R | 000000 | 100000 | rd = rs + rt (有符号) |
| ADDU | R | 000000 | 100001 | rd = rs + rt (无符号) |
| SUB | R | 000000 | 100010 | rd = rs - rt (有符号) |
| SUBU | R | 000000 | 100011 | rd = rs - rt (无符号) |
| AND | R | 000000 | 100100 | rd = rs & rt |
| OR | R | 000000 | 100101 | rd = rs \| rt |
| XOR | R | 000000 | 100110 | rd = rs ^ rt |
| NOR | R | 000000 | 100111 | rd = ~(rs \| rt) |
| SLT | R | 000000 | 101010 | rd = (rs < rt) ? 1 : 0 (有符号) |
| SLTU | R | 000000 | 101011 | rd = (rs < rt) ? 1 : 0 (无符号) |
| SLL | R | 000000 | 000000 | rd = rt << shamt |
| SRL | R | 000000 | 000010 | rd = rt >> shamt (逻辑) |
| SRA | R | 000000 | 000011 | rd = rt >> shamt (算术) |
| SLLV | R | 000000 | 000100 | rd = rt << rs[4:0] |
| SRLV | R | 000000 | 000110 | rd = rt >> rs[4:0] (逻辑) |
| SRAV | R | 000000 | 000111 | rd = rt >> rs[4:0] (算术) |
| JR | R | 000000 | 001000 | PC = rs |
| MULT | R | 000000 | 011000 | HI:LO = rs * rt (有符号) |
| MULTU | R | 000000 | 011001 | HI:LO = rs * rt (无符号) |
| DIV | R | 000000 | 011010 | LO = rs / rt, HI = rs % rt (有符号) |
| DIVU | R | 000000 | 011011 | LO = rs / rt, HI = rs % rt (无符号) |
| MFHI | R | 000000 | 010000 | rd = HI |
| MFLO | R | 000000 | 010010 | rd = LO |
| ADDI | I | 001000 | - | rt = rs + imm (有符号) |
| ADDIU | I | 001001 | - | rt = rs + imm (无符号) |
| ANDI | I | 001100 | - | rt = rs & zero_ext(imm) |
| ORI | I | 001101 | - | rt = rs \| zero_ext(imm) |
| XORI | I | 001110 | - | rt = rs ^ zero_ext(imm) |
| SLTI | I | 001010 | - | rt = (rs < imm) ? 1 : 0 (有符号) |
| SLTIU | I | 001011 | - | rt = (rs < imm) ? 1 : 0 (无符号) |
| LUI | I | 001111 | - | rt = imm << 16 |
| LW | I | 100011 | - | rt = Mem[rs + imm] |
| SW | I | 101011 | - | Mem[rs + imm] = rt |
| BEQ | I | 000100 | - | if (rs == rt) PC = PC + 4 + imm*4 |
| BNE | I | 000101 | - | if (rs != rt) PC = PC + 4 + imm*4 |
| J | J | 000010 | - | PC = {PC[31:28], addr, 2'b00} |
| JAL | J | 000011 | - | $ra = PC + 4; PC = {PC[31:28], addr, 2'b00} |

┌─────────────────────────────────────────────────────────────────────────────┐
│                             R-Type 指令 (Opcode=000000)                     │
├────────┬─────────┬─────────────────────────────────────────────────────────┤
│  ADD   │ 100000  │ rd = rs + rt (有符号)                                    │
│  ADDU  │ 100001  │ rd = rs + rt (无符号)                                    │
│  SUB   │ 100010  │ rd = rs - rt (有符号)                                    │
│  SUBU  │ 100011  │ rd = rs - rt (无符号)                                    │
│  AND   │ 100100  │ rd = rs & rt                                             │
│  OR    │ 100101  │ rd = rs | rt                                             │
│  XOR   │ 100110  │ rd = rs ^ rt                                             │
│  NOR   │ 100111  │ rd = ~(rs | rt)                                          │
│  SLT   │ 101010  │ rd = (rs < rt) ? 1 : 0 (有符号)                          │
│  SLTU  │ 101011  │ rd = (rs < rt) ? 1 : 0 (无符号)                          │
├────────┼─────────┼──────────────────────────────────────────────────────────┤
│  SLL   │ 000000  │ rd = rt << shamt                                         │
│  SRL   │ 000010  │ rd = rt >> shamt (逻辑)                                  │
│  SRA   │ 000011  │ rd = rt >> shamt (算术)                                  │
│  SLLV  │ 000100  │ rd = rt << rs[4:0]                                       │
│  SRLV  │ 000110  │ rd = rt >> rs[4:0] (逻辑)                                │
│  SRAV  │ 000111  │ rd = rt >> rs[4:0] (算术)                                │
├────────┼─────────┼──────────────────────────────────────────────────────────┤
│  JR    │ 001000  │ PC = rs                                                  │
│  MULT  │ 011000  │ HI:LO = rs * rt (有符号)                                 │
│  MULTU │ 011001  │ HI:LO = rs * rt (无符号)                                 │
│  DIV   │ 011010  │ LO = rs / rt, HI = rs % rt (有符号)                      │
│  DIVU  │ 011011  │ LO = rs / rt, HI = rs % rt (无符号)                      │
│  MFHI  │ 010000  │ rd = HI                                                  │
│  MFLO  │ 010010  │ rd = LO                                                  │
└────────┴─────────┴──────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────────────────┐
│                                 I-Type 指令                                 │
├────────┬─────────┬──────────────────────────────────────────────────────────┤
│ ADDI   │ 001000  │ rt = rs + imm (有符号)                                   │
│ ADDIU  │ 001001  │ rt = rs + imm (无符号)                                   │
│ ANDI   │ 001100  │ rt = rs & zero_ext(imm)                                  │
│ ORI    │ 001101  │ rt = rs | zero_ext(imm)                                  │
│ XORI   │ 001110  │ rt = rs ^ zero_ext(imm)                                  │
│ SLTI   │ 001010  │ rt = (rs < imm) ? 1 : 0 (有符号)                         │
│ SLTIU  │ 001011  │ rt = (rs < imm) ? 1 : 0 (无符号)                         │
│ LUI    │ 001111  │ rt = imm << 16                                           │
│ LW     │ 100011  │ rt = Mem[rs + imm]                                       │
│ SW     │ 101011  │ Mem[rs + imm] = rt                                       │
│ BEQ    │ 000100  │ if (rs == rt) PC = PC + 4 + imm*4                        │
│ BNE    │ 000101  │ if (rs != rt) PC = PC + 4 + imm*4                        │
└────────┴─────────┴──────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────────────────┐
│                                 J-Type 指令                                   │
├────────┬─────────┬──────────────────────────────────────────────────────────┤
│ J      │ 000010  │ PC = {PC[31:28], addr, 2'b00}                            │
│ JAL    │ 000011  │ $ra = PC + 4; PC = {PC[31:28], addr, 2'b00}              │
└────────┴─────────┴──────────────────────────────────────────────────────────┘

### ALU控制信号编码

| ALU_OP | 操作 | 描述 |
|--------|------|------|
| 4'b0000 | ADD | 加法 |
| 4'b0001 | SUB | 减法 |
| 4'b0010 | AND | 按位与 |
| 4'b0011 | OR | 按位或 |
| 4'b0100 | XOR | 按位异或 |
| 4'b0101 | NOR | 按位或非 |
| 4'b0110 | SLT | 有符号比较 |
| 4'b0111 | SLTU | 无符号比较 |
| 4'b1000 | SLL | 逻辑左移 |
| 4'b1001 | SRL | 逻辑右移 |
| 4'b1010 | SRA | 算术右移 |
| 4'b1011 | LUI | 高位加载 |
| 4'b1100 | PASS_B | 直接传递B |

### 分支预测器状态机

```
两位饱和计数器状态转换：

        Taken                    Taken                    Taken
    ┌───────────┐             ┌───────────┐            ┌───────────┐
    │           ▼             │           ▼            │           ▼
┌───┴───┐   ┌───────┐     ┌───┴───┐   ┌───────┐    ┌───┴───┐
│  SNT  │◀──│  WNT  │◀──│  WNT  │──▶│  WT   │──▶│  ST   │
│  00   │   │  01   │     │  01   │   │  10   │    │  11   │
└───────┘   └───────┘     └───────┘   └───────┘    └───────┘
    ▲           │            ▲           │            ▲
    └───────────┘            └───────────┘            │
      Not Taken                Not Taken              │
                                                      │
                                              ┌───────┘
                                              │ Not Taken
                                              ▼
                                          ┌───────┐
                                          │  WT   │
                                          │  10   │
                                          └───────┘

SNT (00): Strongly Not Taken - 预测不跳转
WNT (01): Weakly Not Taken   - 预测不跳转
WT  (10): Weakly Taken       - 预测跳转
ST  (11): Strongly Taken     - 预测跳转
```

### 流水线寄存器数据结构

```
IF/ID Register:
├── pc_plus4      [31:0]  - PC+4值
└── instruction   [31:0]  - 指令

ID/EX Register:
├── pc_plus4      [31:0]  - PC+4值
├── read_data1    [31:0]  - 寄存器读数据1
├── read_data2    [31:0]  - 寄存器读数据2
├── imm_extended  [31:0]  - 扩展后立即数
├── rs            [4:0]   - 源寄存器1地址
├── rt            [4:0]   - 源寄存器2地址
├── rd            [4:0]   - 目标寄存器地址
├── shamt         [4:0]   - 移位量
├── reg_write     [0]     - 寄存器写使能
├── mem_to_reg    [0]     - 存储器到寄存器
├── mem_write     [0]     - 存储器写使能
├── mem_read      [0]     - 存储器读使能
├── alu_src       [0]     - ALU源选择
├── alu_op        [3:0]   - ALU操作码
└── reg_dst       [0]     - 目标寄存器选择

EX/MEM Register:
├── alu_result    [31:0]  - ALU结果
├── write_data    [31:0]  - 存储器写数据
├── write_reg     [4:0]   - 写回寄存器地址
├── reg_write     [0]     - 寄存器写使能
├── mem_to_reg    [0]     - 存储器到寄存器
├── mem_write     [0]     - 存储器写使能
└── mem_read      [0]     - 存储器读使能

MEM/WB Register:
├── alu_result    [31:0]  - ALU结果
├── mem_data      [31:0]  - 存储器读数据
├── write_reg     [4:0]   - 写回寄存器地址
├── reg_write     [0]     - 寄存器写使能
└── mem_to_reg    [0]     - 存储器到寄存器
```


## Correctness Properties

*A property is a characteristic or behavior that should hold true across all valid executions of a system-essentially, a formal statement about what the system should do. Properties serve as the bridge between human-readable specifications and machine-verifiable correctness guarantees.*

### Property 1: ALU运算正确性

*For any* 有效的ALU操作码和任意32位操作数对，ALU的输出结果应当与对应的算术/逻辑运算的数学定义一致。

**Validates: Requirements 7.1, 7.2, 7.3, 7.4, 7.5, 7.6**

### Property 2: 寄存器堆读写一致性

*For any* 非零寄存器地址(1-31)和任意32位数据，写入该寄存器后读取应返回相同的值；对于寄存器$0，无论写入什么值，读取始终返回0。

**Validates: Requirements 6.2, 6.3, 6.4, 6.5**

### Property 3: 存储器访问Round-Trip

*For any* 有效的字对齐地址和任意32位数据，通过SW指令写入数据存储器后，通过LW指令从相同地址读取应返回相同的值。

**Validates: Requirements 9.2, 9.3, 9.4, 1.4**

### Property 4: 前推单元优先级正确性

*For any* 存在多级数据依赖的指令序列，前推单元应当选择最近的有效数据源（EX级优先于MEM级，MEM级优先于WB级），确保后续指令获得正确的操作数。

**Validates: Requirements 3.1, 3.2, 3.3, 3.4, 3.5**

### Property 5: Load-Use冒险检测

*For any* LW指令后紧跟使用加载数据的指令序列，冒险检测单元应当生成停顿信号，使流水线暂停一个周期，确保数据正确传递。

**Validates: Requirements 4.1, 4.4, 4.5**

### Property 6: 分支预测器状态机正确性

*For any* 分支指令序列，两位饱和计数器应当按照状态转换规则正确更新：预测正确时向当前预测方向强化，预测错误时向相反方向转换一步。

**Validates: Requirements 5.2, 5.3, 5.4, 5.5**

### Property 7: 乘法运算正确性

*For any* 两个32位操作数，MULT指令应产生正确的64位有符号乘积，MULTU指令应产生正确的64位无符号乘积，结果存储在HI:LO寄存器中。

**Validates: Requirements 8.1, 8.2, 8.5**

### Property 8: 除法运算正确性

*For any* 两个32位操作数（除数非零），DIV指令应产生正确的有符号商（LO）和余数（HI），DIVU指令应产生正确的无符号商和余数。

**Validates: Requirements 8.3, 8.4, 8.5**

### Property 9: 流水线寄存器数据传递

*For any* 有效指令，流水线寄存器应当在每个时钟上升沿正确传递数据和控制信号到下一阶段，除非收到停顿或冲刷信号。

**Validates: Requirements 2.6**

### Property 10: 复位行为正确性

*For any* 复位信号断言，CPU应当将PC初始化为0x00000000，清除所有流水线寄存器，并将所有控制信号设置为安全状态。

**Validates: Requirements 10.2, 10.3, 10.4**

### Property 11: 控制冒险处理

*For any* 分支或跳转指令，当实际跳转发生时，冒险检测单元应当生成正确的冲刷信号，清除已进入流水线的无效指令。

**Validates: Requirements 4.2, 4.3**

### Property 12: 指令执行端到端正确性

*For any* 有效的MIPS指令序列，CPU执行后的寄存器堆和数据存储器状态应当与指令语义定义的预期状态一致。

**Validates: Requirements 1.1, 1.2, 1.3, 1.4, 1.5, 1.6, 1.7, 2.1, 2.2, 2.3, 2.4, 2.5**


## Error Handling

### 1. 复位处理

- 异步复位信号（低有效）触发时，所有状态立即初始化
- PC重置为0x00000000
- 所有流水线寄存器清零
- 所有控制信号设为安全状态（写使能关闭）

### 2. 除零处理

- 根据MIPS规范，除零为未定义行为
- 实现中保持HI/LO寄存器的前值不变
- 不产生异常信号

### 3. 非法指令处理

- 未定义的opcode/funct组合视为NOP处理
- 不产生异常信号
- 流水线继续正常执行

### 4. 存储器访问边界

- 地址超出存储器范围时，读取返回0
- 写入超出范围的地址被忽略

### 5. 流水线冒险处理

- Load-Use冒险：自动插入一个气泡（stall）
- 控制冒险：预测错误时冲刷流水线
- 数据冒险：通过前推解决，无法前推时停顿

## Testing Strategy

### 测试框架

使用Verilog testbench进行仿真测试，结合以下测试方法：

### 1. 单元测试

针对各个模块进行独立测试：

- **ALU测试**：验证所有ALU操作的正确性
- **寄存器堆测试**：验证读写操作和$0寄存器行为
- **控制单元测试**：验证所有指令的控制信号生成
- **前推单元测试**：验证前推选择逻辑
- **冒险检测单元测试**：验证各类冒险的检测
- **分支预测器测试**：验证状态机转换

### 2. 集成测试

测试模块间的交互：

- **流水线数据通路测试**：验证数据在各阶段的正确传递
- **前推路径测试**：验证前推数据的正确传递
- **冒险处理测试**：验证停顿和冲刷的正确执行

### 3. 系统测试

使用完整的测试程序验证CPU功能：

- **基本指令测试**：逐条测试28条指令
- **数据依赖测试**：测试各种RAW依赖场景
- **分支测试**：测试分支预测和恢复
- **综合测试**：运行复杂程序验证整体功能

### 4. 属性测试配置

- 每个属性测试运行最少100次迭代
- 使用随机生成的操作数和指令序列
- 测试标签格式：**Feature: mips-cpu-pipeline, Property N: [property_text]**

### 测试程序示例

```assembly
# 基本算术测试
addi $t0, $zero, 10    # $t0 = 10
addi $t1, $zero, 20    # $t1 = 20
add  $t2, $t0, $t1     # $t2 = 30
sub  $t3, $t1, $t0     # $t3 = 10

# 数据依赖测试（前推）
addi $t0, $zero, 5     # $t0 = 5
add  $t1, $t0, $t0     # $t1 = 10 (需要前推)
add  $t2, $t1, $t0     # $t2 = 15 (需要前推)

# Load-Use冒险测试
sw   $t0, 0($zero)     # Mem[0] = $t0
lw   $t1, 0($zero)     # $t1 = Mem[0]
add  $t2, $t1, $t0     # 需要停顿一周期

# 分支测试
addi $t0, $zero, 5
addi $t1, $zero, 5
beq  $t0, $t1, target  # 应该跳转
addi $t2, $zero, 1     # 不应执行
target:
addi $t3, $zero, 2     # 应该执行
```
