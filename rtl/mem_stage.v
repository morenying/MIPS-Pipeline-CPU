//==============================================================================
// MEM Stage - 访存阶段
// 功能: 数据存储器读写
// 目标平台: Xilinx Artix-7 FPGA
//==============================================================================

`include "include/defines.vh"

module mem_stage (
    input  wire        clk,
    input  wire        rst_n,
    
    // 控制信号
    input  wire        mem_write,      // 存储器写使能
    input  wire        mem_read,       // 存储器读使能
    
    // 数据
    input  wire [31:0] alu_result,     // ALU结果（地址）
    input  wire [31:0] write_data,     // 写入数据
    
    // 输出
    output wire [31:0] read_data       // 读出数据
);

    //--------------------------------------------------------------------------
    // 数据存储器实例
    //--------------------------------------------------------------------------
    data_memory u_dmem (
        .clk        (clk),
        .mem_write  (mem_write),
        .mem_read   (mem_read),
        .addr       (alu_result),
        .write_data (write_data),
        .read_data  (read_data)
    );

endmodule
