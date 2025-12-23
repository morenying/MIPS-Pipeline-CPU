//==============================================================================
// ALU Control Unit - ALU控制单元
// 功能: 根据ALUOp和功能码生成ALU控制信号
// 目标平台: Xilinx Artix-7 FPGA
//==============================================================================

`include "include/defines.vh"

module alu_control (
    input  wire [1:0]  alu_op,        // 来自主控制单元的ALU操作类型
    input  wire [5:0]  funct,         // 功能码 (R-type指令)
    input  wire [5:0]  opcode,        // 操作码 (I-type指令)
    output reg  [3:0]  alu_ctrl       // ALU控制信号
);

    //--------------------------------------------------------------------------
    // ALU控制信号生成
    //--------------------------------------------------------------------------
    always @(*) begin
        case (alu_op)
            //------------------------------------------------------------------
            // 2'b00: 加法操作 (LW, SW, ADDI, ADDIU)
            //------------------------------------------------------------------
            2'b00: begin
                alu_ctrl = `ALU_ADD;
            end
            
            //------------------------------------------------------------------
            // 2'b01: 减法操作 (BEQ, BNE)
            //------------------------------------------------------------------
            2'b01: begin
                alu_ctrl = `ALU_SUB;
            end
            
            //------------------------------------------------------------------
            // 2'b10: R-Type指令，根据funct决定
            //------------------------------------------------------------------
            2'b10: begin
                case (funct)
                    `FUNCT_ADD, `FUNCT_ADDU: alu_ctrl = `ALU_ADD;
                    `FUNCT_SUB, `FUNCT_SUBU: alu_ctrl = `ALU_SUB;
                    `FUNCT_AND:              alu_ctrl = `ALU_AND;
                    `FUNCT_OR:               alu_ctrl = `ALU_OR;
                    `FUNCT_XOR:              alu_ctrl = `ALU_XOR;
                    `FUNCT_NOR:              alu_ctrl = `ALU_NOR;
                    `FUNCT_SLT:              alu_ctrl = `ALU_SLT;
                    `FUNCT_SLTU:             alu_ctrl = `ALU_SLTU;
                    `FUNCT_SLL, `FUNCT_SLLV: alu_ctrl = `ALU_SLL;
                    `FUNCT_SRL, `FUNCT_SRLV: alu_ctrl = `ALU_SRL;
                    `FUNCT_SRA, `FUNCT_SRAV: alu_ctrl = `ALU_SRA;
                    default:                 alu_ctrl = `ALU_NOP;
                endcase
            end
            
            //------------------------------------------------------------------
            // 2'b11: I-Type指令，根据opcode决定
            //------------------------------------------------------------------
            2'b11: begin
                case (opcode)
                    `OP_SLTI:  alu_ctrl = `ALU_SLT;
                    `OP_SLTIU: alu_ctrl = `ALU_SLTU;
                    `OP_ANDI:  alu_ctrl = `ALU_AND;
                    `OP_ORI:   alu_ctrl = `ALU_OR;
                    `OP_XORI:  alu_ctrl = `ALU_XOR;
                    `OP_LUI:   alu_ctrl = `ALU_LUI;
                    default:   alu_ctrl = `ALU_ADD;
                endcase
            end
            
            default: begin
                alu_ctrl = `ALU_NOP;
            end
        endcase
    end

endmodule
