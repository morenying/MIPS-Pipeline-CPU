//==============================================================================
// EX Stage - 执行阶段
// 功能: ALU运算，乘除法运算，前推数据选择
// 目标平台: Xilinx Artix-7 FPGA
//==============================================================================

`include "include/defines.vh"

module ex_stage (
    input  wire        clk,
    input  wire        rst_n,
    
    // 来自ID/EX寄存器
    input  wire [31:0] read_data1,     // rs的值
    input  wire [31:0] read_data2,     // rt的值
    input  wire [31:0] imm_extended,   // 扩展后的立即数
    input  wire [4:0]  rs,
    input  wire [4:0]  rt,
    input  wire [4:0]  rd,
    input  wire [4:0]  shamt,
    input  wire [5:0]  funct,
    input  wire [5:0]  opcode,
    input  wire [31:0] pc_plus4,
    
    // 控制信号
    input  wire        alu_src,        // ALU源选择
    input  wire [1:0]  alu_op,         // ALU操作类型
    input  wire        reg_dst,        // 目标寄存器选择
    input  wire        mult_div_op,    // 乘除法操作
    input  wire        mfhi_mflo,      // MFHI/MFLO
    input  wire        link,           // JAL链接
    
    // 前推数据
    input  wire [31:0] ex_mem_data,    // EX/MEM前推数据
    input  wire [31:0] mem_wb_data,    // MEM/WB前推数据
    input  wire [1:0]  forward_a,      // 操作数A前推选择
    input  wire [1:0]  forward_b,      // 操作数B前推选择
    
    // 输出
    output wire [31:0] alu_result,     // ALU结果
    output wire        zero_flag,      // 零标志
    output wire [31:0] write_data,     // 存储器写数据
    output wire [4:0]  write_reg,      // 写回寄存器地址
    output wire [31:0] mult_div_result // 乘除法结果
);

    //--------------------------------------------------------------------------
    // 前推MUX - 操作数A
    //--------------------------------------------------------------------------
    reg [31:0] alu_operand_a;
    
    always @(*) begin
        case (forward_a)
            `FWD_NONE: alu_operand_a = read_data1;
            `FWD_WB:   alu_operand_a = mem_wb_data;
            `FWD_MEM:  alu_operand_a = ex_mem_data;
            default:   alu_operand_a = read_data1;
        endcase
    end
    
    //--------------------------------------------------------------------------
    // 前推MUX - 操作数B
    //--------------------------------------------------------------------------
    reg [31:0] forwarded_b;
    
    always @(*) begin
        case (forward_b)
            `FWD_NONE: forwarded_b = read_data2;
            `FWD_WB:   forwarded_b = mem_wb_data;
            `FWD_MEM:  forwarded_b = ex_mem_data;
            default:   forwarded_b = read_data2;
        endcase
    end
    
    //--------------------------------------------------------------------------
    // ALU源选择MUX
    //--------------------------------------------------------------------------
    wire [31:0] alu_operand_b;
    assign alu_operand_b = alu_src ? imm_extended : forwarded_b;
    
    // 存储器写数据（SW指令使用rt的值）
    assign write_data = forwarded_b;
    
    //--------------------------------------------------------------------------
    // 移位量选择
    // SLLV/SRLV/SRAV使用rs[4:0]，其他使用shamt
    //--------------------------------------------------------------------------
    wire [4:0] shift_amount;
    wire use_rs_shift;
    
    assign use_rs_shift = (funct == `FUNCT_SLLV) || 
                          (funct == `FUNCT_SRLV) || 
                          (funct == `FUNCT_SRAV);
    assign shift_amount = use_rs_shift ? alu_operand_a[4:0] : shamt;
    
    //--------------------------------------------------------------------------
    // ALU控制单元
    //--------------------------------------------------------------------------
    wire [3:0] alu_ctrl;
    
    alu_control u_alu_ctrl (
        .alu_op   (alu_op),
        .funct    (funct),
        .opcode   (opcode),
        .alu_ctrl (alu_ctrl)
    );
    
    //--------------------------------------------------------------------------
    // ALU实例
    //--------------------------------------------------------------------------
    wire [31:0] alu_out;
    wire        overflow;
    
    alu u_alu (
        .operand_a (alu_operand_a),
        .operand_b (alu_operand_b),
        .alu_ctrl  (alu_ctrl),
        .shamt     (shift_amount),
        .result    (alu_out),
        .zero      (zero_flag),
        .overflow  (overflow)
    );

    //--------------------------------------------------------------------------
    // 乘除法单元
    //--------------------------------------------------------------------------
    wire [2:0] muldiv_op;
    wire       muldiv_start;
    wire       muldiv_busy;
    wire       muldiv_done;
    
    // 乘除法操作码映射
    assign muldiv_op = (funct == `FUNCT_MULT)  ? `MULDIV_MULT  :
                       (funct == `FUNCT_MULTU) ? `MULDIV_MULTU :
                       (funct == `FUNCT_DIV)   ? `MULDIV_DIV   :
                       (funct == `FUNCT_DIVU)  ? `MULDIV_DIVU  :
                       (funct == `FUNCT_MFHI)  ? `MULDIV_MFHI  :
                       (funct == `FUNCT_MFLO)  ? `MULDIV_MFLO  :
                       `MULDIV_NOP;
    
    assign muldiv_start = mult_div_op;
    
    mult_div_unit u_muldiv (
        .clk       (clk),
        .rst_n     (rst_n),
        .operand_a (alu_operand_a),
        .operand_b (forwarded_b),
        .op        (muldiv_op),
        .start     (muldiv_start),
        .result    (mult_div_result),
        .busy      (muldiv_busy),
        .done      (muldiv_done)
    );
    
    //--------------------------------------------------------------------------
    // ALU结果选择
    // MFHI/MFLO使用乘除法单元结果
    //--------------------------------------------------------------------------
    assign alu_result = mfhi_mflo ? mult_div_result : alu_out;
    
    //--------------------------------------------------------------------------
    // 写回寄存器地址选择
    // R-type: rd
    // I-type: rt
    // JAL: $ra (31)
    //--------------------------------------------------------------------------
    assign write_reg = link    ? `REG_RA :
                       reg_dst ? rd : rt;

endmodule
