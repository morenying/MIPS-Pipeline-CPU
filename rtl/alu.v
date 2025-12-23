//==============================================================================
// ALU - 算术逻辑单元
// 功能: 执行所有算术和逻辑运算
// 目标平台: Xilinx Artix-7 FPGA
//==============================================================================

`include "include/defines.vh"

module alu (
    input  wire [31:0] operand_a,     // 操作数A
    input  wire [31:0] operand_b,     // 操作数B
    input  wire [3:0]  alu_ctrl,      // ALU控制信号
    input  wire [4:0]  shamt,         // 移位量（用于SLL/SRL/SRA）
    output reg  [31:0] result,        // 运算结果
    output wire        zero,          // 零标志
    output wire        overflow       // 溢出标志
);

    //--------------------------------------------------------------------------
    // 内部信号
    //--------------------------------------------------------------------------
    wire [31:0] add_result;
    wire [31:0] sub_result;
    wire        add_overflow;
    wire        sub_overflow;
    
    // 有符号比较
    wire signed [31:0] signed_a;
    wire signed [31:0] signed_b;
    
    assign signed_a = operand_a;
    assign signed_b = operand_b;
    
    //--------------------------------------------------------------------------
    // 加法和减法运算
    //--------------------------------------------------------------------------
    assign add_result = operand_a + operand_b;
    assign sub_result = operand_a - operand_b;
    
    // 溢出检测（有符号运算）
    // 加法溢出：两个同号数相加，结果符号与操作数不同
    assign add_overflow = (operand_a[31] == operand_b[31]) && 
                          (add_result[31] != operand_a[31]);
    // 减法溢出：两个异号数相减，结果符号与被减数不同
    assign sub_overflow = (operand_a[31] != operand_b[31]) && 
                          (sub_result[31] != operand_a[31]);

    //--------------------------------------------------------------------------
    // ALU 主运算逻辑
    //--------------------------------------------------------------------------
    always @(*) begin
        case (alu_ctrl)
            `ALU_ADD: begin
                // 加法运算
                result = add_result;
            end
            
            `ALU_SUB: begin
                // 减法运算
                result = sub_result;
            end
            
            `ALU_AND: begin
                // 按位与
                result = operand_a & operand_b;
            end
            
            `ALU_OR: begin
                // 按位或
                result = operand_a | operand_b;
            end
            
            `ALU_XOR: begin
                // 按位异或
                result = operand_a ^ operand_b;
            end
            
            `ALU_NOR: begin
                // 按位或非
                result = ~(operand_a | operand_b);
            end
            
            `ALU_SLT: begin
                // 有符号比较 (Set Less Than)
                result = (signed_a < signed_b) ? 32'd1 : 32'd0;
            end
            
            `ALU_SLTU: begin
                // 无符号比较 (Set Less Than Unsigned)
                result = (operand_a < operand_b) ? 32'd1 : 32'd0;
            end
            
            `ALU_SLL: begin
                // 逻辑左移（使用shamt）
                result = operand_b << shamt;
            end
            
            `ALU_SRL: begin
                // 逻辑右移（使用shamt）
                result = operand_b >> shamt;
            end
            
            `ALU_SRA: begin
                // 算术右移（使用shamt，保持符号位）
                result = $signed(operand_b) >>> shamt;
            end
            
            `ALU_LUI: begin
                // 高位加载（立即数左移16位）
                result = {operand_b[15:0], 16'b0};
            end
            
            `ALU_PASS_B: begin
                // 直接传递操作数B
                result = operand_b;
            end
            
            default: begin
                // NOP或未定义操作
                result = 32'd0;
            end
        endcase
    end
    
    //--------------------------------------------------------------------------
    // 标志位生成
    //--------------------------------------------------------------------------
    // 零标志：结果为0时置1
    assign zero = (result == 32'd0);
    
    // 溢出标志：仅在加法或减法时有效
    assign overflow = (alu_ctrl == `ALU_ADD) ? add_overflow :
                      (alu_ctrl == `ALU_SUB) ? sub_overflow : 1'b0;

endmodule
