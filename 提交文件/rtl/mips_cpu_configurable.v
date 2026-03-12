//==============================================================================
// MIPS CPU Configurable - 可配置前推的5级流水线CPU
// ENABLE_FORWARDING=1: 启用前推，只有load-use需要stall
// ENABLE_FORWARDING=0: 禁用前推，所有RAW冒险都需要stall
//==============================================================================

`ifndef SIMULATION
`include "defines.vh"
`endif

module mips_cpu_configurable #(
    parameter ENABLE_FORWARDING = 1
)(
    input  wire        clk,
    input  wire        rst_n,
    output wire [31:0] debug_pc,
    output wire [31:0] debug_inst,
    output wire [31:0] debug_reg_data,
    output wire [4:0]  debug_reg_addr,
    output reg  [31:0] cycle_count,
    output reg  [31:0] inst_count,
    output reg         program_done
);

    //==========================================================================
    // 独立的指令存储器（每个CPU实例有自己的副本）
    //==========================================================================
    reg [31:0] imem [0:63];
    
    initial begin
        // 数据冒险测试程序（大量连续RAW冒险）
        imem[0]  = 32'h2001000A;  // addi $1, $0, 10
        imem[1]  = 32'h20220014;  // addi $2, $1, 20      (RAW: $1)
        imem[2]  = 32'h00221820;  // add $3, $1, $2       (RAW: $2)
        imem[3]  = 32'h00612022;  // sub $4, $3, $1       (RAW: $3)
        imem[4]  = 32'h00822824;  // and $5, $4, $2       (RAW: $4)
        imem[5]  = 32'h00A33025;  // or $6, $5, $3        (RAW: $5)
        imem[6]  = 32'h00063880;  // sll $7, $6, 2        (RAW: $6)
        imem[7]  = 32'h00074042;  // srl $8, $7, 1        (RAW: $7)
        imem[8]  = 32'h21090005;  // addi $9, $8, 5       (RAW: $8)
        imem[9]  = 32'h01215020;  // add $10, $9, $1      (RAW: $9)
        imem[10] = 32'h01425822;  // sub $11, $10, $2     (RAW: $10)
        imem[11] = 32'h216C0001;  // addi $12, $11, 1     (RAW: $11)
        imem[12] = 32'h018C6820;  // add $13, $12, $12    (RAW: $12)
        imem[13] = 32'h01A17022;  // sub $14, $13, $1     (RAW: $13)
        imem[14] = 32'h21CF0064;  // addi $15, $14, 100   (RAW: $14)
        imem[15] = 32'h01E28020;  // add $16, $15, $2     (RAW: $15)
        imem[16] = 32'h22100001;  // addi $16, $16, 1     (RAW: $16)
        imem[17] = 32'h22100001;  // addi $16, $16, 1     (RAW: $16)
        imem[18] = 32'h22100001;  // addi $16, $16, 1     (RAW: $16)
        imem[19] = 32'h22100001;  // addi $16, $16, 1     (RAW: $16)
        imem[20] = 32'hFFFFFFFF;  // 结束标记
    end

    //==========================================================================
    // 寄存器和存储器
    //==========================================================================
    reg [31:0] pc;
    reg [31:0] regs [0:31];
    reg [31:0] dmem [0:63];
    integer i;
    initial begin
        for (i = 0; i < 32; i = i + 1) regs[i] = 0;
        for (i = 0; i < 64; i = i + 1) dmem[i] = 0;
    end

    wire [31:0] instruction = imem[pc[7:2]];
    wire is_end = (instruction == 32'hFFFFFFFF);

    //==========================================================================
    // 流水线寄存器
    //==========================================================================
    reg [31:0] if_id_inst;
    reg [31:0] id_ex_a, id_ex_b, id_ex_imm;
    reg [4:0]  id_ex_rs, id_ex_rt, id_ex_rd;
    reg [5:0]  id_ex_op, id_ex_funct;
    reg        id_ex_reg_write;
    reg [31:0] ex_mem_result;
    reg [4:0]  ex_mem_rd;
    reg        ex_mem_reg_write;
    reg [31:0] mem_wb_result;
    reg [4:0]  mem_wb_rd;
    reg        mem_wb_reg_write;

    //==========================================================================
    // 指令解码
    //==========================================================================
    wire [5:0]  opcode = if_id_inst[31:26];
    wire [4:0]  rs = if_id_inst[25:21];
    wire [4:0]  rt = if_id_inst[20:16];
    wire [4:0]  rd = if_id_inst[15:11];
    wire [5:0]  funct = if_id_inst[5:0];
    wire [15:0] imm = if_id_inst[15:0];
    wire [31:0] sign_ext_imm = {{16{imm[15]}}, imm};
    wire is_rtype = (opcode == 6'b000000);
    wire is_addi  = (opcode == 6'b001000);
    wire writes_reg = is_rtype || is_addi;

    //==========================================================================
    // 冒险检测（关键区别！）
    //==========================================================================
    // EX阶段的目标寄存器
    wire ex_writes = id_ex_reg_write && (id_ex_rd != 0);
    wire mem_writes = ex_mem_reg_write && (ex_mem_rd != 0);
    wire wb_writes = mem_wb_reg_write && (mem_wb_rd != 0);
    
    // RAW冒险检测
    wire ex_hazard_rs  = ex_writes && (id_ex_rd == rs);
    wire ex_hazard_rt  = ex_writes && (id_ex_rd == rt);
    wire mem_hazard_rs = mem_writes && (ex_mem_rd == rs);
    wire mem_hazard_rt = mem_writes && (ex_mem_rd == rt);
    wire wb_hazard_rs  = wb_writes && (mem_wb_rd == rs);
    wire wb_hazard_rt  = wb_writes && (mem_wb_rd == rt);
    
    // stall信号：无前推时所有RAW都要stall，有前推时不需要stall（除了load-use）
    wire stall_no_fwd = ex_hazard_rs || ex_hazard_rt || 
                        mem_hazard_rs || mem_hazard_rt ||
                        wb_hazard_rs || wb_hazard_rt;
    wire stall = ENABLE_FORWARDING ? 1'b0 : stall_no_fwd;

    //==========================================================================
    // 前推逻辑
    //==========================================================================
    wire [1:0] forward_a = (ENABLE_FORWARDING && ex_writes && id_ex_rd == id_ex_rs) ? 2'b10 :
                           (ENABLE_FORWARDING && mem_writes && ex_mem_rd == id_ex_rs) ? 2'b01 : 2'b00;
    wire [1:0] forward_b = (ENABLE_FORWARDING && ex_writes && id_ex_rd == id_ex_rt) ? 2'b10 :
                           (ENABLE_FORWARDING && mem_writes && ex_mem_rd == id_ex_rt) ? 2'b01 : 2'b00;

    //==========================================================================
    // ALU
    //==========================================================================
    wire [31:0] alu_a_fwd = (forward_a == 2'b10) ? ex_mem_result :
                            (forward_a == 2'b01) ? mem_wb_result : id_ex_a;
    wire [31:0] alu_b_fwd = (forward_b == 2'b10) ? ex_mem_result :
                            (forward_b == 2'b01) ? mem_wb_result : id_ex_b;
    wire [31:0] alu_b = (id_ex_op != 0) ? id_ex_imm : alu_b_fwd;
    
    reg [31:0] alu_result;
    always @(*) begin
        if (id_ex_op == 0) begin
            case (id_ex_funct)
                6'b100000: alu_result = alu_a_fwd + alu_b_fwd;  // add
                6'b100010: alu_result = alu_a_fwd - alu_b_fwd;  // sub
                6'b100100: alu_result = alu_a_fwd & alu_b_fwd;  // and
                6'b100101: alu_result = alu_a_fwd | alu_b_fwd;  // or
                6'b000000: alu_result = alu_b_fwd << id_ex_imm[10:6]; // sll
                6'b000010: alu_result = alu_b_fwd >> id_ex_imm[10:6]; // srl
                default:   alu_result = 0;
            endcase
        end else begin
            alu_result = alu_a_fwd + id_ex_imm;  // addi
        end
    end

    //==========================================================================
    // 流水线执行
    //==========================================================================
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            pc <= 0;
            if_id_inst <= 0;
            id_ex_a <= 0; id_ex_b <= 0; id_ex_imm <= 0;
            id_ex_rs <= 0; id_ex_rt <= 0; id_ex_rd <= 0;
            id_ex_op <= 0; id_ex_funct <= 0; id_ex_reg_write <= 0;
            ex_mem_result <= 0; ex_mem_rd <= 0; ex_mem_reg_write <= 0;
            mem_wb_result <= 0; mem_wb_rd <= 0; mem_wb_reg_write <= 0;
            cycle_count <= 0;
            inst_count <= 0;
            program_done <= 0;
        end else if (!program_done) begin
            cycle_count <= cycle_count + 1;
            
            if (is_end) begin
                program_done <= 1;
            end else if (stall) begin
                // Stall: 插入气泡，不更新PC
                id_ex_reg_write <= 0;
                id_ex_rd <= 0;
                // EX->MEM->WB继续流动
                ex_mem_result <= alu_result;
                ex_mem_rd <= id_ex_rd;
                ex_mem_reg_write <= id_ex_reg_write;
                mem_wb_result <= ex_mem_result;
                mem_wb_rd <= ex_mem_rd;
                mem_wb_reg_write <= ex_mem_reg_write;
                if (mem_wb_reg_write && mem_wb_rd != 0)
                    regs[mem_wb_rd] <= mem_wb_result;
            end else begin
                // 正常执行
                // IF
                pc <= pc + 4;
                if_id_inst <= instruction;
                if (instruction != 0 && instruction != 32'hFFFFFFFF)
                    inst_count <= inst_count + 1;
                
                // ID
                id_ex_a <= regs[rs];
                id_ex_b <= regs[rt];
                id_ex_imm <= sign_ext_imm;
                id_ex_rs <= rs;
                id_ex_rt <= rt;
                id_ex_rd <= is_rtype ? rd : rt;
                id_ex_op <= opcode;
                id_ex_funct <= funct;
                id_ex_reg_write <= writes_reg;
                
                // EX
                ex_mem_result <= alu_result;
                ex_mem_rd <= id_ex_rd;
                ex_mem_reg_write <= id_ex_reg_write;
                
                // MEM (no memory ops in this test)
                mem_wb_result <= ex_mem_result;
                mem_wb_rd <= ex_mem_rd;
                mem_wb_reg_write <= ex_mem_reg_write;
                
                // WB
                if (mem_wb_reg_write && mem_wb_rd != 0)
                    regs[mem_wb_rd] <= mem_wb_result;
            end
        end
    end

    assign debug_pc = pc;
    assign debug_inst = instruction;
    assign debug_reg_data = mem_wb_result;
    assign debug_reg_addr = mem_wb_rd;

endmodule
