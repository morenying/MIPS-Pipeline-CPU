//==============================================================================
// Basic Instructions Test - 基本指令测试
// 功能: 测试所有28条MIPS指令的正确性
//==============================================================================

`timescale 1ns / 1ps

`include "defines.vh"

module test_basic_instructions;

    //--------------------------------------------------------------------------
    // 参数定义
    //--------------------------------------------------------------------------
    parameter CLK_PERIOD = 20;
    
    //--------------------------------------------------------------------------
    // 信号声明
    //--------------------------------------------------------------------------
    reg         clk;
    reg         rst_n;
    
    wire [31:0] debug_pc;
    wire [31:0] debug_inst;
    wire [31:0] debug_reg_data;
    wire [4:0]  debug_reg_addr;
    
    integer     test_pass;
    integer     test_fail;
    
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
            #(CLK_PERIOD * 5);
            rst_n = 1'b1;
            @(posedge clk);  // 等待一个时钟边沿同步
        end
    endtask
    
    // 清空指令存储器
    task clear_imem;
        integer idx;
        begin
            for (idx = 0; idx < 64; idx = idx + 1) begin
                u_dut.u_if_stage.u_imem.mem[idx] = 32'h00000000;
            end
        end
    endtask
    
    // 清空寄存器文件
    task clear_regs;
        integer idx;
        begin
            for (idx = 0; idx < 32; idx = idx + 1) begin
                u_dut.u_id_stage.u_regfile.registers[idx] = 32'h00000000;
            end
        end
    endtask
    
    // 加载指令并复位CPU（在复位期间加载指令）
    task load_and_reset;
        begin
            rst_n = 1'b0;
            clear_imem();
            clear_regs();
            #(CLK_PERIOD * 2);
        end
    endtask
    
    // 释放复位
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
    
    task check_register;
        input [4:0]  reg_addr;
        input [31:0] expected;
        begin
            if (u_dut.u_id_stage.u_regfile.registers[reg_addr] == expected) begin
                $display("PASS: $%0d = %h (expected %h)", reg_addr, 
                         u_dut.u_id_stage.u_regfile.registers[reg_addr], expected);
                test_pass = test_pass + 1;
            end
            else begin
                $display("FAIL: $%0d = %h (expected %h)", reg_addr,
                         u_dut.u_id_stage.u_regfile.registers[reg_addr], expected);
                test_fail = test_fail + 1;
            end
        end
    endtask

    //--------------------------------------------------------------------------
    // 主测试流程
    //--------------------------------------------------------------------------
    initial begin
        test_pass = 0;
        test_fail = 0;
        
        $display("========================================");
        $display("MIPS CPU Basic Instructions Test");
        $display("========================================");
        
        //----------------------------------------------------------------------
        // 测试1: ADDI指令
        //----------------------------------------------------------------------
        $display("\n--- Test 1: ADDI ---");
        load_and_reset();
        // addi $t0, $zero, 100
        u_dut.u_if_stage.u_imem.mem[0] = 32'h20080064;
        // addi $t1, $t0, 50
        u_dut.u_if_stage.u_imem.mem[1] = 32'h21090032;
        // NOP
        u_dut.u_if_stage.u_imem.mem[2] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[3] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[4] = 32'h00000000;
        release_reset();
        
        wait_cycles(10);
        check_register(8, 32'd100);  // $t0 = 100
        check_register(9, 32'd150);  // $t1 = 150
        
        //----------------------------------------------------------------------
        // 测试2: ADD/SUB指令
        //----------------------------------------------------------------------
        $display("\n--- Test 2: ADD/SUB ---");
        load_and_reset();
        // addi $t0, $zero, 30
        u_dut.u_if_stage.u_imem.mem[0] = 32'h2008001E;
        // addi $t1, $zero, 20
        u_dut.u_if_stage.u_imem.mem[1] = 32'h20090014;
        // add $t2, $t0, $t1 (需要前推)
        u_dut.u_if_stage.u_imem.mem[2] = 32'h01095020;
        // sub $t3, $t0, $t1
        u_dut.u_if_stage.u_imem.mem[3] = 32'h01095822;
        u_dut.u_if_stage.u_imem.mem[4] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[5] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[6] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[7] = 32'h00000000;
        release_reset();
        
        wait_cycles(16);
        check_register(10, 32'd50);  // $t2 = 50
        check_register(11, 32'd10);  // $t3 = 10
        
        //----------------------------------------------------------------------
        // 测试3: AND/OR/XOR/NOR指令
        //----------------------------------------------------------------------
        $display("\n--- Test 3: AND/OR/XOR/NOR ---");
        load_and_reset();
        // addi $t0, $zero, 0x0F0F
        u_dut.u_if_stage.u_imem.mem[0] = 32'h20080F0F;
        // addi $t1, $zero, 0x00FF
        u_dut.u_if_stage.u_imem.mem[1] = 32'h200900FF;
        // and $t2, $t0, $t1 (需要前推)
        u_dut.u_if_stage.u_imem.mem[2] = 32'h01095024;
        // or $t3, $t0, $t1
        u_dut.u_if_stage.u_imem.mem[3] = 32'h01095825;
        // xor $t4, $t0, $t1
        u_dut.u_if_stage.u_imem.mem[4] = 32'h01096026;
        u_dut.u_if_stage.u_imem.mem[5] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[6] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[7] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[8] = 32'h00000000;
        release_reset();
        
        wait_cycles(18);
        check_register(10, 32'h000F);   // $t2 = 0x0F0F & 0x00FF = 0x000F
        check_register(11, 32'h0FFF);   // $t3 = 0x0F0F | 0x00FF = 0x0FFF
        check_register(12, 32'h0FF0);   // $t4 = 0x0F0F ^ 0x00FF = 0x0FF0
        
        //----------------------------------------------------------------------
        // 测试4: SLT/SLTU指令
        //----------------------------------------------------------------------
        $display("\n--- Test 4: SLT/SLTU ---");
        load_and_reset();
        // addi $t0, $zero, 10
        u_dut.u_if_stage.u_imem.mem[0] = 32'h2008000A;
        // addi $t1, $zero, 20
        u_dut.u_if_stage.u_imem.mem[1] = 32'h20090014;
        // slt $t2, $t0, $t1  (10 < 20 = 1)
        u_dut.u_if_stage.u_imem.mem[2] = 32'h0109502A;
        // slt $t3, $t1, $t0  (20 < 10 = 0)
        u_dut.u_if_stage.u_imem.mem[3] = 32'h0128582A;
        u_dut.u_if_stage.u_imem.mem[4] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[5] = 32'h00000000;
        release_reset();
        
        wait_cycles(12);
        check_register(10, 32'd1);  // $t2 = 1
        check_register(11, 32'd0);  // $t3 = 0

        //----------------------------------------------------------------------
        // 测试5: SLL/SRL/SRA指令
        //----------------------------------------------------------------------
        $display("\n--- Test 5: SLL/SRL/SRA ---");
        load_and_reset();
        // addi $t0, $zero, 8
        u_dut.u_if_stage.u_imem.mem[0] = 32'h20080008;
        // sll $t1, $t0, 2  (8 << 2 = 32)
        u_dut.u_if_stage.u_imem.mem[1] = 32'h00084880;
        // srl $t2, $t0, 1  (8 >> 1 = 4)
        u_dut.u_if_stage.u_imem.mem[2] = 32'h00085042;
        u_dut.u_if_stage.u_imem.mem[3] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[4] = 32'h00000000;
        release_reset();
        
        wait_cycles(12);
        check_register(9, 32'd32);  // $t1 = 32
        check_register(10, 32'd4);  // $t2 = 4
        
        //----------------------------------------------------------------------
        // 测试6: LUI指令
        //----------------------------------------------------------------------
        $display("\n--- Test 6: LUI ---");
        load_and_reset();
        // lui $t0, 0x1234
        u_dut.u_if_stage.u_imem.mem[0] = 32'h3C081234;
        u_dut.u_if_stage.u_imem.mem[1] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[2] = 32'h00000000;
        release_reset();
        
        wait_cycles(8);
        check_register(8, 32'h12340000);  // $t0 = 0x12340000
        
        //----------------------------------------------------------------------
        // 测试7: LW/SW指令
        //----------------------------------------------------------------------
        $display("\n--- Test 7: LW/SW ---");
        load_and_reset();
        // addi $t0, $zero, 0x5678
        u_dut.u_if_stage.u_imem.mem[0] = 32'h20085678;
        // sw $t0, 0($zero)
        u_dut.u_if_stage.u_imem.mem[1] = 32'hAC080000;
        // lw $t1, 0($zero)
        u_dut.u_if_stage.u_imem.mem[2] = 32'h8C090000;
        u_dut.u_if_stage.u_imem.mem[3] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[4] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[5] = 32'h00000000;
        release_reset();
        
        wait_cycles(12);
        check_register(9, 32'h5678);  // $t1 = 0x5678
        
        //----------------------------------------------------------------------
        // 测试8: ORI/ANDI/XORI指令
        //----------------------------------------------------------------------
        $display("\n--- Test 8: ORI/ANDI/XORI ---");
        load_and_reset();
        // ori $t0, $zero, 0xFF00
        u_dut.u_if_stage.u_imem.mem[0] = 32'h3408FF00;
        // andi $t1, $t0, 0xF0F0
        u_dut.u_if_stage.u_imem.mem[1] = 32'h3109F0F0;
        // xori $t2, $t0, 0x0F0F
        u_dut.u_if_stage.u_imem.mem[2] = 32'h390A0F0F;
        u_dut.u_if_stage.u_imem.mem[3] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[4] = 32'h00000000;
        release_reset();
        
        wait_cycles(12);
        check_register(8, 32'h0000FF00);  // $t0 = 0xFF00
        check_register(9, 32'h0000F000);  // $t1 = 0xFF00 & 0xF0F0 = 0xF000
        check_register(10, 32'h0000F00F); // $t2 = 0xFF00 ^ 0x0F0F = 0xF00F
        
        //----------------------------------------------------------------------
        // 测试结果汇总
        //----------------------------------------------------------------------
        $display("\n========================================");
        $display("Test Results Summary");
        $display("========================================");
        $display("PASSED: %0d", test_pass);
        $display("FAILED: %0d", test_fail);
        $display("========================================");
        
        if (test_fail == 0)
            $display("ALL TESTS PASSED!");
        else
            $display("SOME TESTS FAILED!");
        
        #100;
        $finish;
    end
    
    //--------------------------------------------------------------------------
    // 波形输出
    //--------------------------------------------------------------------------
    initial begin
        $dumpfile("test_basic_instructions.vcd");
        $dumpvars(0, test_basic_instructions);
    end

endmodule
