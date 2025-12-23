//==============================================================================
// Control Unit - 主控制单元
// 功能: 根据指令操作码生成控制信号
// 目标平台: Xilinx Artix-7 FPGA
//==============================================================================

`include "include/defines.vh"

module control_unit (
    input  wire [5:0]  opcode,        // 操作码 [31:26]
    input  wire [5:0]  funct,         // 功能码 [5:0] (R-type)
    
    // 寄存器控制
    output reg         reg_write,     // 寄存器写使能
    output reg         reg_dst,       // 目标寄存器选择: 0=rt, 1=rd
    
    // ALU控制
    output reg  [1:0]  alu_op,        // ALU操作类型（传给ALU控制单元）
    output reg         alu_src,       // ALU源选择: 0=rt, 1=imm
    
    // 存储器控制
    output reg         mem_read,      // 存储器读使能
    output reg         mem_write,     // 存储器写使能
    output reg         mem_to_reg,    // 写回数据选择: 0=ALU, 1=MEM
    
    // 分支和跳转控制
    output reg         branch,        // 分支指令标志
    output reg         branch_ne,     // BNE指令标志
    output reg         jump,          // 跳转指令标志 (J/JAL)
    output reg         jump_reg,      // 寄存器跳转标志 (JR)
    output reg         link,          // 链接标志 (JAL)
    
    // 乘除法控制
    output reg         mult_div_op,   // 乘除法操作标志
    output reg         mfhi_mflo      // MFHI/MFLO标志
);

    //--------------------------------------------------------------------------
    // 控制信号生成
    //--------------------------------------------------------------------------
    always @(*) begin
        // 默认值
        reg_write   = 1'b0;
        reg_dst     = 1'b0;
        alu_op      = 2'b00;
        alu_src     = 1'b0;
        mem_read    = 1'b0;
        mem_write   = 1'b0;
        mem_to_reg  = 1'b0;
        branch      = 1'b0;
        branch_ne   = 1'b0;
        jump        = 1'b0;
        jump_reg    = 1'b0;
        link        = 1'b0;
        mult_div_op = 1'b0;
        mfhi_mflo   = 1'b0;
        
        case (opcode)
            //------------------------------------------------------------------
            // R-Type 指令
            //------------------------------------------------------------------
            `OP_RTYPE: begin
                case (funct)
                    // 算术和逻辑运算
                    `FUNCT_ADD, `FUNCT_ADDU, `FUNCT_SUB, `FUNCT_SUBU,
                    `FUNCT_AND, `FUNCT_OR, `FUNCT_XOR, `FUNCT_NOR,
                    `FUNCT_SLT, `FUNCT_SLTU,
                    `FUNCT_SLL, `FUNCT_SRL, `FUNCT_SRA,
                    `FUNCT_SLLV, `FUNCT_SRLV, `FUNCT_SRAV: begin
                        reg_write = 1'b1;
                        reg_dst   = 1'b1;  // 写入rd
                        alu_op    = 2'b10; // R-type ALU操作
                    end
                    
                    // JR指令
                    `FUNCT_JR: begin
                        jump_reg = 1'b1;
                    end
                    
                    // 乘除法指令
                    `FUNCT_MULT, `FUNCT_MULTU, `FUNCT_DIV, `FUNCT_DIVU: begin
                        mult_div_op = 1'b1;
                    end
                    
                    // MFHI/MFLO指令
                    `FUNCT_MFHI, `FUNCT_MFLO: begin
                        reg_write = 1'b1;
                        reg_dst   = 1'b1;
                        mfhi_mflo = 1'b1;
                    end
                    
                    default: begin
                        // NOP或未定义
                    end
                endcase
            end

            //------------------------------------------------------------------
            // I-Type 算术指令
            //------------------------------------------------------------------
            `OP_ADDI, `OP_ADDIU: begin
                reg_write = 1'b1;
                alu_src   = 1'b1;  // 使用立即数
                alu_op    = 2'b00; // 加法
            end
            
            `OP_SLTI: begin
                reg_write = 1'b1;
                alu_src   = 1'b1;
                alu_op    = 2'b11; // 比较操作
            end
            
            `OP_SLTIU: begin
                reg_write = 1'b1;
                alu_src   = 1'b1;
                alu_op    = 2'b11;
            end
            
            `OP_ANDI: begin
                reg_write = 1'b1;
                alu_src   = 1'b1;
                alu_op    = 2'b11; // 逻辑操作
            end
            
            `OP_ORI: begin
                reg_write = 1'b1;
                alu_src   = 1'b1;
                alu_op    = 2'b11;
            end
            
            `OP_XORI: begin
                reg_write = 1'b1;
                alu_src   = 1'b1;
                alu_op    = 2'b11;
            end
            
            `OP_LUI: begin
                reg_write = 1'b1;
                alu_src   = 1'b1;
                alu_op    = 2'b11;
            end
            
            //------------------------------------------------------------------
            // I-Type 存储器指令
            //------------------------------------------------------------------
            `OP_LW: begin
                reg_write  = 1'b1;
                alu_src    = 1'b1;  // 地址计算使用立即数
                mem_read   = 1'b1;
                mem_to_reg = 1'b1;  // 从存储器写回
                alu_op     = 2'b00; // 加法（地址计算）
            end
            
            `OP_SW: begin
                alu_src   = 1'b1;
                mem_write = 1'b1;
                alu_op    = 2'b00;
            end
            
            //------------------------------------------------------------------
            // I-Type 分支指令
            //------------------------------------------------------------------
            `OP_BEQ: begin
                branch = 1'b1;
                alu_op = 2'b01;    // 减法（比较）
            end
            
            `OP_BNE: begin
                branch    = 1'b1;
                branch_ne = 1'b1;
                alu_op    = 2'b01;
            end
            
            //------------------------------------------------------------------
            // J-Type 指令
            //------------------------------------------------------------------
            `OP_J: begin
                jump = 1'b1;
            end
            
            `OP_JAL: begin
                jump      = 1'b1;
                link      = 1'b1;
                reg_write = 1'b1;  // 写入$ra
            end
            
            default: begin
                // NOP或未定义指令
            end
        endcase
    end

endmodule
