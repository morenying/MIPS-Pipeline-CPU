//==============================================================================
// EX/MEM Pipeline Register - EX/MEM流水线寄存器
// 功能: 在EX和MEM阶段之间传递数据和控制信号
// 目标平台: Xilinx Artix-7 FPGA
//==============================================================================

`include "include/defines.vh"

module ex_mem_reg (
    input  wire        clk,
    input  wire        rst_n,
    
    // 数据输入
    input  wire [31:0] alu_result_in,
    input  wire [31:0] write_data_in,  // 存储器写数据 (rt的值)
    input  wire [4:0]  write_reg_in,   // 写回寄存器地址
    input  wire [31:0] pc_plus4_in,    // PC+4 (用于JAL)
    
    // 控制信号输入
    input  wire        reg_write_in,
    input  wire        mem_to_reg_in,
    input  wire        mem_write_in,
    input  wire        mem_read_in,
    input  wire        link_in,        // JAL链接标志
    
    // 数据输出
    output reg  [31:0] alu_result_out,
    output reg  [31:0] write_data_out,
    output reg  [4:0]  write_reg_out,
    output reg  [31:0] pc_plus4_out,
    
    // 控制信号输出
    output reg         reg_write_out,
    output reg         mem_to_reg_out,
    output reg         mem_write_out,
    output reg         mem_read_out,
    output reg         link_out
);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            // 异步复位
            alu_result_out <= 32'd0;
            write_data_out <= 32'd0;
            write_reg_out  <= 5'd0;
            pc_plus4_out   <= 32'd0;
            reg_write_out  <= 1'b0;
            mem_to_reg_out <= 1'b0;
            mem_write_out  <= 1'b0;
            mem_read_out   <= 1'b0;
            link_out       <= 1'b0;
        end
        else begin
            // 正常传递
            alu_result_out <= alu_result_in;
            write_data_out <= write_data_in;
            write_reg_out  <= write_reg_in;
            pc_plus4_out   <= pc_plus4_in;
            reg_write_out  <= reg_write_in;
            mem_to_reg_out <= mem_to_reg_in;
            mem_write_out  <= mem_write_in;
            mem_read_out   <= mem_read_in;
            link_out       <= link_in;
        end
    end

endmodule
