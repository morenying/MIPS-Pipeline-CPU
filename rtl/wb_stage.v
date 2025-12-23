//==============================================================================
// WB Stage - 写回阶段
// 功能: 选择写回数据源
// 目标平台: Xilinx Artix-7 FPGA
//==============================================================================

`include "include/defines.vh"

module wb_stage (
    // 控制信号
    input  wire        mem_to_reg,     // 数据来源选择
    input  wire        link,           // JAL链接标志
    
    // 数据输入
    input  wire [31:0] alu_result,     // ALU结果
    input  wire [31:0] mem_data,       // 存储器数据
    input  wire [31:0] pc_plus4,       // PC+4 (用于JAL)
    
    // 输出
    output wire [31:0] wb_data         // 写回数据
);

    //--------------------------------------------------------------------------
    // 写回数据选择
    // JAL: PC+4 (返回地址)
    // LW:  存储器数据
    // 其他: ALU结果
    //--------------------------------------------------------------------------
    assign wb_data = link      ? pc_plus4 :
                     mem_to_reg ? mem_data : alu_result;

endmodule
