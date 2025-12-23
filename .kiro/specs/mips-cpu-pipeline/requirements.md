# Requirements Document

## Introduction

本项目旨在设计一个基于MIPS架构的5级流水线CPU，目标平台为Xilinx Artix-7 FPGA (xc7a35tcsg324-1)。该CPU采用顺序执行（In-Order）方式，实现经典的5级流水线架构（IF、ID、EX、MEM、WB），支持28条MIPS指令（包括加减乘除），并具备完整的冒险处理机制。

## Glossary

- **CPU**: Central Processing Unit，中央处理单元
- **Pipeline**: 流水线，将指令执行分为多个阶段并行处理
- **IF**: Instruction Fetch，取指阶段
- **ID**: Instruction Decode，译码阶段
- **EX**: Execute，执行阶段
- **MEM**: Memory Access，访存阶段
- **WB**: Write Back，写回阶段
- **Forwarding**: 数据前推/旁路，将计算结果直接传递给需要的阶段
- **Hazard**: 冒险，流水线中的数据或控制依赖问题
- **Stall**: 停顿，暂停流水线某些阶段的执行
- **Flush**: 冲刷，清除流水线中的无效指令
- **BHT**: Branch History Table，分支历史表
- **ALU**: Arithmetic Logic Unit，算术逻辑单元
- **Register_File**: 寄存器堆，包含32个32位通用寄存器

## Requirements

### Requirement 1: 指令集支持

**User Story:** 作为CPU设计者，我需要实现完整的28条MIPS指令集，以便CPU能够执行基本的算术、逻辑、访存和控制流操作。

#### Acceptance Criteria

1. THE CPU SHALL support R-type arithmetic instructions: ADD, ADDU, SUB, SUBU, AND, OR, XOR, NOR, SLT, SLTU
2. THE CPU SHALL support R-type shift instructions: SLL, SRL, SRA, SLLV, SRLV, SRAV
3. THE CPU SHALL support I-type arithmetic instructions: ADDI, ADDIU, ANDI, ORI, XORI, SLTI, SLTIU, LUI
4. THE CPU SHALL support I-type memory instructions: LW, SW
5. THE CPU SHALL support I-type branch instructions: BEQ, BNE
6. THE CPU SHALL support J-type instructions: J, JAL, JR
7. THE CPU SHALL support multiplication and division instructions: MULT, MULTU, DIV, DIVU, MFHI, MFLO

### Requirement 2: 5级流水线架构

**User Story:** 作为CPU设计者，我需要实现经典的5级流水线架构，以提高指令吞吐量和CPU性能。

#### Acceptance Criteria

1. WHEN an instruction enters the pipeline, THE IF_Stage SHALL fetch the instruction from instruction memory using the current PC value
2. WHEN an instruction is in ID stage, THE ID_Stage SHALL decode the instruction opcode and function code, read register operands, and generate control signals
3. WHEN an instruction is in EX stage, THE EX_Stage SHALL perform ALU operations or calculate memory addresses based on instruction type
4. WHEN an instruction is in MEM stage, THE MEM_Stage SHALL access data memory for load/store instructions
5. WHEN an instruction is in WB stage, THE WB_Stage SHALL write results back to the register file
6. THE Pipeline_Registers SHALL correctly transfer data and control signals between adjacent stages on each clock cycle

### Requirement 3: 数据前推（Forwarding）

**User Story:** 作为CPU设计者，我需要实现完整的数据前推网络，以减少因数据依赖引起的流水线停顿。

#### Acceptance Criteria

1. WHEN EX stage produces a result needed by the next instruction in ID stage, THE Forwarding_Unit SHALL forward the EX result to ID stage operands
2. WHEN MEM stage produces a result needed by an instruction in ID stage, THE Forwarding_Unit SHALL forward the MEM result to ID stage operands
3. WHEN WB stage produces a result needed by an instruction in ID stage, THE Forwarding_Unit SHALL forward the WB result to ID stage operands
4. THE Forwarding_Unit SHALL correctly select between original register value and forwarded values based on register addresses and write-enable signals
5. WHEN multiple forwarding sources are available for the same operand, THE Forwarding_Unit SHALL prioritize the most recent result (EX > MEM > WB)

### Requirement 4: 冒险检测与流水线控制

**User Story:** 作为CPU设计者，我需要实现完整的冒险检测单元，以正确处理数据冒险和控制冒险。

#### Acceptance Criteria

1. WHEN a load instruction is followed by an instruction that uses the loaded data, THE Hazard_Detection_Unit SHALL generate a stall signal to pause IF and ID stages for one cycle (Load-Use Hazard)
2. WHEN a branch instruction is detected and branch is taken, THE Hazard_Detection_Unit SHALL generate flush signals to clear instructions in IF and ID stages
3. WHEN a jump instruction is detected, THE Hazard_Detection_Unit SHALL generate flush signal to clear the instruction in IF stage
4. THE Hazard_Detection_Unit SHALL correctly identify RAW (Read After Write) hazards that cannot be resolved by forwarding alone
5. WHEN stall signal is active, THE Pipeline_Controller SHALL freeze PC and IF/ID register while allowing other stages to continue

### Requirement 5: 分支预测

**User Story:** 作为CPU设计者，我需要实现两位饱和计数器分支预测，以减少分支指令带来的性能损失。

#### Acceptance Criteria

1. THE Branch_Predictor SHALL maintain a Branch History Table (BHT) indexed by PC lower bits
2. THE Branch_Predictor SHALL use 2-bit saturating counters with states: Strongly Not Taken (00), Weakly Not Taken (01), Weakly Taken (10), Strongly Taken (11)
3. WHEN a branch instruction is fetched, THE Branch_Predictor SHALL predict branch outcome based on the corresponding BHT entry
4. WHEN branch prediction is incorrect, THE Branch_Predictor SHALL update the counter and THE Pipeline_Controller SHALL flush mispredicted instructions
5. WHEN branch prediction is correct, THE Branch_Predictor SHALL update the counter to reinforce the prediction

### Requirement 6: 寄存器堆

**User Story:** 作为CPU设计者，我需要实现MIPS标准的32个32位通用寄存器堆。

#### Acceptance Criteria

1. THE Register_File SHALL contain 32 registers, each 32 bits wide
2. THE Register_File SHALL support two simultaneous read operations in one clock cycle
3. THE Register_File SHALL support one write operation on the rising edge of clock
4. WHEN reading register $0, THE Register_File SHALL always return value 0
5. WHEN writing to register $0, THE Register_File SHALL ignore the write operation

### Requirement 7: ALU设计

**User Story:** 作为CPU设计者，我需要实现支持所有算术和逻辑运算的ALU。

#### Acceptance Criteria

1. THE ALU SHALL perform addition, subtraction operations for ADD, ADDU, SUB, SUBU, ADDI, ADDIU instructions
2. THE ALU SHALL perform logical AND, OR, XOR, NOR operations for corresponding instructions
3. THE ALU SHALL perform comparison operations for SLT, SLTU, SLTI, SLTIU instructions
4. THE ALU SHALL perform shift operations (logical left, logical right, arithmetic right) for shift instructions
5. THE ALU SHALL generate zero flag for branch condition evaluation
6. THE ALU SHALL support LUI operation by shifting immediate value left by 16 bits

### Requirement 8: 乘除法单元

**User Story:** 作为CPU设计者，我需要实现乘除法单元以支持MULT、MULTU、DIV、DIVU指令。

#### Acceptance Criteria

1. THE Multiplier_Divider SHALL perform 32-bit signed multiplication for MULT instruction, producing 64-bit result in HI:LO registers
2. THE Multiplier_Divider SHALL perform 32-bit unsigned multiplication for MULTU instruction, producing 64-bit result in HI:LO registers
3. THE Multiplier_Divider SHALL perform 32-bit signed division for DIV instruction, storing quotient in LO and remainder in HI
4. THE Multiplier_Divider SHALL perform 32-bit unsigned division for DIVU instruction, storing quotient in LO and remainder in HI
5. THE CPU SHALL support MFHI and MFLO instructions to move HI/LO register values to general purpose registers
6. IF division by zero occurs, THEN THE Multiplier_Divider SHALL maintain previous HI/LO values (undefined behavior per MIPS spec)

### Requirement 9: 存储器接口

**User Story:** 作为CPU设计者，我需要实现指令存储器和数据存储器接口。

#### Acceptance Criteria

1. THE Instruction_Memory SHALL be read-only and provide 32-bit instruction output based on PC address
2. THE Data_Memory SHALL support 32-bit aligned read operations for LW instruction
3. THE Data_Memory SHALL support 32-bit aligned write operations for SW instruction
4. THE Memory_Interface SHALL use word-aligned addressing (address[1:0] ignored)
5. THE Instruction_Memory SHALL have sufficient capacity for test programs (minimum 1KB)
6. THE Data_Memory SHALL have sufficient capacity for data storage (minimum 1KB)

### Requirement 10: 时钟与复位

**User Story:** 作为CPU设计者，我需要实现可靠的时钟和复位机制。

#### Acceptance Criteria

1. THE CPU SHALL operate synchronously with a single clock signal
2. WHEN reset signal is asserted, THE CPU SHALL initialize PC to 0x00000000
3. WHEN reset signal is asserted, THE CPU SHALL clear all pipeline registers
4. WHEN reset signal is asserted, THE CPU SHALL initialize all control signals to safe states
5. THE CPU SHALL support asynchronous reset for reliable initialization

### Requirement 11: FPGA目标平台

**User Story:** 作为CPU设计者，我需要确保设计能够在Xilinx Artix-7 FPGA上正确综合和实现。

#### Acceptance Criteria

1. THE CPU design SHALL be synthesizable on Xilinx Artix-7 xc7a35tcsg324-1 FPGA
2. THE CPU design SHALL use Verilog-2001 syntax compatible with Vivado 2025.2
3. THE CPU design SHALL fit within the resource constraints of the target FPGA
4. THE CPU design SHALL meet timing requirements for target clock frequency (minimum 50MHz)
5. THE CPU design SHALL use FPGA Block RAM for instruction and data memory implementation
