//==============================================================================
// IF Stage - 取指阶段
// 功能: 管理PC，从指令存储器取指令
// 目标平台: Xilinx Artix-7 FPGA
//==============================================================================

`include "include/defines.vh"

module if_stage (
    input  wire        clk,
    input  wire        rst_n,
    
    // 流水线控制
    input  wire        stall,          // 停顿信号
    input  wire        flush,          // 冲刷信号
    
    // 分支/跳转控制
    input  wire        branch_taken,   // 分支跳转
    input  wire [31:0] branch_target,  // 分支目标地址
    input  wire        jump,           // J/JAL跳转
    input  wire [31:0] jump_target,    // 跳转目标地址
    input  wire        jump_reg,       // JR跳转
    input  wire [31:0] jump_reg_target,// JR目标地址
    
    // 分支预测
    input  wire        pred_taken,     // 预测跳转
    input  wire [31:0] pred_target,    // 预测目标地址
    input  wire        pred_wrong,     // 预测错误
    input  wire [31:0] correct_pc,     // 正确的PC（预测错误时使用）
    
    // 输出
    output reg  [31:0] pc,             // 当前PC
    output wire [31:0] pc_plus4,       // PC+4
    output wire [31:0] instruction     // 取出的指令
);

    //--------------------------------------------------------------------------
    // PC+4 计算
    //--------------------------------------------------------------------------
    assign pc_plus4 = pc + 32'd4;
    
    //--------------------------------------------------------------------------
    // 下一PC选择
    //--------------------------------------------------------------------------
    wire [31:0] next_pc;
    
    assign next_pc = pred_wrong    ? correct_pc :      // 预测错误，使用正确PC
                     jump_reg      ? jump_reg_target : // JR跳转
                     jump          ? jump_target :     // J/JAL跳转
                     branch_taken  ? branch_target :   // 分支跳转
                     pred_taken    ? pred_target :     // 预测跳转
                     pc_plus4;                         // 顺序执行

    //--------------------------------------------------------------------------
    // PC 寄存器
    //--------------------------------------------------------------------------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            pc <= `RST_PC;
        end
        else if (!stall) begin
            pc <= next_pc;
        end
        // stall时保持PC不变
    end
    
    //--------------------------------------------------------------------------
    // 指令存储器实例
    //--------------------------------------------------------------------------
    instruction_memory u_imem (
        .addr        (pc),
        .instruction (instruction)
    );

endmodule
