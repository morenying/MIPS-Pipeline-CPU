//==============================================================================
// Multiplier/Divider Unit - 乘除法单元
// 功能: 执行32位乘法和除法运算，管理HI/LO寄存器
// 目标平台: Xilinx Artix-7 FPGA
//==============================================================================

`include "defines.vh"

module mult_div_unit (
    input  wire        clk,           // 时钟信号
    input  wire        rst_n,         // 异步复位（低有效）
    input  wire [31:0] operand_a,     // 操作数A (rs)
    input  wire [31:0] operand_b,     // 操作数B (rt)
    input  wire [2:0]  op,            // 操作类型
    input  wire        start,         // 开始信号
    output reg  [31:0] result,        // 结果（MFHI/MFLO）
    output wire        busy,          // 忙信号
    output wire        done           // 完成信号
);

    //--------------------------------------------------------------------------
    // HI/LO 寄存器
    //--------------------------------------------------------------------------
    reg [31:0] hi_reg;
    reg [31:0] lo_reg;
    
    //--------------------------------------------------------------------------
    // 乘法运算结果
    //--------------------------------------------------------------------------
    wire signed [63:0] mult_signed_result;
    wire        [63:0] mult_unsigned_result;
    
    // 有符号乘法
    assign mult_signed_result = $signed(operand_a) * $signed(operand_b);
    
    // 无符号乘法
    assign mult_unsigned_result = operand_a * operand_b;
    
    //--------------------------------------------------------------------------
    // 除法运算结果
    //--------------------------------------------------------------------------
    wire signed [31:0] signed_a;
    wire signed [31:0] signed_b;
    reg signed [31:0] div_signed_quotient;
    reg signed [31:0] div_signed_remainder;
    wire        [31:0] div_unsigned_quotient;
    wire        [31:0] div_unsigned_remainder;
    
    assign signed_a = operand_a;
    assign signed_b = operand_b;
    
    // 有符号除法（需要检查除数是否为0）
    always @(*) begin
        if (operand_b != 32'd0) begin
            div_signed_quotient  = signed_a / signed_b;
            div_signed_remainder = signed_a % signed_b;
        end
        else begin
            div_signed_quotient  = 32'sd0;
            div_signed_remainder = 32'sd0;
        end
    end
    
    // 无符号除法
    assign div_unsigned_quotient  = (operand_b != 32'd0) ? 
                                    (operand_a / operand_b) : 32'd0;
    assign div_unsigned_remainder = (operand_b != 32'd0) ? 
                                    (operand_a % operand_b) : 32'd0;

    //--------------------------------------------------------------------------
    // 状态机（简化版本，单周期完成）
    // 注：实际FPGA实现中，乘除法可能需要多周期
    //--------------------------------------------------------------------------
    reg operation_done;
    
    assign busy = 1'b0;  // 简化实现，单周期完成
    assign done = operation_done;
    
    //--------------------------------------------------------------------------
    // HI/LO 寄存器更新逻辑
    //--------------------------------------------------------------------------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            hi_reg <= 32'd0;
            lo_reg <= 32'd0;
            operation_done <= 1'b0;
        end
        else if (start) begin
            case (op)
                `MULDIV_MULT: begin
                    // 有符号乘法
                    hi_reg <= mult_signed_result[63:32];
                    lo_reg <= mult_signed_result[31:0];
                    operation_done <= 1'b1;
                end
                
                `MULDIV_MULTU: begin
                    // 无符号乘法
                    hi_reg <= mult_unsigned_result[63:32];
                    lo_reg <= mult_unsigned_result[31:0];
                    operation_done <= 1'b1;
                end
                
                `MULDIV_DIV: begin
                    // 有符号除法
                    if (operand_b != 32'd0) begin
                        hi_reg <= div_signed_remainder;
                        lo_reg <= div_signed_quotient;
                    end
                    // 除零时保持原值（MIPS未定义行为）
                    operation_done <= 1'b1;
                end
                
                `MULDIV_DIVU: begin
                    // 无符号除法
                    if (operand_b != 32'd0) begin
                        hi_reg <= div_unsigned_remainder;
                        lo_reg <= div_unsigned_quotient;
                    end
                    // 除零时保持原值
                    operation_done <= 1'b1;
                end
                
                default: begin
                    operation_done <= 1'b0;
                end
            endcase
        end
        else begin
            operation_done <= 1'b0;
        end
    end
    
    //--------------------------------------------------------------------------
    // MFHI/MFLO 结果输出
    //--------------------------------------------------------------------------
    always @(*) begin
        case (op)
            `MULDIV_MFHI: result = hi_reg;
            `MULDIV_MFLO: result = lo_reg;
            default:      result = 32'd0;
        endcase
    end

endmodule
