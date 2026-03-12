//==============================================================================
// MIPS CPU Defines - 常量定义文件
// 目标平台: Xilinx Artix-7 FPGA (xc7a35tcsg324-1)
// 语言: Verilog-2001
//==============================================================================

`ifndef _DEFINES_VH_
`define _DEFINES_VH_

//------------------------------------------------------------------------------
// 全局参数
//------------------------------------------------------------------------------
`define DATA_WIDTH      32
`define ADDR_WIDTH      32
`define REG_ADDR_WIDTH  5
`define REG_NUM         32
`define INST_WIDTH      32

//------------------------------------------------------------------------------
// 操作码定义 (Opcode) - 指令[31:26]
//------------------------------------------------------------------------------
// R-Type 指令 (opcode = 000000)
`define OP_RTYPE        6'b000000

// I-Type 算术指令
`define OP_ADDI         6'b001000
`define OP_ADDIU        6'b001001
`define OP_SLTI         6'b001010
`define OP_SLTIU        6'b001011
`define OP_ANDI         6'b001100
`define OP_ORI          6'b001101
`define OP_XORI         6'b001110
`define OP_LUI          6'b001111

// I-Type 存储器指令
`define OP_LW           6'b100011
`define OP_SW           6'b101011

// I-Type 分支指令
`define OP_BEQ          6'b000100
`define OP_BNE          6'b000101

// J-Type 指令
`define OP_J            6'b000010
`define OP_JAL          6'b000011


//------------------------------------------------------------------------------
// 功能码定义 (Function Code) - R-Type指令[5:0]
//------------------------------------------------------------------------------
// 算术运算
`define FUNCT_ADD       6'b100000
`define FUNCT_ADDU      6'b100001
`define FUNCT_SUB       6'b100010
`define FUNCT_SUBU      6'b100011

// 逻辑运算
`define FUNCT_AND       6'b100100
`define FUNCT_OR        6'b100101
`define FUNCT_XOR       6'b100110
`define FUNCT_NOR       6'b100111

// 比较运算
`define FUNCT_SLT       6'b101010
`define FUNCT_SLTU      6'b101011

// 移位运算
`define FUNCT_SLL       6'b000000
`define FUNCT_SRL       6'b000010
`define FUNCT_SRA       6'b000011
`define FUNCT_SLLV      6'b000100
`define FUNCT_SRLV      6'b000110
`define FUNCT_SRAV      6'b000111

// 跳转指令
`define FUNCT_JR        6'b001000

// 乘除法指令
`define FUNCT_MULT      6'b011000
`define FUNCT_MULTU     6'b011001
`define FUNCT_DIV       6'b011010
`define FUNCT_DIVU      6'b011011
`define FUNCT_MFHI      6'b010000
`define FUNCT_MFLO      6'b010010

//------------------------------------------------------------------------------
// ALU 控制信号定义
//------------------------------------------------------------------------------
`define ALU_OP_WIDTH    4

`define ALU_ADD         4'b0000
`define ALU_SUB         4'b0001
`define ALU_AND         4'b0010
`define ALU_OR          4'b0011
`define ALU_XOR         4'b0100
`define ALU_NOR         4'b0101
`define ALU_SLT         4'b0110
`define ALU_SLTU        4'b0111
`define ALU_SLL         4'b1000
`define ALU_SRL         4'b1001
`define ALU_SRA         4'b1010
`define ALU_LUI         4'b1011
`define ALU_PASS_B      4'b1100
`define ALU_NOP         4'b1111

//------------------------------------------------------------------------------
// 乘除法单元操作码
//------------------------------------------------------------------------------
`define MULDIV_OP_WIDTH 3

`define MULDIV_MULT     3'b000
`define MULDIV_MULTU    3'b001
`define MULDIV_DIV      3'b010
`define MULDIV_DIVU     3'b011
`define MULDIV_MFHI     3'b100
`define MULDIV_MFLO     3'b101
`define MULDIV_NOP      3'b111


//------------------------------------------------------------------------------
// 前推选择信号
//------------------------------------------------------------------------------
`define FWD_WIDTH       2

`define FWD_NONE        2'b00   // 不前推，使用寄存器值
`define FWD_WB          2'b01   // 从WB级前推
`define FWD_MEM         2'b10   // 从MEM级前推
`define FWD_EX          2'b11   // 从EX级前推（保留）

//------------------------------------------------------------------------------
// 分支预测器状态
//------------------------------------------------------------------------------
`define BHT_STATE_WIDTH 2

`define BHT_SNT         2'b00   // Strongly Not Taken
`define BHT_WNT         2'b01   // Weakly Not Taken
`define BHT_WT          2'b10   // Weakly Taken
`define BHT_ST          2'b11   // Strongly Taken

// 分支历史表参数
`define BHT_SIZE        64
`define BHT_INDEX_WIDTH 6

//------------------------------------------------------------------------------
// 存储器参数
//------------------------------------------------------------------------------
`define IMEM_SIZE       1024    // 指令存储器大小（字数）
`define DMEM_SIZE       1024    // 数据存储器大小（字数）
`define IMEM_ADDR_WIDTH 10      // log2(1024) = 10
`define DMEM_ADDR_WIDTH 10

//------------------------------------------------------------------------------
// 复位值
//------------------------------------------------------------------------------
`define RST_PC          32'h0000_0000
`define RST_ENABLE      1'b0
`define RST_DISABLE     1'b1

//------------------------------------------------------------------------------
// NOP 指令编码
//------------------------------------------------------------------------------
`define NOP_INST        32'h0000_0000   // sll $0, $0, 0

//------------------------------------------------------------------------------
// 特殊寄存器地址
//------------------------------------------------------------------------------
`define REG_ZERO        5'd0    // $zero - 常量0
`define REG_RA          5'd31   // $ra - 返回地址寄存器

`endif // _DEFINES_VH_
