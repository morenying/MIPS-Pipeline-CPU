//==============================================================================
// MIPS CPU Top - 5级流水线CPU顶层模块
// 功能: 集成所有流水线阶段和控制单元
// 目标平台: Xilinx Artix-7 FPGA (xc7a35tcsg324-1)
//==============================================================================

`include "defines.vh"

module mips_cpu_top (
    input  wire        clk,            // 系统时钟
    input  wire        rst_n,          // 异步复位（低有效）
    
    // 调试接口
    output wire [31:0] debug_pc,       // 当前PC
    output wire [31:0] debug_inst,     // 当前指令
    output wire [31:0] debug_reg_data, // 调试寄存器数据
    output wire [4:0]  debug_reg_addr  // 调试寄存器地址
);

    //==========================================================================
    // 内部信号声明
    //==========================================================================
    
    //--------------------------------------------------------------------------
    // IF阶段信号
    //--------------------------------------------------------------------------
    wire [31:0] if_pc;
    wire [31:0] if_pc_plus4;
    wire [31:0] if_instruction;
    
    //--------------------------------------------------------------------------
    // IF/ID流水线寄存器输出
    //--------------------------------------------------------------------------
    wire [31:0] if_id_pc;
    wire [31:0] if_id_pc_plus4;
    wire [31:0] if_id_instruction;
    
    //--------------------------------------------------------------------------
    // ID阶段信号
    //--------------------------------------------------------------------------
    wire [5:0]  id_opcode;
    wire [4:0]  id_rs;
    wire [4:0]  id_rt;
    wire [4:0]  id_rd;
    wire [4:0]  id_shamt;
    wire [5:0]  id_funct;
    wire [15:0] id_immediate;
    wire [25:0] id_jump_addr;
    wire [31:0] id_read_data1;
    wire [31:0] id_read_data2;
    wire [31:0] id_imm_sign_ext;
    wire [31:0] id_imm_zero_ext;
    wire [31:0] id_branch_target;
    wire [31:0] id_jump_target;
    
    // ID阶段控制信号
    wire        id_reg_write;
    wire        id_reg_dst;
    wire [1:0]  id_alu_op;
    wire        id_alu_src;
    wire        id_mem_read;
    wire        id_mem_write;
    wire        id_mem_to_reg;
    wire        id_branch;
    wire        id_branch_ne;
    wire        id_jump;
    wire        id_jump_reg;
    wire        id_link;
    wire        id_mult_div_op;
    wire        id_mfhi_mflo;

    //--------------------------------------------------------------------------
    // ID/EX流水线寄存器输出
    //--------------------------------------------------------------------------
    wire [31:0] id_ex_pc_plus4;
    wire [31:0] id_ex_read_data1;
    wire [31:0] id_ex_read_data2;
    wire [31:0] id_ex_imm_extended;
    wire [4:0]  id_ex_rs;
    wire [4:0]  id_ex_rt;
    wire [4:0]  id_ex_rd;
    wire [4:0]  id_ex_shamt;
    wire [5:0]  id_ex_funct;
    wire [5:0]  id_ex_opcode;
    wire        id_ex_reg_write;
    wire        id_ex_mem_to_reg;
    wire        id_ex_mem_write;
    wire        id_ex_mem_read;
    wire        id_ex_alu_src;
    wire [1:0]  id_ex_alu_op;
    wire        id_ex_reg_dst;
    wire        id_ex_mult_div_op;
    wire        id_ex_mfhi_mflo;
    wire        id_ex_link;
    
    //--------------------------------------------------------------------------
    // EX阶段信号
    //--------------------------------------------------------------------------
    wire [31:0] ex_alu_result;
    wire        ex_zero_flag;
    wire [31:0] ex_write_data;
    wire [4:0]  ex_write_reg;
    wire [31:0] ex_mult_div_result;
    
    //--------------------------------------------------------------------------
    // EX/MEM流水线寄存器输出
    //--------------------------------------------------------------------------
    wire [31:0] ex_mem_alu_result;
    wire [31:0] ex_mem_write_data;
    wire [4:0]  ex_mem_write_reg;
    wire [31:0] ex_mem_pc_plus4;
    wire        ex_mem_reg_write;
    wire        ex_mem_mem_to_reg;
    wire        ex_mem_mem_write;
    wire        ex_mem_mem_read;
    wire        ex_mem_link;
    
    //--------------------------------------------------------------------------
    // MEM阶段信号
    //--------------------------------------------------------------------------
    wire [31:0] mem_read_data;
    
    //--------------------------------------------------------------------------
    // MEM/WB流水线寄存器输出
    //--------------------------------------------------------------------------
    wire [31:0] mem_wb_alu_result;
    wire [31:0] mem_wb_mem_data;
    wire [4:0]  mem_wb_write_reg;
    wire [31:0] mem_wb_pc_plus4;
    wire        mem_wb_reg_write;
    wire        mem_wb_mem_to_reg;
    wire        mem_wb_link;
    
    //--------------------------------------------------------------------------
    // WB阶段信号
    //--------------------------------------------------------------------------
    wire [31:0] wb_data;
    
    //--------------------------------------------------------------------------
    // 前推单元信号
    //--------------------------------------------------------------------------
    wire [1:0]  forward_a;
    wire [1:0]  forward_b;
    
    //--------------------------------------------------------------------------
    // 冒险检测单元信号
    //--------------------------------------------------------------------------
    wire        stall_if;
    wire        stall_id;
    wire        flush_if_id;
    wire        flush_id_ex;
    
    //--------------------------------------------------------------------------
    // 分支预测器信号
    //--------------------------------------------------------------------------
    wire        pred_taken;
    wire        pred_wrong;
    wire        branch_taken;
    wire [31:0] correct_pc;

    //==========================================================================
    // 分支判断逻辑
    //==========================================================================
    // 分支条件判断（在ID阶段进行）
    wire branch_equal;
    wire branch_not_equal;
    
    assign branch_equal     = (id_read_data1 == id_read_data2);
    assign branch_not_equal = (id_read_data1 != id_read_data2);
    
    // 实际分支结果
    // BEQ: id_branch=1, id_branch_ne=0, 相等时跳转
    // BNE: id_branch=1, id_branch_ne=1, 不等时跳转
    assign branch_taken = (id_branch && !id_branch_ne && branch_equal) || 
                          (id_branch && id_branch_ne && branch_not_equal);
    
    // 预测错误检测
    assign pred_wrong = id_branch && (pred_taken != branch_taken);
    
    // 正确的PC（预测错误时使用）
    assign correct_pc = branch_taken ? id_branch_target : if_id_pc_plus4;
    
    //==========================================================================
    // 立即数选择（符号扩展或零扩展）
    //==========================================================================
    wire [31:0] id_imm_extended;
    assign id_imm_extended = (id_opcode == `OP_ANDI || 
                              id_opcode == `OP_ORI  || 
                              id_opcode == `OP_XORI) ? id_imm_zero_ext : id_imm_sign_ext;
    
    //==========================================================================
    // IF阶段实例
    //==========================================================================
    if_stage u_if_stage (
        .clk            (clk),
        .rst_n          (rst_n),
        .stall          (stall_if),
        .flush          (flush_if_id),
        .branch_taken   (branch_taken),
        .branch_target  (id_branch_target),
        .jump           (id_jump),
        .jump_target    (id_jump_target),
        .jump_reg       (id_jump_reg),
        .jump_reg_target(id_read_data1),
        .pred_taken     (pred_taken),
        .pred_target    (id_branch_target),
        .pred_wrong     (pred_wrong),
        .correct_pc     (correct_pc),
        .pc             (if_pc),
        .pc_plus4       (if_pc_plus4),
        .instruction    (if_instruction)
    );
    
    //==========================================================================
    // IF/ID流水线寄存器
    //==========================================================================
    if_id_reg u_if_id_reg (
        .clk             (clk),
        .rst_n           (rst_n),
        .stall           (stall_id),
        .flush           (flush_if_id),
        .pc_in           (if_pc),
        .pc_plus4_in     (if_pc_plus4),
        .instruction_in  (if_instruction),
        .pc_out          (if_id_pc),
        .pc_plus4_out    (if_id_pc_plus4),
        .instruction_out (if_id_instruction)
    );
    
    //==========================================================================
    // ID阶段实例
    //==========================================================================
    id_stage u_id_stage (
        .clk           (clk),
        .rst_n         (rst_n),
        .instruction   (if_id_instruction),
        .pc_plus4      (if_id_pc_plus4),
        .wb_data       (wb_data),
        .wb_addr       (mem_wb_write_reg),
        .wb_en         (mem_wb_reg_write),
        .opcode        (id_opcode),
        .rs            (id_rs),
        .rt            (id_rt),
        .rd            (id_rd),
        .shamt         (id_shamt),
        .funct         (id_funct),
        .immediate     (id_immediate),
        .jump_addr     (id_jump_addr),
        .read_data1    (id_read_data1),
        .read_data2    (id_read_data2),
        .imm_sign_ext  (id_imm_sign_ext),
        .imm_zero_ext  (id_imm_zero_ext),
        .branch_target (id_branch_target),
        .jump_target   (id_jump_target),
        .reg_write     (id_reg_write),
        .reg_dst       (id_reg_dst),
        .alu_op        (id_alu_op),
        .alu_src       (id_alu_src),
        .mem_read      (id_mem_read),
        .mem_write     (id_mem_write),
        .mem_to_reg    (id_mem_to_reg),
        .branch        (id_branch),
        .branch_ne     (id_branch_ne),
        .jump          (id_jump),
        .jump_reg      (id_jump_reg),
        .link          (id_link),
        .mult_div_op   (id_mult_div_op),
        .mfhi_mflo     (id_mfhi_mflo)
    );

    //==========================================================================
    // ID/EX流水线寄存器
    //==========================================================================
    id_ex_reg u_id_ex_reg (
        .clk              (clk),
        .rst_n            (rst_n),
        .flush            (flush_id_ex),
        .pc_plus4_in      (if_id_pc_plus4),
        .read_data1_in    (id_read_data1),
        .read_data2_in    (id_read_data2),
        .imm_extended_in  (id_imm_extended),
        .rs_in            (id_rs),
        .rt_in            (id_rt),
        .rd_in            (id_rd),
        .shamt_in         (id_shamt),
        .funct_in         (id_funct),
        .opcode_in        (id_opcode),
        .reg_write_in     (id_reg_write),
        .mem_to_reg_in    (id_mem_to_reg),
        .mem_write_in     (id_mem_write),
        .mem_read_in      (id_mem_read),
        .alu_src_in       (id_alu_src),
        .alu_op_in        (id_alu_op),
        .reg_dst_in       (id_reg_dst),
        .mult_div_op_in   (id_mult_div_op),
        .mfhi_mflo_in     (id_mfhi_mflo),
        .pc_plus4_out     (id_ex_pc_plus4),
        .read_data1_out   (id_ex_read_data1),
        .read_data2_out   (id_ex_read_data2),
        .imm_extended_out (id_ex_imm_extended),
        .rs_out           (id_ex_rs),
        .rt_out           (id_ex_rt),
        .rd_out           (id_ex_rd),
        .shamt_out        (id_ex_shamt),
        .funct_out        (id_ex_funct),
        .opcode_out       (id_ex_opcode),
        .reg_write_out    (id_ex_reg_write),
        .mem_to_reg_out   (id_ex_mem_to_reg),
        .mem_write_out    (id_ex_mem_write),
        .mem_read_out     (id_ex_mem_read),
        .alu_src_out      (id_ex_alu_src),
        .alu_op_out       (id_ex_alu_op),
        .reg_dst_out      (id_ex_reg_dst),
        .mult_div_op_out  (id_ex_mult_div_op),
        .mfhi_mflo_out    (id_ex_mfhi_mflo)
    );
    
    // 添加link信号到ID/EX寄存器（简化处理）
    reg id_ex_link_reg;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            id_ex_link_reg <= 1'b0;
        else if (flush_id_ex)
            id_ex_link_reg <= 1'b0;
        else
            id_ex_link_reg <= id_link;
    end
    assign id_ex_link = id_ex_link_reg;
    
    //==========================================================================
    // EX阶段实例
    //==========================================================================
    ex_stage u_ex_stage (
        .clk             (clk),
        .rst_n           (rst_n),
        .read_data1      (id_ex_read_data1),
        .read_data2      (id_ex_read_data2),
        .imm_extended    (id_ex_imm_extended),
        .rs              (id_ex_rs),
        .rt              (id_ex_rt),
        .rd              (id_ex_rd),
        .shamt           (id_ex_shamt),
        .funct           (id_ex_funct),
        .opcode          (id_ex_opcode),
        .pc_plus4        (id_ex_pc_plus4),
        .alu_src         (id_ex_alu_src),
        .alu_op          (id_ex_alu_op),
        .reg_dst         (id_ex_reg_dst),
        .mult_div_op     (id_ex_mult_div_op),
        .mfhi_mflo       (id_ex_mfhi_mflo),
        .link            (id_ex_link),
        .ex_mem_data     (ex_mem_alu_result),
        .mem_wb_data     (wb_data),
        .forward_a       (forward_a),
        .forward_b       (forward_b),
        .alu_result      (ex_alu_result),
        .zero_flag       (ex_zero_flag),
        .write_data      (ex_write_data),
        .write_reg       (ex_write_reg),
        .mult_div_result (ex_mult_div_result)
    );

    //==========================================================================
    // EX/MEM流水线寄存器
    //==========================================================================
    ex_mem_reg u_ex_mem_reg (
        .clk            (clk),
        .rst_n          (rst_n),
        .alu_result_in  (ex_alu_result),
        .write_data_in  (ex_write_data),
        .write_reg_in   (ex_write_reg),
        .pc_plus4_in    (id_ex_pc_plus4),
        .reg_write_in   (id_ex_reg_write),
        .mem_to_reg_in  (id_ex_mem_to_reg),
        .mem_write_in   (id_ex_mem_write),
        .mem_read_in    (id_ex_mem_read),
        .link_in        (id_ex_link),
        .alu_result_out (ex_mem_alu_result),
        .write_data_out (ex_mem_write_data),
        .write_reg_out  (ex_mem_write_reg),
        .pc_plus4_out   (ex_mem_pc_plus4),
        .reg_write_out  (ex_mem_reg_write),
        .mem_to_reg_out (ex_mem_mem_to_reg),
        .mem_write_out  (ex_mem_mem_write),
        .mem_read_out   (ex_mem_mem_read),
        .link_out       (ex_mem_link)
    );
    
    //==========================================================================
    // MEM阶段实例
    //==========================================================================
    mem_stage u_mem_stage (
        .clk        (clk),
        .rst_n      (rst_n),
        .mem_write  (ex_mem_mem_write),
        .mem_read   (ex_mem_mem_read),
        .alu_result (ex_mem_alu_result),
        .write_data (ex_mem_write_data),
        .read_data  (mem_read_data)
    );
    
    //==========================================================================
    // MEM/WB流水线寄存器
    //==========================================================================
    mem_wb_reg u_mem_wb_reg (
        .clk            (clk),
        .rst_n          (rst_n),
        .alu_result_in  (ex_mem_alu_result),
        .mem_data_in    (mem_read_data),
        .write_reg_in   (ex_mem_write_reg),
        .pc_plus4_in    (ex_mem_pc_plus4),
        .reg_write_in   (ex_mem_reg_write),
        .mem_to_reg_in  (ex_mem_mem_to_reg),
        .link_in        (ex_mem_link),
        .alu_result_out (mem_wb_alu_result),
        .mem_data_out   (mem_wb_mem_data),
        .write_reg_out  (mem_wb_write_reg),
        .pc_plus4_out   (mem_wb_pc_plus4),
        .reg_write_out  (mem_wb_reg_write),
        .mem_to_reg_out (mem_wb_mem_to_reg),
        .link_out       (mem_wb_link)
    );
    
    //==========================================================================
    // WB阶段实例
    //==========================================================================
    wb_stage u_wb_stage (
        .mem_to_reg (mem_wb_mem_to_reg),
        .link       (mem_wb_link),
        .alu_result (mem_wb_alu_result),
        .mem_data   (mem_wb_mem_data),
        .pc_plus4   (mem_wb_pc_plus4),
        .wb_data    (wb_data)
    );

    //==========================================================================
    // 前推单元实例
    //==========================================================================
    forwarding_unit u_forwarding (
        .id_ex_rs         (id_ex_rs),
        .id_ex_rt         (id_ex_rt),
        .ex_mem_rd        (ex_mem_write_reg),
        .ex_mem_reg_write (ex_mem_reg_write),
        .mem_wb_rd        (mem_wb_write_reg),
        .mem_wb_reg_write (mem_wb_reg_write),
        .forward_a        (forward_a),
        .forward_b        (forward_b)
    );
    
    //==========================================================================
    // 冒险检测单元实例
    //==========================================================================
    hazard_detection_unit u_hazard (
        .if_id_rs       (id_rs),
        .if_id_rt       (id_rt),
        .id_ex_rt       (id_ex_rt),
        .id_ex_rd       (ex_write_reg),        // ID/EX阶段的目标寄存器
        .id_ex_mem_read (id_ex_mem_read),
        .id_ex_reg_write(id_ex_reg_write),     // ID/EX阶段的寄存器写信号
        .ex_mem_rd      (ex_mem_write_reg),    // EX/MEM阶段的目标寄存器
        .ex_mem_reg_write(ex_mem_reg_write),   // EX/MEM阶段的寄存器写信号
        .branch         (id_branch),
        .branch_taken   (branch_taken),
        .jump           (id_jump),
        .jump_reg       (id_jump_reg),
        .pred_taken     (pred_taken),
        .pred_wrong     (pred_wrong),
        .stall_if       (stall_if),
        .stall_id       (stall_id),
        .flush_if_id    (flush_if_id),
        .flush_id_ex    (flush_id_ex)
    );
    
    //==========================================================================
    // 分支预测器实例
    //==========================================================================
    branch_predictor u_branch_pred (
        .clk          (clk),
        .rst_n        (rst_n),
        .pred_pc      (if_pc),
        .pred_valid   (1'b1),
        .pred_taken   (pred_taken),
        .update_en    (id_branch),
        .update_pc    (if_id_pc),
        .actual_taken (branch_taken)
    );
    
    //==========================================================================
    // 调试输出
    //==========================================================================
    assign debug_pc       = if_pc;
    assign debug_inst     = if_instruction;
    assign debug_reg_data = wb_data;
    assign debug_reg_addr = mem_wb_write_reg;

endmodule
