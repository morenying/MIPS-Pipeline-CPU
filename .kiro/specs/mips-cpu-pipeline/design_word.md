# Design Document: MIPS 5-Stage Pipeline CPU

## Overview

本设计文档描述了一个基于MIPS架构的5级流水线CPU的详细设计。该CPU采用顺序执行方式，实现经典的IF-ID-EX-MEM-WB流水线架构，支持28条MIPS指令，并具备完整的数据前推、冒险检测和两位饱和计数器分支预测机制。

- 目标平台：Xilinx Artix-7 FPGA (xc7a35tcsg324-1)
- 开发工具：Vivado 2025.2
- 硬件描述语言：Verilog-2001

## Architecture

### 整体架构

MIPS 5-Stage Pipeline CPU 包含以下五个流水线阶段：

| 阶段 | 名称 | 功能 |
|------|------|------|
| IF | Instruction Fetch | 取指令 |
| ID | Instruction Decode | 指令译码、寄存器读取 |
| EX | Execute | ALU运算 |
| MEM | Memory Access | 数据存储器访问 |
| WB | Write Back | 结果写回寄存器 |

流水线寄存器：IF/ID、ID/EX、EX/MEM、MEM/WB

辅助单元：
- Hazard Detection Unit（冒险检测单元）：处理Stall、Flush、Forwarding控制
- Branch Predictor（分支预测器）：2-bit BHT

### 数据通路

数据流向：PC → Instruction Memory → Register File → ALU → Data Memory → Write Back

前推路径：EX/MEM → EX Stage, MEM/WB → EX Stage

冒险检测：
- Load-Use Hazard: IF ID_EX.MemRead AND ((ID_EX.Rt == IF_ID.Rs) OR (ID_EX.Rt == IF_ID.Rt)) THEN Stall
- Branch Hazard: IF Branch_Taken AND Prediction_Wrong THEN Flush IF/ID
- Jump Hazard: IF Jump THEN Flush IF/ID

## Components and Interfaces

### 1. 顶层模块 (mips_cpu_top)

端口定义：
| 端口 | 方向 | 位宽 | 描述 |
|------|------|------|------|
| clk | input | 1 | 系统时钟 |
| rst_n | input | 1 | 异步复位（低有效） |
| debug_pc | output | 32 | 当前PC值 |
| debug_inst | output | 32 | 当前指令 |
| debug_reg_data | output | 32 | 调试寄存器数据 |

### 2. IF阶段模块 (if_stage)

端口定义：
| 端口 | 方向 | 位宽 | 描述 |
|------|------|------|------|
| clk | input | 1 | 时钟 |
| rst_n | input | 1 | 复位 |
| stall | input | 1 | 流水线停顿信号 |
| flush | input | 1 | 流水线冲刷信号 |
| branch_taken | input | 1 | 分支跳转信号 |
| branch_target | input | 32 | 分支目标地址 |
| jump | input | 1 | 跳转信号 |
| jump_target | input | 32 | 跳转目标地址 |
| pred_taken | input | 1 | 分支预测结果 |
| pred_target | input | 32 | 预测目标地址 |
| pc_out | output | 32 | 当前PC |
| pc_plus4 | output | 32 | PC+4 |
| instruction | output | 32 | 取出的指令 |

### 3. ID阶段模块 (id_stage)

端口定义：
| 端口 | 方向 | 位宽 | 描述 |
|------|------|------|------|
| clk | input | 1 | 时钟 |
| rst_n | input | 1 | 复位 |
| instruction | input | 32 | 来自IF/ID寄存器的指令 |
| pc_plus4 | input | 32 | PC+4 |
| wb_data | input | 32 | 写回数据 |
| wb_addr | input | 5 | 写回寄存器地址 |
| wb_en | input | 1 | 写回使能 |
| ex_forward | input | 32 | EX级前推数据 |
| mem_forward | input | 32 | MEM级前推数据 |
| forward_a | input | 2 | 操作数A前推选择 |
| forward_b | input | 2 | 操作数B前推选择 |
| read_data1 | output | 32 | 寄存器读数据1 |
| read_data2 | output | 32 | 寄存器读数据2 |
| imm_extended | output | 32 | 符号扩展后的立即数 |
| rs | output | 5 | 源寄存器1地址 |
| rt | output | 5 | 源寄存器2地址 |
| rd | output | 5 | 目标寄存器地址 |
| opcode | output | 6 | 操作码 |
| funct | output | 6 | 功能码 |
| shamt | output | 5 | 移位量 |
| reg_write | output | 1 | 寄存器写使能 |
| mem_to_reg | output | 1 | 存储器到寄存器 |
| mem_write | output | 1 | 存储器写使能 |
| mem_read | output | 1 | 存储器读使能 |
| alu_src | output | 1 | ALU源选择 |
| alu_op | output | 4 | ALU操作码 |
| reg_dst | output | 1 | 目标寄存器选择 |
| branch | output | 1 | 分支指令 |
| jump_inst | output | 1 | 跳转指令 |

### 4. EX阶段模块 (ex_stage)

端口定义：
| 端口 | 方向 | 位宽 | 描述 |
|------|------|------|------|
| read_data1 | input | 32 | 操作数1 |
| read_data2 | input | 32 | 操作数2 |
| imm_extended | input | 32 | 扩展后立即数 |
| shamt | input | 5 | 移位量 |
| alu_src | input | 1 | ALU源选择 |
| alu_op | input | 4 | ALU操作码 |
| pc_plus4 | input | 32 | PC+4（用于JAL） |
| ex_mem_data | input | 32 | EX/MEM前推数据 |
| mem_wb_data | input | 32 | MEM/WB前推数据 |
| forward_a | input | 2 | 操作数A前推选择 |
| forward_b | input | 2 | 操作数B前推选择 |
| alu_result | output | 32 | ALU结果 |
| zero_flag | output | 1 | 零标志 |
| write_data | output | 32 | 存储器写数据 |

### 5. MEM阶段模块 (mem_stage)

端口定义：
| 端口 | 方向 | 位宽 | 描述 |
|------|------|------|------|
| clk | input | 1 | 时钟 |
| mem_write | input | 1 | 存储器写使能 |
| mem_read | input | 1 | 存储器读使能 |
| alu_result | input | 32 | ALU结果（地址） |
| write_data | input | 32 | 写入数据 |
| read_data | output | 32 | 读出数据 |

### 6. WB阶段模块 (wb_stage)

端口定义：
| 端口 | 方向 | 位宽 | 描述 |
|------|------|------|------|
| mem_to_reg | input | 1 | 数据来源选择 |
| alu_result | input | 32 | ALU结果 |
| mem_data | input | 32 | 存储器数据 |
| wb_data | output | 32 | 写回数据 |


### 7. 流水线寄存器

#### IF/ID 流水线寄存器

| 信号 | 位宽 | 描述 |
|------|------|------|
| pc_plus4 | 32 | PC+4值 |
| instruction | 32 | 指令 |

#### ID/EX 流水线寄存器

| 信号 | 位宽 | 描述 |
|------|------|------|
| pc_plus4 | 32 | PC+4值 |
| read_data1 | 32 | 寄存器读数据1 |
| read_data2 | 32 | 寄存器读数据2 |
| imm_extended | 32 | 扩展后立即数 |
| rs | 5 | 源寄存器1地址 |
| rt | 5 | 源寄存器2地址 |
| rd | 5 | 目标寄存器地址 |
| shamt | 5 | 移位量 |
| reg_write | 1 | 寄存器写使能 |
| mem_to_reg | 1 | 存储器到寄存器 |
| mem_write | 1 | 存储器写使能 |
| mem_read | 1 | 存储器读使能 |
| alu_src | 1 | ALU源选择 |
| alu_op | 4 | ALU操作码 |
| reg_dst | 1 | 目标寄存器选择 |

#### EX/MEM 流水线寄存器

| 信号 | 位宽 | 描述 |
|------|------|------|
| alu_result | 32 | ALU结果 |
| write_data | 32 | 存储器写数据 |
| write_reg | 5 | 写回寄存器地址 |
| reg_write | 1 | 寄存器写使能 |
| mem_to_reg | 1 | 存储器到寄存器 |
| mem_write | 1 | 存储器写使能 |
| mem_read | 1 | 存储器读使能 |

#### MEM/WB 流水线寄存器

| 信号 | 位宽 | 描述 |
|------|------|------|
| alu_result | 32 | ALU结果 |
| mem_data | 32 | 存储器读数据 |
| write_reg | 5 | 写回寄存器地址 |
| reg_write | 1 | 寄存器写使能 |
| mem_to_reg | 1 | 存储器到寄存器 |

### 8. 冒险检测单元 (hazard_detection_unit)

端口定义：
| 端口 | 方向 | 位宽 | 描述 |
|------|------|------|------|
| id_rs | input | 5 | ID阶段rs |
| id_rt | input | 5 | ID阶段rt |
| id_branch | input | 1 | 分支指令 |
| id_jump | input | 1 | 跳转指令 |
| ex_rt | input | 5 | EX阶段rt |
| ex_mem_read | input | 1 | EX阶段存储器读 |
| ex_write_reg | input | 5 | EX阶段写寄存器 |
| ex_reg_write | input | 1 | EX阶段寄存器写 |
| mem_write_reg | input | 5 | MEM阶段写寄存器 |
| mem_reg_write | input | 1 | MEM阶段寄存器写 |
| branch_taken | input | 1 | 分支跳转 |
| pred_taken | input | 1 | 预测跳转 |
| stall_if | output | 1 | IF阶段停顿 |
| stall_id | output | 1 | ID阶段停顿 |
| flush_if_id | output | 1 | 冲刷IF/ID寄存器 |
| flush_id_ex | output | 1 | 冲刷ID/EX寄存器 |

### 9. 前推单元 (forwarding_unit)

端口定义：
| 端口 | 方向 | 位宽 | 描述 |
|------|------|------|------|
| ex_rs | input | 5 | EX阶段源寄存器1 |
| ex_rt | input | 5 | EX阶段源寄存器2 |
| mem_write_reg | input | 5 | MEM阶段写寄存器 |
| mem_reg_write | input | 1 | MEM阶段寄存器写 |
| wb_write_reg | input | 5 | WB阶段写寄存器 |
| wb_reg_write | input | 1 | WB阶段寄存器写 |
| forward_a | output | 2 | 前推选择A (00:寄存器, 01:WB, 10:MEM) |
| forward_b | output | 2 | 前推选择B (00:寄存器, 01:WB, 10:MEM) |

### 10. 分支预测器 (branch_predictor)

参数：
- BHT_SIZE = 64（分支历史表大小）
- BHT_BITS = 6（索引位数）

端口定义：
| 端口 | 方向 | 位宽 | 描述 |
|------|------|------|------|
| clk | input | 1 | 时钟 |
| rst_n | input | 1 | 复位 |
| pc | input | 32 | 当前PC |
| pred_taken | output | 1 | 预测结果 |
| update_en | input | 1 | 更新使能 |
| update_pc | input | 32 | 更新PC |
| actual_taken | input | 1 | 实际分支结果 |

### 11. ALU模块 (alu)

端口定义：
| 端口 | 方向 | 位宽 | 描述 |
|------|------|------|------|
| operand_a | input | 32 | 操作数A |
| operand_b | input | 32 | 操作数B |
| alu_ctrl | input | 4 | ALU控制信号 |
| shamt | input | 5 | 移位量 |
| result | output | 32 | 运算结果 |
| zero | output | 1 | 零标志 |
| overflow | output | 1 | 溢出标志 |

### 12. 乘除法单元 (mult_div_unit)

端口定义：
| 端口 | 方向 | 位宽 | 描述 |
|------|------|------|------|
| clk | input | 1 | 时钟 |
| rst_n | input | 1 | 复位 |
| operand_a | input | 32 | 操作数A |
| operand_b | input | 32 | 操作数B |
| op | input | 3 | 操作类型 |
| start | input | 1 | 开始信号 |
| result | output | 32 | 结果 |
| busy | output | 1 | 忙信号 |
| done | output | 1 | 完成信号 |

### 13. 寄存器堆 (register_file)

端口定义：
| 端口 | 方向 | 位宽 | 描述 |
|------|------|------|------|
| clk | input | 1 | 时钟 |
| rst_n | input | 1 | 复位 |
| read_addr1 | input | 5 | 读地址1 |
| read_data1 | output | 32 | 读数据1 |
| read_addr2 | input | 5 | 读地址2 |
| read_data2 | output | 32 | 读数据2 |
| write_en | input | 1 | 写使能 |
| write_addr | input | 5 | 写地址 |
| write_data | input | 32 | 写数据 |

### 14. 控制单元 (control_unit)

端口定义：
| 端口 | 方向 | 位宽 | 描述 |
|------|------|------|------|
| opcode | input | 6 | 操作码 |
| funct | input | 6 | 功能码 |
| reg_write | output | 1 | 寄存器写使能 |
| mem_to_reg | output | 1 | 存储器到寄存器 |
| mem_write | output | 1 | 存储器写使能 |
| mem_read | output | 1 | 存储器读使能 |
| alu_src | output | 1 | ALU源选择 |
| alu_op | output | 4 | ALU操作码 |
| reg_dst | output | 1 | 目标寄存器选择 |
| branch | output | 1 | 分支指令 |
| jump | output | 1 | 跳转指令 |
| jump_reg | output | 1 | 寄存器跳转(JR) |
| link | output | 1 | 链接指令(JAL) |

### 15. 存储器模块

#### 指令存储器 (instruction_memory)

参数：MEM_SIZE = 1024（存储器大小，字）

| 端口 | 方向 | 位宽 | 描述 |
|------|------|------|------|
| addr | input | 32 | 地址 |
| instruction | output | 32 | 指令 |

#### 数据存储器 (data_memory)

参数：MEM_SIZE = 1024（存储器大小，字）

| 端口 | 方向 | 位宽 | 描述 |
|------|------|------|------|
| clk | input | 1 | 时钟 |
| mem_write | input | 1 | 写使能 |
| mem_read | input | 1 | 读使能 |
| addr | input | 32 | 地址 |
| write_data | input | 32 | 写数据 |
| read_data | output | 32 | 读数据 |

## Data Models

### 指令格式

R-Type: opcode(6) + rs(5) + rt(5) + rd(5) + shamt(5) + funct(6) = 32 bits

I-Type: opcode(6) + rs(5) + rt(5) + immediate(16) = 32 bits

J-Type: opcode(6) + address(26) = 32 bits


### 指令编码表

#### R-Type 指令 (Opcode=000000)

| 指令 | Funct | 描述 |
|------|-------|------|
| ADD | 100000 | rd = rs + rt (有符号) |
| ADDU | 100001 | rd = rs + rt (无符号) |
| SUB | 100010 | rd = rs - rt (有符号) |
| SUBU | 100011 | rd = rs - rt (无符号) |
| AND | 100100 | rd = rs & rt |
| OR | 100101 | rd = rs \| rt |
| XOR | 100110 | rd = rs ^ rt |
| NOR | 100111 | rd = ~(rs \| rt) |
| SLT | 101010 | rd = (rs < rt) ? 1 : 0 (有符号) |
| SLTU | 101011 | rd = (rs < rt) ? 1 : 0 (无符号) |
| SLL | 000000 | rd = rt << shamt |
| SRL | 000010 | rd = rt >> shamt (逻辑) |
| SRA | 000011 | rd = rt >> shamt (算术) |
| SLLV | 000100 | rd = rt << rs[4:0] |
| SRLV | 000110 | rd = rt >> rs[4:0] (逻辑) |
| SRAV | 000111 | rd = rt >> rs[4:0] (算术) |
| JR | 001000 | PC = rs |
| MULT | 011000 | HI:LO = rs * rt (有符号) |
| MULTU | 011001 | HI:LO = rs * rt (无符号) |
| DIV | 011010 | LO = rs / rt, HI = rs % rt (有符号) |
| DIVU | 011011 | LO = rs / rt, HI = rs % rt (无符号) |
| MFHI | 010000 | rd = HI |
| MFLO | 010010 | rd = LO |

#### I-Type 指令

| 指令 | Opcode | 描述 |
|------|--------|------|
| ADDI | 001000 | rt = rs + imm (有符号) |
| ADDIU | 001001 | rt = rs + imm (无符号) |
| ANDI | 001100 | rt = rs & zero_ext(imm) |
| ORI | 001101 | rt = rs \| zero_ext(imm) |
| XORI | 001110 | rt = rs ^ zero_ext(imm) |
| SLTI | 001010 | rt = (rs < imm) ? 1 : 0 (有符号) |
| SLTIU | 001011 | rt = (rs < imm) ? 1 : 0 (无符号) |
| LUI | 001111 | rt = imm << 16 |
| LW | 100011 | rt = Mem[rs + imm] |
| SW | 101011 | Mem[rs + imm] = rt |
| BEQ | 000100 | if (rs == rt) PC = PC + 4 + imm*4 |
| BNE | 000101 | if (rs != rt) PC = PC + 4 + imm*4 |

#### J-Type 指令

| 指令 | Opcode | 描述 |
|------|--------|------|
| J | 000010 | PC = {PC[31:28], addr, 2'b00} |
| JAL | 000011 | $ra = PC + 4; PC = {PC[31:28], addr, 2'b00} |

### ALU控制信号编码

| ALU_OP | 操作 | 描述 |
|--------|------|------|
| 0000 | ADD | 加法 |
| 0001 | SUB | 减法 |
| 0010 | AND | 按位与 |
| 0011 | OR | 按位或 |
| 0100 | XOR | 按位异或 |
| 0101 | NOR | 按位或非 |
| 0110 | SLT | 有符号比较 |
| 0111 | SLTU | 无符号比较 |
| 1000 | SLL | 逻辑左移 |
| 1001 | SRL | 逻辑右移 |
| 1010 | SRA | 算术右移 |
| 1011 | LUI | 高位加载 |
| 1100 | PASS_B | 直接传递B |

### 分支预测器状态机

两位饱和计数器状态：

| 状态 | 编码 | 含义 | 预测 |
|------|------|------|------|
| SNT | 00 | Strongly Not Taken | 不跳转 |
| WNT | 01 | Weakly Not Taken | 不跳转 |
| WT | 10 | Weakly Taken | 跳转 |
| ST | 11 | Strongly Taken | 跳转 |

状态转换规则：
- 实际跳转(Taken)：SNT→WNT, WNT→WT, WT→ST, ST→ST
- 实际不跳转(Not Taken)：ST→WT, WT→WNT, WNT→SNT, SNT→SNT

## Correctness Properties

### Property 1: ALU运算正确性

For any 有效的ALU操作码和任意32位操作数对，ALU的输出结果应当与对应的算术/逻辑运算的数学定义一致。

Validates: Requirements 7.1, 7.2, 7.3, 7.4, 7.5, 7.6

### Property 2: 寄存器堆读写一致性

For any 非零寄存器地址(1-31)和任意32位数据，写入该寄存器后读取应返回相同的值；对于寄存器$0，无论写入什么值，读取始终返回0。

Validates: Requirements 6.2, 6.3, 6.4, 6.5

### Property 3: 存储器访问Round-Trip

For any 有效的字对齐地址和任意32位数据，通过SW指令写入数据存储器后，通过LW指令从相同地址读取应返回相同的值。

Validates: Requirements 9.2, 9.3, 9.4, 1.4

### Property 4: 前推单元优先级正确性

For any 存在多级数据依赖的指令序列，前推单元应当选择最近的有效数据源（EX级优先于MEM级，MEM级优先于WB级），确保后续指令获得正确的操作数。

Validates: Requirements 3.1, 3.2, 3.3, 3.4, 3.5

### Property 5: Load-Use冒险检测

For any LW指令后紧跟使用加载数据的指令序列，冒险检测单元应当生成停顿信号，使流水线暂停一个周期，确保数据正确传递。

Validates: Requirements 4.1, 4.4, 4.5

### Property 6: 分支预测器状态机正确性

For any 分支指令序列，两位饱和计数器应当按照状态转换规则正确更新：预测正确时向当前预测方向强化，预测错误时向相反方向转换一步。

Validates: Requirements 5.2, 5.3, 5.4, 5.5

### Property 7: 乘法运算正确性

For any 两个32位操作数，MULT指令应产生正确的64位有符号乘积，MULTU指令应产生正确的64位无符号乘积，结果存储在HI:LO寄存器中。

Validates: Requirements 8.1, 8.2, 8.5

### Property 8: 除法运算正确性

For any 两个32位操作数（除数非零），DIV指令应产生正确的有符号商（LO）和余数（HI），DIVU指令应产生正确的无符号商和余数。

Validates: Requirements 8.3, 8.4, 8.5

### Property 9: 流水线寄存器数据传递

For any 有效指令，流水线寄存器应当在每个时钟上升沿正确传递数据和控制信号到下一阶段，除非收到停顿或冲刷信号。

Validates: Requirements 2.6

### Property 10: 复位行为正确性

For any 复位信号断言，CPU应当将PC初始化为0x00000000，清除所有流水线寄存器，并将所有控制信号设置为安全状态。

Validates: Requirements 10.2, 10.3, 10.4

### Property 11: 控制冒险处理

For any 分支或跳转指令，当实际跳转发生时，冒险检测单元应当生成正确的冲刷信号，清除已进入流水线的无效指令。

Validates: Requirements 4.2, 4.3

### Property 12: 指令执行端到端正确性

For any 有效的MIPS指令序列，CPU执行后的寄存器堆和数据存储器状态应当与指令语义定义的预期状态一致。

Validates: Requirements 1.1, 1.2, 1.3, 1.4, 1.5, 1.6, 1.7, 2.1, 2.2, 2.3, 2.4, 2.5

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

- ALU测试：验证所有ALU操作的正确性
- 寄存器堆测试：验证读写操作和$0寄存器行为
- 控制单元测试：验证所有指令的控制信号生成
- 前推单元测试：验证前推选择逻辑
- 冒险检测单元测试：验证各类冒险的检测
- 分支预测器测试：验证状态机转换

### 2. 集成测试

测试模块间的交互：

- 流水线数据通路测试：验证数据在各阶段的正确传递
- 前推路径测试：验证前推数据的正确传递
- 冒险处理测试：验证停顿和冲刷的正确执行

### 3. 系统测试

使用完整的测试程序验证CPU功能：

- 基本指令测试：逐条测试28条指令
- 数据依赖测试：测试各种RAW依赖场景
- 分支测试：测试分支预测和恢复
- 综合测试：运行复杂程序验证整体功能

### 4. 属性测试配置

- 每个属性测试运行最少100次迭代
- 使用随机生成的操作数和指令序列
- 测试标签格式：Feature: mips-cpu-pipeline, Property N: [property_text]

### 测试程序示例

基本算术测试：
- addi $t0, $zero, 10    # $t0 = 10
- addi $t1, $zero, 20    # $t1 = 20
- add  $t2, $t0, $t1     # $t2 = 30
- sub  $t3, $t1, $t0     # $t3 = 10

数据依赖测试（前推）：
- addi $t0, $zero, 5     # $t0 = 5
- add  $t1, $t0, $t0     # $t1 = 10 (需要前推)
- add  $t2, $t1, $t0     # $t2 = 15 (需要前推)

Load-Use冒险测试：
- sw   $t0, 0($zero)     # Mem[0] = $t0
- lw   $t1, 0($zero)     # $t1 = Mem[0]
- add  $t2, $t1, $t0     # 需要停顿一周期

分支测试：
- addi $t0, $zero, 5
- addi $t1, $zero, 5
- beq  $t0, $t1, target  # 应该跳转
- addi $t2, $zero, 1     # 不应执行
- target: addi $t3, $zero, 2  # 应该执行
