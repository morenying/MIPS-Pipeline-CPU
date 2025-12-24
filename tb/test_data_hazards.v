//==============================================================================
// Data Hazards Test - 数据冒险测试
// 功能: 测试前推和Load-Use停顿功能
//==============================================================================

`timescale 1ns / 1ps

`include "defines.vh"

module test_data_hazards;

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
            @(posedge clk);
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
        $display("MIPS CPU Data Hazards Test");
        $display("========================================");
        
        //----------------------------------------------------------------------
        // 测试1: EX-to-EX前推 (RAW依赖，相邻指令)
        //----------------------------------------------------------------------
        $display("\n--- Test 1: EX-to-EX Forwarding ---");
        load_and_reset();
        // addi $t0, $zero, 5     # $t0 = 5
        u_dut.u_if_stage.u_imem.mem[0] = 32'h20080005;
        // add $t1, $t0, $t0      # $t1 = $t0 + $t0 = 10 (需要前推)
        u_dut.u_if_stage.u_imem.mem[1] = 32'h01084820;
        // NOP
        u_dut.u_if_stage.u_imem.mem[2] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[3] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[4] = 32'h00000000;
        release_reset();
        
        wait_cycles(10);
        check_register(8, 32'd5);   // $t0 = 5
        check_register(9, 32'd10);  // $t1 = 10
        
        //----------------------------------------------------------------------
        // 测试2: MEM-to-EX前推 (RAW依赖，间隔1条指令)
        //----------------------------------------------------------------------
        $display("\n--- Test 2: MEM-to-EX Forwarding ---");
        load_and_reset();
        // addi $t0, $zero, 7     # $t0 = 7
        u_dut.u_if_stage.u_imem.mem[0] = 32'h20080007;
        // addi $t1, $zero, 3     # $t1 = 3 (无关指令)
        u_dut.u_if_stage.u_imem.mem[1] = 32'h20090003;
        // add $t2, $t0, $t1      # $t2 = $t0 + $t1 = 10 (MEM前推$t0)
        u_dut.u_if_stage.u_imem.mem[2] = 32'h01095020;
        u_dut.u_if_stage.u_imem.mem[3] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[4] = 32'h00000000;
        release_reset();
        
        wait_cycles(12);
        check_register(10, 32'd10);  // $t2 = 10
        
        //----------------------------------------------------------------------
        // 测试3: 连续RAW依赖链
        //----------------------------------------------------------------------
        $display("\n--- Test 3: Consecutive RAW Dependencies ---");
        load_and_reset();
        // addi $t0, $zero, 1     # $t0 = 1
        u_dut.u_if_stage.u_imem.mem[0] = 32'h20080001;
        // add $t1, $t0, $t0      # $t1 = 2
        u_dut.u_if_stage.u_imem.mem[1] = 32'h01084820;
        // add $t2, $t1, $t1      # $t2 = 4
        u_dut.u_if_stage.u_imem.mem[2] = 32'h01295020;
        // add $t3, $t2, $t2      # $t3 = 8
        u_dut.u_if_stage.u_imem.mem[3] = 32'h014A5820;
        u_dut.u_if_stage.u_imem.mem[4] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[5] = 32'h00000000;
        release_reset();
        
        wait_cycles(14);
        check_register(8, 32'd1);   // $t0 = 1
        check_register(9, 32'd2);   // $t1 = 2
        check_register(10, 32'd4);  // $t2 = 4
        check_register(11, 32'd8);  // $t3 = 8
        
        //----------------------------------------------------------------------
        // 测试4: Load-Use冒险 (需要停顿)
        //----------------------------------------------------------------------
        $display("\n--- Test 4: Load-Use Hazard ---");
        load_and_reset();
        // addi $t0, $zero, 100
        u_dut.u_if_stage.u_imem.mem[0] = 32'h20080064;
        // sw $t0, 0($zero)       # Mem[0] = 100
        u_dut.u_if_stage.u_imem.mem[1] = 32'hAC080000;
        // lw $t1, 0($zero)       # $t1 = Mem[0] = 100
        u_dut.u_if_stage.u_imem.mem[2] = 32'h8C090000;
        // add $t2, $t1, $t1      # $t2 = $t1 + $t1 = 200 (Load-Use)
        u_dut.u_if_stage.u_imem.mem[3] = 32'h01295020;
        u_dut.u_if_stage.u_imem.mem[4] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[5] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[6] = 32'h00000000;
        release_reset();
        
        wait_cycles(16);
        check_register(9, 32'd100);   // $t1 = 100
        check_register(10, 32'd200);  // $t2 = 200
        
        //----------------------------------------------------------------------
        // 测试5: Load后间隔一条指令使用 (无需停顿)
        //----------------------------------------------------------------------
        $display("\n--- Test 5: Load with One Instruction Gap ---");
        load_and_reset();
        // addi $t0, $zero, 50
        u_dut.u_if_stage.u_imem.mem[0] = 32'h20080032;
        // sw $t0, 4($zero)       # Mem[4] = 50
        u_dut.u_if_stage.u_imem.mem[1] = 32'hAC080004;
        // lw $t1, 4($zero)       # $t1 = 50
        u_dut.u_if_stage.u_imem.mem[2] = 32'h8C090004;
        // addi $t2, $zero, 10    # 无关指令
        u_dut.u_if_stage.u_imem.mem[3] = 32'h200A000A;
        // add $t3, $t1, $t2      # $t3 = 50 + 10 = 60 (MEM前推)
        u_dut.u_if_stage.u_imem.mem[4] = 32'h012A5820;
        u_dut.u_if_stage.u_imem.mem[5] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[6] = 32'h00000000;
        release_reset();
        
        wait_cycles(16);
        check_register(11, 32'd60);  // $t3 = 60
        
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
        $dumpfile("test_data_hazards.vcd");
        $dumpvars(0, test_data_hazards);
    end

endmodule
