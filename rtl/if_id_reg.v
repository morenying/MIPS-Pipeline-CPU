//==============================================================================
// IF/ID Pipeline Register - IF/ID流水线寄存器
// 功能: 在IF和ID阶段之间传递数据
// 目标平台: Xilinx Artix-7 FPGA
//==============================================================================

`include "include/defines.vh"

module if_id_reg (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        stall,         // 停顿信号
    input  wire        flush,         // 冲刷信号
    
    // IF阶段输入
    input  wire [31:0] pc_in,         // 当前PC
    input  wire [31:0] pc_plus4_in,   // PC+4
    input  wire [31:0] instruction_in,// 指令
    
    // ID阶段输出
    output reg  [31:0] pc_out,        // 当前PC
    output reg  [31:0] pc_plus4_out,  // PC+4
    output reg  [31:0] instruction_out// 指令
);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            // 异步复位
            pc_out          <= `RST_PC;
            pc_plus4_out    <= `RST_PC + 32'd4;
            instruction_out <= `NOP_INST;
        end
        else if (flush) begin
            // 冲刷：插入NOP
            pc_out          <= `RST_PC;
            pc_plus4_out    <= `RST_PC + 32'd4;
            instruction_out <= `NOP_INST;
        end
        else if (!stall) begin
            // 正常传递
            pc_out          <= pc_in;
            pc_plus4_out    <= pc_plus4_in;
            instruction_out <= instruction_in;
        end
        // stall时保持当前值
    end

endmodule
