//==============================================================================
// ID/EX Pipeline Register - ID/EX流水线寄存器
// 功能: 在ID和EX阶段之间传递数据和控制信号
// 目标平台: Xilinx Artix-7 FPGA
//==============================================================================

`include "include/defines.vh"

module id_ex_reg (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        flush,         // 冲刷信号
    
    // 数据输入
    input  wire [31:0] pc_plus4_in,
    input  wire [31:0] read_data1_in,
    input  wire [31:0] read_data2_in,
    input  wire [31:0] imm_extended_in,
    input  wire [4:0]  rs_in,
    input  wire [4:0]  rt_in,
    input  wire [4:0]  rd_in,
    input  wire [4:0]  shamt_in,
    input  wire [5:0]  funct_in,
    input  wire [5:0]  opcode_in,
    
    // 控制信号输入
    input  wire        reg_write_in,
    input  wire        mem_to_reg_in,
    input  wire        mem_write_in,
    input  wire        mem_read_in,
    input  wire        alu_src_in,
    input  wire [1:0]  alu_op_in,
    input  wire        reg_dst_in,
    input  wire        mult_div_op_in,
    input  wire        mfhi_mflo_in,
    
    // 数据输出
    output reg  [31:0] pc_plus4_out,
    output reg  [31:0] read_data1_out,
    output reg  [31:0] read_data2_out,
    output reg  [31:0] imm_extended_out,
    output reg  [4:0]  rs_out,
    output reg  [4:0]  rt_out,
    output reg  [4:0]  rd_out,
    output reg  [4:0]  shamt_out,
    output reg  [5:0]  funct_out,
    output reg  [5:0]  opcode_out,
    
    // 控制信号输出
    output reg         reg_write_out,
    output reg         mem_to_reg_out,
    output reg         mem_write_out,
    output reg         mem_read_out,
    output reg         alu_src_out,
    output reg  [1:0]  alu_op_out,
    output reg         reg_dst_out,
    output reg         mult_div_op_out,
    output reg         mfhi_mflo_out
);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            // 异步复位
            pc_plus4_out     <= 32'd0;
            read_data1_out   <= 32'd0;
            read_data2_out   <= 32'd0;
            imm_extended_out <= 32'd0;
            rs_out           <= 5'd0;
            rt_out           <= 5'd0;
            rd_out           <= 5'd0;
            shamt_out        <= 5'd0;
            funct_out        <= 6'd0;
            opcode_out       <= 6'd0;
            reg_write_out    <= 1'b0;
            mem_to_reg_out   <= 1'b0;
            mem_write_out    <= 1'b0;
            mem_read_out     <= 1'b0;
            alu_src_out      <= 1'b0;
            alu_op_out       <= 2'b00;
            reg_dst_out      <= 1'b0;
            mult_div_op_out  <= 1'b0;
            mfhi_mflo_out    <= 1'b0;
        end
        else if (flush) begin
            // 冲刷：清除控制信号（插入气泡）
            pc_plus4_out     <= 32'd0;
            read_data1_out   <= 32'd0;
            read_data2_out   <= 32'd0;
            imm_extended_out <= 32'd0;
            rs_out           <= 5'd0;
            rt_out           <= 5'd0;
            rd_out           <= 5'd0;
            shamt_out        <= 5'd0;
            funct_out        <= 6'd0;
            opcode_out       <= 6'd0;
            reg_write_out    <= 1'b0;
            mem_to_reg_out   <= 1'b0;
            mem_write_out    <= 1'b0;
            mem_read_out     <= 1'b0;
            alu_src_out      <= 1'b0;
            alu_op_out       <= 2'b00;
            reg_dst_out      <= 1'b0;
            mult_div_op_out  <= 1'b0;
            mfhi_mflo_out    <= 1'b0;
        end
        else begin
            // 正常传递
            pc_plus4_out     <= pc_plus4_in;
            read_data1_out   <= read_data1_in;
            read_data2_out   <= read_data2_in;
            imm_extended_out <= imm_extended_in;
            rs_out           <= rs_in;
            rt_out           <= rt_in;
            rd_out           <= rd_in;
            shamt_out        <= shamt_in;
            funct_out        <= funct_in;
            opcode_out       <= opcode_in;
            reg_write_out    <= reg_write_in;
            mem_to_reg_out   <= mem_to_reg_in;
            mem_write_out    <= mem_write_in;
            mem_read_out     <= mem_read_in;
            alu_src_out      <= alu_src_in;
            alu_op_out       <= alu_op_in;
            reg_dst_out      <= reg_dst_in;
            mult_div_op_out  <= mult_div_op_in;
            mfhi_mflo_out    <= mfhi_mflo_in;
        end
    end

endmodule
