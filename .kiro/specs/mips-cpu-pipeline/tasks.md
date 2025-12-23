# Implementation Plan: MIPS 5-Stage Pipeline CPU

## Overview

本实现计划将MIPS 5级流水线CPU设计分解为可执行的编码任务。采用自底向上的方式，先实现基础模块，再逐步集成到完整的CPU系统。使用Verilog-2001语言，目标平台为Xilinx Artix-7 FPGA。

## Tasks

- [x] 1. 创建项目结构和基础定义
  - 创建rtl/目录存放所有Verilog源文件
  - 创建tb/目录存放测试文件
  - 创建include/目录存放头文件
  - 创建defines.vh定义所有常量（操作码、功能码、ALU控制码等）
  - _Requirements: 1.1-1.7, 11.2_

- [x] 2. 实现ALU模块
  - [x] 2.1 实现ALU核心逻辑
    - 创建rtl/alu.v
    - 实现加法、减法运算（ADD, SUB）
    - 实现逻辑运算（AND, OR, XOR, NOR）
    - 实现比较运算（SLT, SLTU）
    - 实现移位运算（SLL, SRL, SRA）
    - 实现LUI操作
    - 生成零标志和溢出标志
    - _Requirements: 7.1, 7.2, 7.3, 7.4, 7.5, 7.6_

  - [x]* 2.2 编写ALU属性测试
    - **Property 1: ALU运算正确性**
    - **Validates: Requirements 7.1, 7.2, 7.3, 7.4, 7.5, 7.6**

- [x] 3. 实现寄存器堆模块
  - [x] 3.1 实现寄存器堆核心逻辑
    - 创建rtl/register_file.v
    - 实现32个32位寄存器
    - 实现双读端口
    - 实现单写端口（时钟上升沿写入）
    - 实现$0寄存器硬连线为0
    - _Requirements: 6.1, 6.2, 6.3, 6.4, 6.5_

  - [x]* 3.2 编写寄存器堆属性测试
    - **Property 2: 寄存器堆读写一致性**
    - **Validates: Requirements 6.2, 6.3, 6.4, 6.5**


- [x] 4. 实现乘除法单元
  - [x] 4.1 实现乘除法核心逻辑
    - 创建rtl/mult_div_unit.v
    - 实现HI和LO寄存器
    - 实现有符号乘法（MULT）
    - 实现无符号乘法（MULTU）
    - 实现有符号除法（DIV）
    - 实现无符号除法（DIVU）
    - 实现MFHI和MFLO功能
    - _Requirements: 8.1, 8.2, 8.3, 8.4, 8.5, 8.6_

  - [x]* 4.2 编写乘法属性测试
    - **Property 7: 乘法运算正确性**
    - **Validates: Requirements 8.1, 8.2, 8.5**

  - [x]* 4.3 编写除法属性测试
    - **Property 8: 除法运算正确性**
    - **Validates: Requirements 8.3, 8.4, 8.5**

- [x] 5. 实现存储器模块
  - [x] 5.1 实现指令存储器
    - 创建rtl/instruction_memory.v
    - 实现只读存储器（使用Block RAM）
    - 实现字对齐地址访问
    - 支持初始化文件加载
    - _Requirements: 9.1, 9.5, 11.5_

  - [x] 5.2 实现数据存储器
    - 创建rtl/data_memory.v
    - 实现读写存储器（使用Block RAM）
    - 实现字对齐地址访问
    - 实现同步写入
    - _Requirements: 9.2, 9.3, 9.4, 9.6, 11.5_

  - [x]* 5.3 编写存储器属性测试
    - **Property 3: 存储器访问Round-Trip**
    - **Validates: Requirements 9.2, 9.3, 9.4, 1.4**

- [x] 6. Checkpoint - 基础模块验证
  - 确保ALU、寄存器堆、乘除法单元、存储器模块所有测试通过
  - 如有问题请询问用户


- [x] 7. 实现控制单元
  - [x] 7.1 实现主控制单元
    - 创建rtl/control_unit.v
    - 根据opcode生成主控制信号
    - 实现R型指令控制
    - 实现I型指令控制
    - 实现J型指令控制
    - 实现分支和跳转控制
    - _Requirements: 2.2, 1.1, 1.2, 1.3, 1.5, 1.6_

  - [x] 7.2 实现ALU控制单元
    - 创建rtl/alu_control.v
    - 根据ALUOp和funct生成ALU控制信号
    - 支持所有R型和I型ALU操作
    - _Requirements: 2.2, 7.1, 7.2, 7.3, 7.4_

- [x] 8. 实现流水线寄存器
  - [x] 8.1 实现IF/ID流水线寄存器
    - 创建rtl/if_id_reg.v
    - 实现PC+4和指令的传递
    - 实现停顿和冲刷控制
    - _Requirements: 2.6, 4.5_

  - [x] 8.2 实现ID/EX流水线寄存器
    - 创建rtl/id_ex_reg.v
    - 实现所有数据和控制信号的传递
    - 实现冲刷控制
    - _Requirements: 2.6_

  - [x] 8.3 实现EX/MEM流水线寄存器
    - 创建rtl/ex_mem_reg.v
    - 实现ALU结果和控制信号的传递
    - _Requirements: 2.6_

  - [x] 8.4 实现MEM/WB流水线寄存器
    - 创建rtl/mem_wb_reg.v
    - 实现存储器数据和控制信号的传递
    - _Requirements: 2.6_

  - [x]* 8.5 编写流水线寄存器属性测试
    - **Property 9: 流水线寄存器数据传递**
    - **Validates: Requirements 2.6**

- [x] 9. 实现前推单元
  - [x] 9.1 实现前推逻辑
    - 创建rtl/forwarding_unit.v
    - 实现EX级前推检测
    - 实现MEM级前推检测
    - 实现WB级前推检测
    - 实现优先级选择（EX > MEM > WB）
    - _Requirements: 3.1, 3.2, 3.3, 3.4, 3.5_

  - [x]* 9.2 编写前推单元属性测试
    - **Property 4: 前推单元优先级正确性**
    - **Validates: Requirements 3.1, 3.2, 3.3, 3.4, 3.5**


- [x] 10. 实现冒险检测单元
  - [x] 10.1 实现冒险检测逻辑
    - 创建rtl/hazard_detection_unit.v
    - 实现Load-Use冒险检测
    - 实现分支冒险检测
    - 实现跳转冒险检测
    - 生成停顿信号（stall）
    - 生成冲刷信号（flush）
    - _Requirements: 4.1, 4.2, 4.3, 4.4, 4.5_

  - [x]* 10.2 编写Load-Use冒险属性测试
    - **Property 5: Load-Use冒险检测**
    - **Validates: Requirements 4.1, 4.4, 4.5**

  - [x]* 10.3 编写控制冒险属性测试
    - **Property 11: 控制冒险处理**
    - **Validates: Requirements 4.2, 4.3**

- [x] 11. 实现分支预测器
  - [x] 11.1 实现两位饱和计数器分支预测器
    - 创建rtl/branch_predictor.v
    - 实现分支历史表（BHT）
    - 实现两位饱和计数器状态机
    - 实现预测接口
    - 实现更新接口
    - _Requirements: 5.1, 5.2, 5.3, 5.4, 5.5_

  - [x]* 11.2 编写分支预测器属性测试
    - **Property 6: 分支预测器状态机正确性**
    - **Validates: Requirements 5.2, 5.3, 5.4, 5.5**

- [x] 12. Checkpoint - 控制和冒险处理模块验证
  - 确保控制单元、流水线寄存器、前推单元、冒险检测单元、分支预测器所有测试通过
  - 如有问题请询问用户

- [x] 13. 实现流水线各阶段
  - [x] 13.1 实现IF阶段
    - 创建rtl/if_stage.v
    - 实现PC寄存器和更新逻辑
    - 实现指令存储器接口
    - 实现分支/跳转目标选择
    - 集成分支预测器
    - _Requirements: 2.1, 5.3_

  - [x] 13.2 实现ID阶段
    - 创建rtl/id_stage.v
    - 实现指令译码
    - 集成寄存器堆
    - 实现符号扩展
    - 集成控制单元
    - 实现前推数据选择MUX
    - _Requirements: 2.2, 3.1, 3.2, 3.3_

  - [x] 13.3 实现EX阶段
    - 创建rtl/ex_stage.v
    - 集成ALU
    - 实现ALU操作数选择MUX
    - 实现写回寄存器地址选择
    - 集成乘除法单元
    - _Requirements: 2.3, 1.7_

  - [x] 13.4 实现MEM阶段
    - 创建rtl/mem_stage.v
    - 集成数据存储器
    - 实现存储器读写控制
    - _Requirements: 2.4, 1.4_

  - [x] 13.5 实现WB阶段
    - 创建rtl/wb_stage.v
    - 实现写回数据选择MUX
    - 实现寄存器写回接口
    - _Requirements: 2.5_


- [x] 14. 集成顶层模块
  - [x] 14.1 实现CPU顶层模块
    - 创建rtl/mips_cpu_top.v
    - 连接所有流水线阶段
    - 连接所有流水线寄存器
    - 连接前推单元
    - 连接冒险检测单元
    - 连接分支预测器
    - 实现复位逻辑
    - 添加调试接口
    - _Requirements: 10.1, 10.2, 10.3, 10.4, 10.5_

  - [x]* 14.2 编写复位行为属性测试
    - **Property 10: 复位行为正确性**
    - **Validates: Requirements 10.2, 10.3, 10.4**

- [x] 15. Checkpoint - 流水线集成验证
  - 确保所有流水线阶段正确连接
  - 验证数据通路完整性
  - 如有问题请询问用户

- [x] 16. 系统测试
  - [x] 16.1 创建测试框架
    - 创建tb/mips_cpu_tb.v
    - 实现时钟和复位生成
    - 实现指令加载机制
    - 实现结果验证机制
    - _Requirements: 11.2_

  - [x] 16.2 编写基本指令测试
    - 创建tb/test_basic_instructions.v
    - 测试所有R型算术指令
    - 测试所有R型移位指令
    - 测试所有I型算术指令
    - 测试LW和SW指令
    - 测试BEQ和BNE指令
    - 测试J、JAL、JR指令
    - 测试乘除法指令
    - _Requirements: 1.1, 1.2, 1.3, 1.4, 1.5, 1.6, 1.7_

  - [x] 16.3 编写数据依赖测试
    - 创建tb/test_data_hazards.v
    - 测试RAW依赖场景
    - 测试前推功能
    - 测试Load-Use停顿
    - _Requirements: 3.1, 3.2, 3.3, 4.1_

  - [x] 16.4 编写分支测试
    - 创建tb/test_branch.v
    - 测试分支预测
    - 测试预测错误恢复
    - 测试跳转指令
    - _Requirements: 5.3, 5.4, 5.5, 4.2, 4.3_

  - [x]* 16.5 编写端到端属性测试
    - **Property 12: 指令执行端到端正确性**
    - **Validates: Requirements 1.1, 1.2, 1.3, 1.4, 1.5, 1.6, 1.7, 2.1, 2.2, 2.3, 2.4, 2.5**

- [x] 17. 创建FPGA约束文件
  - [x] 17.1 创建XDC约束文件
    - 创建constraints/mips_cpu.xdc
    - 定义时钟约束（50MHz）
    - 定义IO引脚约束
    - 定义时序约束
    - _Requirements: 11.1, 11.4_

- [x] 18. Final Checkpoint - 完整系统验证
  - 确保所有测试通过
  - 验证综合结果
  - 验证时序满足要求
  - 如有问题请询问用户

## Notes

- 标记为 `*` 的任务为可选任务，可跳过以加快MVP开发
- 每个任务都引用了具体的需求以便追溯
- Checkpoint任务用于增量验证
- 属性测试验证通用的正确性属性
- 单元测试验证具体的示例和边界情况
- 建议按顺序执行任务，确保依赖关系正确
