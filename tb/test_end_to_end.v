//==============================================================================
// End-to-End Property Test - 端到端属性测试
// Property 12: 指令执行端到端正确性
// Validates: Requirements 1.1-1.7, 2.1-2.5
//==============================================================================

`timescale 1ns / 1ps

`include "defines.vh"

module test_end_to_end;

    //--------------------------------------------------------------------------
    // 参数定义
    //--------------------------------------------------------------------------
    parameter CLK_PERIOD = 20;
    parameter NUM_RANDOM_TESTS = 50;
    
    //--------------------------------------------------------------------------
    // 信号声明
    //--------------------------------------------------------------------------
    reg         clk;
    reg         rst_n;
    
    wire [31:0] debug_pc;
    wire [31:0] debug_inst;
    wire [31:0] debug_reg_data;
    wire [4:0]  debug_reg_addr;
    
    // 测试统计
    integer     test_pass;
    integer     test_fail;
    integer     i, j;
    integer     seed;
    
    // 随机测试数据
    reg  [31:0] rand_val1, rand_val2;
    reg  [4:0]  rand_shamt;
    reg  [15:0] rand_imm;
    
    //--------------------------------------------------------------------------
    // DUT实例化
    //--------------------------------------------------------------------------
    mips_cpu_top u_dut (
        .clk           (clk),
        .rst_n         (rst_n),
        .debug_pc      (debug_pc),
        .debug_inst    (debug_inst),
        .debug_reg_data(debug_reg_data),
        .debug_reg_addr(debug_reg_addr)
    );
    
    //--------------------------------------------------------------------------
    // 时钟生成
    //--------------------------------------------------------------------------
    initial begin
        clk = 1'b0;
        forever #(CLK_PERIOD/2) clk = ~clk;
    end
    
    //--------------------------------------------------------------------------
    // 测试任务
    //--------------------------------------------------------------------------
    task reset_cpu;
        begin
            rst_n = 1'b0;
            #(CLK_PERIOD * 2);
        end
    endtask
    
    task release_reset;
        begin
            #(CLK_PERIOD * 2);
            rst_n = 1'b1;
            @(posedge clk);
        end
    endtask
    
    task wait_cycles;
        input integer n;
        begin
            repeat(n) @(posedge clk);
        end
    endtask
    
    task clear_imem;
        begin
            for (i = 0; i < 64; i = i + 1) begin
                u_dut.u_if_stage.u_imem.mem[i] = 32'h00000000;
            end
        end
    endtask
    
    task clear_regs;
        begin
            for (i = 0; i < 32; i = i + 1) begin
                u_dut.u_id_stage.u_regfile.registers[i] = 32'h00000000;
            end
        end
    endtask
    
    // 清空分支预测器
    task clear_bht;
        begin
            for (i = 0; i < 64; i = i + 1) begin
                u_dut.u_branch_pred.bht[i] = 2'b01;  // WNT - 弱不跳转
            end
        end
    endtask
    
    // 清空数据存储器
    task clear_dmem;
        begin
            for (i = 0; i < 1024; i = i + 1) begin
                u_dut.u_mem_stage.u_dmem.mem[i] = 32'h00000000;
            end
        end
    endtask
    
    // 在复位期间加载指令并清空状态
    task load_and_reset;
        begin
            rst_n = 1'b0;
            clear_imem();
            clear_regs();
            clear_bht();
            clear_dmem();
            #(CLK_PERIOD * 2);
        end
    endtask
    
    task check_register;
        input [4:0]  reg_addr;
        input [31:0] expected;
        input [255:0] test_name;
        begin
            if (u_dut.u_id_stage.u_regfile.registers[reg_addr] == expected) begin
                $display("PASS: %s - $%0d = 0x%h", test_name, reg_addr, expected);
                test_pass = test_pass + 1;
            end
            else begin
                $display("FAIL: %s - $%0d = 0x%h (expected 0x%h)", 
                         test_name, reg_addr,
                         u_dut.u_id_stage.u_regfile.registers[reg_addr], expected);
                test_fail = test_fail + 1;
            end
        end
    endtask
    
    task check_memory;
        input [31:0] addr;
        input [31:0] expected;
        input [255:0] test_name;
        reg [31:0] mem_val;
        begin
            mem_val = u_dut.u_mem_stage.u_dmem.mem[addr[11:2]];
            if (mem_val == expected) begin
                $display("PASS: %s - Mem[0x%h] = 0x%h", test_name, addr, expected);
                test_pass = test_pass + 1;
            end
            else begin
                $display("FAIL: %s - Mem[0x%h] = 0x%h (expected 0x%h)",
                         test_name, addr, mem_val, expected);
                test_fail = test_fail + 1;
            end
        end
    endtask

    //--------------------------------------------------------------------------
    // 指令编码辅助函数
    //--------------------------------------------------------------------------
    function [31:0] encode_rtype;
        input [4:0]  rs, rt, rd;
        input [4:0]  shamt;
        input [5:0]  funct;
        begin
            encode_rtype = {6'b000000, rs, rt, rd, shamt, funct};
        end
    endfunction
    
    function [31:0] encode_itype;
        input [5:0]  opcode;
        input [4:0]  rs, rt;
        input [15:0] imm;
        begin
            encode_itype = {opcode, rs, rt, imm};
        end
    endfunction

    //--------------------------------------------------------------------------
    // 主测试流程
    //--------------------------------------------------------------------------
    initial begin
        test_pass = 0;
        test_fail = 0;
        seed = 13579;
        
        $display("========================================");
        $display("End-to-End Property Test");
        $display("Property 12: 指令执行端到端正确性");
        $display("Validates: Requirements 1.1-1.7, 2.1-2.5");
        $display("========================================");
        
        //======================================================================
        // Property 12.1: R-Type算术指令正确性
        // *For any* 有效的R-Type算术指令，执行结果应符合指令语义
        //======================================================================
        $display("\n=== Property 12.1: R-Type Arithmetic Instructions ===");
        
        //----------------------------------------------------------------------
        // ADD指令测试
        //----------------------------------------------------------------------
        $display("\n--- ADD Instruction ---");
        load_and_reset();
        
        // addi $t0, $zero, 100
        u_dut.u_if_stage.u_imem.mem[0] = encode_itype(`OP_ADDI, 5'd0, 5'd8, 16'd100);
        // addi $t1, $zero, 50
        u_dut.u_if_stage.u_imem.mem[1] = encode_itype(`OP_ADDI, 5'd0, 5'd9, 16'd50);
        // add $t2, $t0, $t1
        u_dut.u_if_stage.u_imem.mem[2] = encode_rtype(5'd8, 5'd9, 5'd10, 5'd0, `FUNCT_ADD);
        // nops
        u_dut.u_if_stage.u_imem.mem[3] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[4] = 32'h00000000;
        
        release_reset();
        wait_cycles(12);
        check_register(10, 32'd150, "ADD");
        
        //----------------------------------------------------------------------
        // SUB指令测试
        //----------------------------------------------------------------------
        $display("\n--- SUB Instruction ---");
        load_and_reset();
        
        // addi $t0, $zero, 200
        u_dut.u_if_stage.u_imem.mem[0] = encode_itype(`OP_ADDI, 5'd0, 5'd8, 16'd200);
        // addi $t1, $zero, 75
        u_dut.u_if_stage.u_imem.mem[1] = encode_itype(`OP_ADDI, 5'd0, 5'd9, 16'd75);
        // sub $t2, $t0, $t1
        u_dut.u_if_stage.u_imem.mem[2] = encode_rtype(5'd8, 5'd9, 5'd10, 5'd0, `FUNCT_SUB);
        u_dut.u_if_stage.u_imem.mem[3] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[4] = 32'h00000000;
        
        release_reset();
        wait_cycles(12);
        check_register(10, 32'd125, "SUB");
        
        //----------------------------------------------------------------------
        // AND/OR/XOR指令测试
        //----------------------------------------------------------------------
        $display("\n--- Logic Instructions ---");
        load_and_reset();
        
        // addi $t0, $zero, 0xFF
        u_dut.u_if_stage.u_imem.mem[0] = encode_itype(`OP_ADDI, 5'd0, 5'd8, 16'h00FF);
        // addi $t1, $zero, 0xF0
        u_dut.u_if_stage.u_imem.mem[1] = encode_itype(`OP_ADDI, 5'd0, 5'd9, 16'h00F0);
        // and $t2, $t0, $t1
        u_dut.u_if_stage.u_imem.mem[2] = encode_rtype(5'd8, 5'd9, 5'd10, 5'd0, `FUNCT_AND);
        // or $t3, $t0, $t1
        u_dut.u_if_stage.u_imem.mem[3] = encode_rtype(5'd8, 5'd9, 5'd11, 5'd0, `FUNCT_OR);
        // xor $t4, $t0, $t1
        u_dut.u_if_stage.u_imem.mem[4] = encode_rtype(5'd8, 5'd9, 5'd12, 5'd0, `FUNCT_XOR);
        u_dut.u_if_stage.u_imem.mem[5] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[6] = 32'h00000000;
        
        release_reset();
        wait_cycles(14);
        check_register(10, 32'h00F0, "AND");
        check_register(11, 32'h00FF, "OR");
        check_register(12, 32'h000F, "XOR");
        
        //----------------------------------------------------------------------
        // SLT指令测试
        //----------------------------------------------------------------------
        $display("\n--- SLT Instruction ---");
        load_and_reset();
        
        // addi $t0, $zero, 10
        u_dut.u_if_stage.u_imem.mem[0] = encode_itype(`OP_ADDI, 5'd0, 5'd8, 16'd10);
        // addi $t1, $zero, 20
        u_dut.u_if_stage.u_imem.mem[1] = encode_itype(`OP_ADDI, 5'd0, 5'd9, 16'd20);
        // slt $t2, $t0, $t1 (10 < 20 = 1)
        u_dut.u_if_stage.u_imem.mem[2] = encode_rtype(5'd8, 5'd9, 5'd10, 5'd0, `FUNCT_SLT);
        // slt $t3, $t1, $t0 (20 < 10 = 0)
        u_dut.u_if_stage.u_imem.mem[3] = encode_rtype(5'd9, 5'd8, 5'd11, 5'd0, `FUNCT_SLT);
        u_dut.u_if_stage.u_imem.mem[4] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[5] = 32'h00000000;
        
        release_reset();
        wait_cycles(14);
        check_register(10, 32'd1, "SLT (less)");
        check_register(11, 32'd0, "SLT (greater)");
        
        //======================================================================
        // Property 12.2: 移位指令正确性
        //======================================================================
        $display("\n=== Property 12.2: Shift Instructions ===");
        
        load_and_reset();
        
        // addi $t0, $zero, 0x80
        u_dut.u_if_stage.u_imem.mem[0] = encode_itype(`OP_ADDI, 5'd0, 5'd8, 16'h0080);
        // sll $t1, $t0, 4 (0x80 << 4 = 0x800)
        u_dut.u_if_stage.u_imem.mem[1] = encode_rtype(5'd0, 5'd8, 5'd9, 5'd4, `FUNCT_SLL);
        // srl $t2, $t0, 2 (0x80 >> 2 = 0x20)
        u_dut.u_if_stage.u_imem.mem[2] = encode_rtype(5'd0, 5'd8, 5'd10, 5'd2, `FUNCT_SRL);
        u_dut.u_if_stage.u_imem.mem[3] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[4] = 32'h00000000;
        
        release_reset();
        wait_cycles(12);
        check_register(9, 32'h0800, "SLL");
        check_register(10, 32'h0020, "SRL");
        
        //======================================================================
        // Property 12.3: I-Type指令正确性
        //======================================================================
        $display("\n=== Property 12.3: I-Type Instructions ===");
        
        //----------------------------------------------------------------------
        // ADDI/ADDIU测试
        //----------------------------------------------------------------------
        $display("\n--- ADDI/ADDIU Instructions ---");
        load_and_reset();
        
        // addi $t0, $zero, 1000
        u_dut.u_if_stage.u_imem.mem[0] = encode_itype(`OP_ADDI, 5'd0, 5'd8, 16'd1000);
        // addi $t1, $t0, -500 (使用负数立即数)
        u_dut.u_if_stage.u_imem.mem[1] = encode_itype(`OP_ADDI, 5'd8, 5'd9, 16'hFE0C);
        u_dut.u_if_stage.u_imem.mem[2] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[3] = 32'h00000000;
        
        release_reset();
        wait_cycles(10);
        check_register(8, 32'd1000, "ADDI positive");
        check_register(9, 32'd500, "ADDI negative");
        
        //----------------------------------------------------------------------
        // ANDI/ORI/XORI测试
        //----------------------------------------------------------------------
        $display("\n--- ANDI/ORI/XORI Instructions ---");
        load_and_reset();
        
        // addi $t0, $zero, 0xFFFF
        u_dut.u_if_stage.u_imem.mem[0] = encode_itype(`OP_ADDIU, 5'd0, 5'd8, 16'hFFFF);
        // andi $t1, $t0, 0x00FF
        u_dut.u_if_stage.u_imem.mem[1] = encode_itype(`OP_ANDI, 5'd8, 5'd9, 16'h00FF);
        // ori $t2, $zero, 0xABCD
        u_dut.u_if_stage.u_imem.mem[2] = encode_itype(`OP_ORI, 5'd0, 5'd10, 16'hABCD);
        u_dut.u_if_stage.u_imem.mem[3] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[4] = 32'h00000000;
        
        release_reset();
        wait_cycles(12);
        check_register(9, 32'h00FF, "ANDI");
        check_register(10, 32'h0000ABCD, "ORI");
        
        //----------------------------------------------------------------------
        // LUI测试
        //----------------------------------------------------------------------
        $display("\n--- LUI Instruction ---");
        load_and_reset();
        
        // lui $t0, 0x1234
        u_dut.u_if_stage.u_imem.mem[0] = encode_itype(`OP_LUI, 5'd0, 5'd8, 16'h1234);
        u_dut.u_if_stage.u_imem.mem[1] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[2] = 32'h00000000;
        
        release_reset();
        wait_cycles(10);
        check_register(8, 32'h12340000, "LUI");
        
        //======================================================================
        // Property 12.4: 存储器访问正确性 (LW/SW)
        //======================================================================
        $display("\n=== Property 12.4: Memory Access (LW/SW) ===");
        
        load_and_reset();
        
        // addi $t0, $zero, 0x5678
        u_dut.u_if_stage.u_imem.mem[0] = encode_itype(`OP_ADDIU, 5'd0, 5'd8, 16'h5678);
        // sw $t0, 0($zero)
        u_dut.u_if_stage.u_imem.mem[1] = encode_itype(`OP_SW, 5'd0, 5'd8, 16'd0);
        // lw $t1, 0($zero)
        u_dut.u_if_stage.u_imem.mem[2] = encode_itype(`OP_LW, 5'd0, 5'd9, 16'd0);
        u_dut.u_if_stage.u_imem.mem[3] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[4] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[5] = 32'h00000000;
        
        release_reset();
        wait_cycles(14);
        check_register(9, 32'h00005678, "LW after SW");
        
        //======================================================================
        // Property 12.5: 分支指令正确性 (BEQ/BNE)
        //======================================================================
        $display("\n=== Property 12.5: Branch Instructions ===");
        
        //----------------------------------------------------------------------
        // BEQ taken测试
        //----------------------------------------------------------------------
        $display("\n--- BEQ Taken ---");
        load_and_reset();
        
        // addi $t0, $zero, 5
        u_dut.u_if_stage.u_imem.mem[0] = encode_itype(`OP_ADDI, 5'd0, 5'd8, 16'd5);
        // addi $t1, $zero, 5
        u_dut.u_if_stage.u_imem.mem[1] = encode_itype(`OP_ADDI, 5'd0, 5'd9, 16'd5);
        // nop (等待数据写回)
        u_dut.u_if_stage.u_imem.mem[2] = 32'h00000000;
        // nop (等待数据写回)
        u_dut.u_if_stage.u_imem.mem[3] = 32'h00000000;
        // nop (等待数据写回)
        u_dut.u_if_stage.u_imem.mem[4] = 32'h00000000;
        // beq $t0, $t1, +2 (跳过2条指令)
        u_dut.u_if_stage.u_imem.mem[5] = encode_itype(`OP_BEQ, 5'd8, 5'd9, 16'd2);
        // addi $s0, $zero, 1 (should be skipped)
        u_dut.u_if_stage.u_imem.mem[6] = encode_itype(`OP_ADDI, 5'd0, 5'd16, 16'd1);
        // addi $s1, $zero, 2 (should be skipped)
        u_dut.u_if_stage.u_imem.mem[7] = encode_itype(`OP_ADDI, 5'd0, 5'd17, 16'd2);
        // addi $s2, $zero, 3 (should execute - target)
        u_dut.u_if_stage.u_imem.mem[8] = encode_itype(`OP_ADDI, 5'd0, 5'd18, 16'd3);
        u_dut.u_if_stage.u_imem.mem[9] = 32'h00000000;
        
        release_reset();
        wait_cycles(20);
        check_register(16, 32'd0, "BEQ skip $s0");
        check_register(17, 32'd0, "BEQ skip $s1");
        check_register(18, 32'd3, "BEQ target $s2");
        
        //----------------------------------------------------------------------
        // BNE taken测试
        //----------------------------------------------------------------------
        $display("\n--- BNE Taken ---");
        load_and_reset();
        
        // addi $t0, $zero, 5
        u_dut.u_if_stage.u_imem.mem[0] = encode_itype(`OP_ADDI, 5'd0, 5'd8, 16'd5);
        // addi $t1, $zero, 10
        u_dut.u_if_stage.u_imem.mem[1] = encode_itype(`OP_ADDI, 5'd0, 5'd9, 16'd10);
        // nop (avoid branch data hazard)
        u_dut.u_if_stage.u_imem.mem[2] = 32'h00000000;
        // bne $t0, $t1, +2
        u_dut.u_if_stage.u_imem.mem[3] = encode_itype(`OP_BNE, 5'd8, 5'd9, 16'd2);
        // addi $s0, $zero, 1 (should be skipped)
        u_dut.u_if_stage.u_imem.mem[4] = encode_itype(`OP_ADDI, 5'd0, 5'd16, 16'd1);
        // addi $s1, $zero, 2 (should be skipped)
        u_dut.u_if_stage.u_imem.mem[5] = encode_itype(`OP_ADDI, 5'd0, 5'd17, 16'd2);
        // addi $s2, $zero, 3 (should execute)
        u_dut.u_if_stage.u_imem.mem[6] = encode_itype(`OP_ADDI, 5'd0, 5'd18, 16'd3);
        u_dut.u_if_stage.u_imem.mem[7] = 32'h00000000;
        
        release_reset();
        wait_cycles(16);
        check_register(16, 32'd0, "BNE skip $s0");
        check_register(18, 32'd3, "BNE target $s2");
        
        //======================================================================
        // Property 12.6: 跳转指令正确性 (J/JAL)
        //======================================================================
        $display("\n=== Property 12.6: Jump Instructions ===");
        
        //----------------------------------------------------------------------
        // J指令测试
        //----------------------------------------------------------------------
        $display("\n--- J Instruction ---");
        load_and_reset();
        
        // addi $t0, $zero, 1
        u_dut.u_if_stage.u_imem.mem[0] = encode_itype(`OP_ADDI, 5'd0, 5'd8, 16'd1);
        // j 5 (jump to address 5*4 = 20)
        u_dut.u_if_stage.u_imem.mem[1] = {`OP_J, 26'd5};
        // addi $s0, $zero, 1 (should be skipped)
        u_dut.u_if_stage.u_imem.mem[2] = encode_itype(`OP_ADDI, 5'd0, 5'd16, 16'd1);
        // addi $s1, $zero, 2 (should be skipped)
        u_dut.u_if_stage.u_imem.mem[3] = encode_itype(`OP_ADDI, 5'd0, 5'd17, 16'd2);
        // addi $s2, $zero, 3 (should be skipped)
        u_dut.u_if_stage.u_imem.mem[4] = encode_itype(`OP_ADDI, 5'd0, 5'd18, 16'd3);
        // target: addi $s3, $zero, 4 (should execute)
        u_dut.u_if_stage.u_imem.mem[5] = encode_itype(`OP_ADDI, 5'd0, 5'd19, 16'd4);
        u_dut.u_if_stage.u_imem.mem[6] = 32'h00000000;
        
        release_reset();
        wait_cycles(16);
        check_register(16, 32'd0, "J skip $s0");
        check_register(17, 32'd0, "J skip $s1");
        check_register(18, 32'd0, "J skip $s2");
        check_register(19, 32'd4, "J target $s3");
        
        //======================================================================
        // Property 12.7: 数据前推正确性
        //======================================================================
        $display("\n=== Property 12.7: Data Forwarding ===");
        
        load_and_reset();
        
        // 连续依赖链测试
        // addi $t0, $zero, 1
        u_dut.u_if_stage.u_imem.mem[0] = encode_itype(`OP_ADDI, 5'd0, 5'd8, 16'd1);
        // add $t1, $t0, $t0 (需要前推)
        u_dut.u_if_stage.u_imem.mem[1] = encode_rtype(5'd8, 5'd8, 5'd9, 5'd0, `FUNCT_ADD);
        // add $t2, $t1, $t1 (需要前推)
        u_dut.u_if_stage.u_imem.mem[2] = encode_rtype(5'd9, 5'd9, 5'd10, 5'd0, `FUNCT_ADD);
        // add $t3, $t2, $t2 (需要前推)
        u_dut.u_if_stage.u_imem.mem[3] = encode_rtype(5'd10, 5'd10, 5'd11, 5'd0, `FUNCT_ADD);
        u_dut.u_if_stage.u_imem.mem[4] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[5] = 32'h00000000;
        
        release_reset();
        wait_cycles(14);
        check_register(8, 32'd1, "Forwarding chain $t0");
        check_register(9, 32'd2, "Forwarding chain $t1");
        check_register(10, 32'd4, "Forwarding chain $t2");
        check_register(11, 32'd8, "Forwarding chain $t3");
        
        //======================================================================
        // Property 12.8: Load-Use冒险处理
        //======================================================================
        $display("\n=== Property 12.8: Load-Use Hazard ===");
        
        load_and_reset();
        
        // addi $t0, $zero, 100
        u_dut.u_if_stage.u_imem.mem[0] = encode_itype(`OP_ADDI, 5'd0, 5'd8, 16'd100);
        // sw $t0, 0($zero)
        u_dut.u_if_stage.u_imem.mem[1] = encode_itype(`OP_SW, 5'd0, 5'd8, 16'd0);
        // lw $t1, 0($zero)
        u_dut.u_if_stage.u_imem.mem[2] = encode_itype(`OP_LW, 5'd0, 5'd9, 16'd0);
        // add $t2, $t1, $t1 (Load-Use hazard)
        u_dut.u_if_stage.u_imem.mem[3] = encode_rtype(5'd9, 5'd9, 5'd10, 5'd0, `FUNCT_ADD);
        u_dut.u_if_stage.u_imem.mem[4] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[5] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[6] = 32'h00000000;
        
        release_reset();
        wait_cycles(16);
        check_register(9, 32'd100, "Load-Use $t1");
        check_register(10, 32'd200, "Load-Use $t2");
        
        //----------------------------------------------------------------------
        // 测试结果汇总
        //----------------------------------------------------------------------
        $display("\n========================================");
        $display("Property Test Results Summary");
        $display("========================================");
        $display("PASSED: %0d", test_pass);
        $display("FAILED: %0d", test_fail);
        $display("Total:  %0d", test_pass + test_fail);
        $display("========================================");
        
        if (test_fail == 0)
            $display("ALL PROPERTY TESTS PASSED!");
        else
            $display("SOME PROPERTY TESTS FAILED!");
        
        #100;
        $finish;
    end
    
    //--------------------------------------------------------------------------
    // 波形输出
    //--------------------------------------------------------------------------
    initial begin
        $dumpfile("test_end_to_end.vcd");
        $dumpvars(0, test_end_to_end);
    end

endmodule
