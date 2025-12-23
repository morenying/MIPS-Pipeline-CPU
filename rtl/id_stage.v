//==============================================================================
// ID Stage - 译码阶段
// 功能: 指令译码，寄存器读取，控制信号生成
// 目标平台: Xilinx Artix-7 FPGA
//==============================================================================

`include "include/defines.vh"

module id_stage (
    input  wire        clk,
    input  wire        rst_n,
    
    // 来自IF/ID寄存器
    input  wire [31:0] instruction,    // 指令
    input  wire [31:0] pc_plus4,       // PC+4
    
    // 写回接口
    input  wire [31:0] wb_data,        // 写回数据
    input  wire [4:0]  wb_addr,        // 写回寄存器地址
    input  wire        wb_en,          // 写回使能
    
    // 指令字段输出
    output wire [5:0]  opcode,         // 操作码
    output wire [4:0]  rs,             // 源寄存器1
    output wire [4:0]  rt,             // 源寄存器2
    output wire [4:0]  rd,             // 目标寄存器
    output wire [4:0]  shamt,          // 移位量
    output wire [5:0]  funct,          // 功能码
    output wire [15:0] immediate,      // 立即数
    output wire [25:0] jump_addr,      // 跳转地址
    
    // 寄存器读数据
    output wire [31:0] read_data1,     // rs的值
    output wire [31:0] read_data2,     // rt的值
    
    // 符号扩展后的立即数
    output wire [31:0] imm_sign_ext,   // 符号扩展
    output wire [31:0] imm_zero_ext,   // 零扩展
    
    // 分支/跳转目标地址
    output wire [31:0] branch_target,  // 分支目标
    output wire [31:0] jump_target,    // 跳转目标
    
    // 控制信号
    output wire        reg_write,
    output wire        reg_dst,
    output wire [1:0]  alu_op,
    output wire        alu_src,
    output wire        mem_read,
    output wire        mem_write,
    output wire        mem_to_reg,
    output wire        branch,
    output wire        branch_ne,
    output wire        jump,
    output wire        jump_reg,
    output wire        link,
    output wire        mult_div_op,
    output wire        mfhi_mflo
);

    //--------------------------------------------------------------------------
    // 指令字段解析
    //--------------------------------------------------------------------------
    assign opcode    = instruction[31:26];
    assign rs        = instruction[25:21];
    assign rt        = instruction[20:16];
    assign rd        = instruction[15:11];
    assign shamt     = instruction[10:6];
    assign funct     = instruction[5:0];
    assign immediate = instruction[15:0];
    assign jump_addr = instruction[25:0];
    
    //--------------------------------------------------------------------------
    // 立即数扩展
    //--------------------------------------------------------------------------
    // 符号扩展（用于ADDI, SLTI, LW, SW, BEQ, BNE等）
    assign imm_sign_ext = {{16{immediate[15]}}, immediate};
    
    // 零扩展（用于ANDI, ORI, XORI）
    assign imm_zero_ext = {16'b0, immediate};
    
    //--------------------------------------------------------------------------
    // 分支目标地址计算
    // branch_target = PC + 4 + (sign_ext(imm) << 2)
    //--------------------------------------------------------------------------
    assign branch_target = pc_plus4 + (imm_sign_ext << 2);
    
    //--------------------------------------------------------------------------
    // 跳转目标地址计算
    // jump_target = {PC[31:28], jump_addr, 2'b00}
    //--------------------------------------------------------------------------
    assign jump_target = {pc_plus4[31:28], jump_addr, 2'b00};
    
    //--------------------------------------------------------------------------
    // 寄存器堆实例
    //--------------------------------------------------------------------------
    register_file u_regfile (
        .clk        (clk),
        .rst_n      (rst_n),
        .read_addr1 (rs),
        .read_data1 (read_data1),
        .read_addr2 (rt),
        .read_data2 (read_data2),
        .write_en   (wb_en),
        .write_addr (wb_addr),
        .write_data (wb_data)
    );
    
    //--------------------------------------------------------------------------
    // 控制单元实例
    //--------------------------------------------------------------------------
    control_unit u_ctrl (
        .opcode      (opcode),
        .funct       (funct),
        .reg_write   (reg_write),
        .reg_dst     (reg_dst),
        .alu_op      (alu_op),
        .alu_src     (alu_src),
        .mem_read    (mem_read),
        .mem_write   (mem_write),
        .mem_to_reg  (mem_to_reg),
        .branch      (branch),
        .branch_ne   (branch_ne),
        .jump        (jump),
        .jump_reg    (jump_reg),
        .link        (link),
        .mult_div_op (mult_div_op),
        .mfhi_mflo   (mfhi_mflo)
    );

endmodule
