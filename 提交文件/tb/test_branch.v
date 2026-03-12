//==============================================================================
// Branch Test - 分支和跳转测试
// 功能: 测试分支预测和控制冒险处理
//==============================================================================

`timescale 1ns / 1ps

`include "defines.vh"

module test_branch;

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
    task clear_and_reset;
        integer i;
        begin
            rst_n = 1'b0;
            // 清理指令存储器
            for (i = 0; i < 64; i = i + 1) begin
                u_dut.u_if_stage.u_imem.mem[i] = 32'h00000000;
            end
            // 清理寄存器堆
            for (i = 0; i < 32; i = i + 1) begin
                u_dut.u_id_stage.u_regfile.registers[i] = 32'h00000000;
            end
            // 清理分支预测器
            for (i = 0; i < 64; i = i + 1) begin
                u_dut.u_branch_pred.bht[i] = 2'b01;  // WNT - 弱不跳转
            end
            // 清理数据存储器
            for (i = 0; i < 256; i = i + 1) begin
                u_dut.u_mem_stage.u_dmem.mem[i] = 32'h00000000;
            end
            #(CLK_PERIOD * 3);
            // 注意：不释放复位，等指令加载后再释放
        end
    endtask
    
    task release_reset;
        begin
            rst_n = 1'b1;
            #(CLK_PERIOD);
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
        $display("MIPS CPU Branch and Jump Test");
        $display("========================================");
        
        //----------------------------------------------------------------------
        // 测试1: BEQ跳转 (条件满足)
        //----------------------------------------------------------------------
        $display("\n--- Test 1: BEQ Taken ---");
        clear_and_reset();
        // addi $t0, $zero, 5
        u_dut.u_if_stage.u_imem.mem[0] = 32'h20080005;
        // addi $t1, $zero, 5
        u_dut.u_if_stage.u_imem.mem[1] = 32'h20090005;
        // beq $t0, $t1, skip (跳过2条指令) - 分支数据冒险会自动停顿
        u_dut.u_if_stage.u_imem.mem[2] = 32'h11090002;
        // addi $s0, $zero, 1  (不应执行)
        u_dut.u_if_stage.u_imem.mem[3] = 32'h20100001;
        // addi $s1, $zero, 2  (不应执行)
        u_dut.u_if_stage.u_imem.mem[4] = 32'h20110002;
        // skip: addi $s2, $zero, 3  (应该执行)
        u_dut.u_if_stage.u_imem.mem[5] = 32'h20120003;
        u_dut.u_if_stage.u_imem.mem[6] = 32'h00000000;
        release_reset();
        
        wait_cycles(30);
        check_register(16, 32'd0);  // $s0 = 0 (未执行)
        check_register(17, 32'd0);  // $s1 = 0 (未执行)
        check_register(18, 32'd3);  // $s2 = 3 (已执行)
        
        //----------------------------------------------------------------------
        // 测试2: BEQ不跳转 (条件不满足)
        //----------------------------------------------------------------------
        $display("\n--- Test 2: BEQ Not Taken ---");
        clear_and_reset();
        // addi $t0, $zero, 5
        u_dut.u_if_stage.u_imem.mem[0] = 32'h20080005;
        // addi $t1, $zero, 10
        u_dut.u_if_stage.u_imem.mem[1] = 32'h2009000A;
        // beq $t0, $t1, skip (不跳转) - 分支数据冒险会自动停顿
        u_dut.u_if_stage.u_imem.mem[2] = 32'h11090002;
        // addi $s0, $zero, 1  (应该执行)
        u_dut.u_if_stage.u_imem.mem[3] = 32'h20100001;
        // addi $s1, $zero, 2  (应该执行)
        u_dut.u_if_stage.u_imem.mem[4] = 32'h20110002;
        // skip: addi $s2, $zero, 3
        u_dut.u_if_stage.u_imem.mem[5] = 32'h20120003;
        u_dut.u_if_stage.u_imem.mem[6] = 32'h00000000;
        release_reset();
        
        wait_cycles(30);
        check_register(16, 32'd1);  // $s0 = 1 (已执行)
        check_register(17, 32'd2);  // $s1 = 2 (已执行)
        check_register(18, 32'd3);  // $s2 = 3 (已执行)
        
        //----------------------------------------------------------------------
        // 测试3: BNE跳转
        //----------------------------------------------------------------------
        $display("\n--- Test 3: BNE Taken ---");
        clear_and_reset();
        // addi $t0, $zero, 5
        u_dut.u_if_stage.u_imem.mem[0] = 32'h20080005;
        // addi $t1, $zero, 10
        u_dut.u_if_stage.u_imem.mem[1] = 32'h2009000A;
        // bne $t0, $t1, skip (跳转) - 分支数据冒险会自动停顿
        u_dut.u_if_stage.u_imem.mem[2] = 32'h15090002;
        // addi $s0, $zero, 1  (不应执行)
        u_dut.u_if_stage.u_imem.mem[3] = 32'h20100001;
        // addi $s1, $zero, 2  (不应执行)
        u_dut.u_if_stage.u_imem.mem[4] = 32'h20110002;
        // skip: addi $s2, $zero, 3
        u_dut.u_if_stage.u_imem.mem[5] = 32'h20120003;
        u_dut.u_if_stage.u_imem.mem[6] = 32'h00000000;
        release_reset();
        
        wait_cycles(25);
        check_register(16, 32'd0);  // $s0 = 0 (未执行)
        check_register(17, 32'd0);  // $s1 = 0 (未执行)
        check_register(18, 32'd3);  // $s2 = 3 (已执行)

        //----------------------------------------------------------------------
        // 测试4: J跳转
        //----------------------------------------------------------------------
        $display("\n--- Test 4: J Jump ---");
        clear_and_reset();
        // addi $t0, $zero, 1
        u_dut.u_if_stage.u_imem.mem[0] = 32'h20080001;
        // j target (跳转到地址5)
        u_dut.u_if_stage.u_imem.mem[1] = 32'h08000005;
        // addi $s0, $zero, 1  (不应执行)
        u_dut.u_if_stage.u_imem.mem[2] = 32'h20100001;
        // addi $s1, $zero, 2  (不应执行)
        u_dut.u_if_stage.u_imem.mem[3] = 32'h20110002;
        // addi $s2, $zero, 3  (不应执行)
        u_dut.u_if_stage.u_imem.mem[4] = 32'h20120003;
        // target: addi $s3, $zero, 4  (应该执行)
        u_dut.u_if_stage.u_imem.mem[5] = 32'h20130004;
        u_dut.u_if_stage.u_imem.mem[6] = 32'h00000000;
        release_reset();
        
        wait_cycles(16);
        check_register(16, 32'd0);  // $s0 = 0 (未执行)
        check_register(17, 32'd0);  // $s1 = 0 (未执行)
        check_register(18, 32'd0);  // $s2 = 0 (未执行)
        check_register(19, 32'd4);  // $s3 = 4 (已执行)
        
        //----------------------------------------------------------------------
        // 测试5: JAL跳转并链接
        //----------------------------------------------------------------------
        $display("\n--- Test 5: JAL Jump and Link ---");
        clear_and_reset();
        // addi $t0, $zero, 1
        u_dut.u_if_stage.u_imem.mem[0] = 32'h20080001;
        // jal target (跳转到地址4，$ra = PC+4 = 12)
        u_dut.u_if_stage.u_imem.mem[1] = 32'h0C000004;
        // addi $s0, $zero, 1  (不应执行)
        u_dut.u_if_stage.u_imem.mem[2] = 32'h20100001;
        // addi $s1, $zero, 2  (不应执行)
        u_dut.u_if_stage.u_imem.mem[3] = 32'h20110002;
        // target: addi $s2, $zero, 3  (应该执行)
        u_dut.u_if_stage.u_imem.mem[4] = 32'h20120003;
        u_dut.u_if_stage.u_imem.mem[5] = 32'h00000000;
        release_reset();
        
        wait_cycles(16);
        check_register(16, 32'd0);  // $s0 = 0 (未执行)
        check_register(17, 32'd0);  // $s1 = 0 (未执行)
        check_register(18, 32'd3);  // $s2 = 3 (已执行)
        // $ra应该保存返回地址
        // check_register(31, 32'd12); // $ra = 12 (PC+4 of JAL)
        
        //----------------------------------------------------------------------
        // 测试6: 循环测试 (多次分支)
        //----------------------------------------------------------------------
        $display("\n--- Test 6: Loop Test ---");
        clear_and_reset();
        // addi $t0, $zero, 0     # $t0 = 0 (计数器)
        u_dut.u_if_stage.u_imem.mem[0] = 32'h20080000;
        // addi $t1, $zero, 3     # $t1 = 3 (循环次数)
        u_dut.u_if_stage.u_imem.mem[1] = 32'h20090003;
        // loop: addi $t0, $t0, 1 # $t0++
        u_dut.u_if_stage.u_imem.mem[2] = 32'h21080001;
        // nop (等待$t0写回)
        u_dut.u_if_stage.u_imem.mem[3] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[4] = 32'h00000000;
        // bne $t0, $t1, loop     # if ($t0 != $t1) goto loop (offset=-4)
        u_dut.u_if_stage.u_imem.mem[5] = 32'h1509FFFC;
        // addi $s0, $zero, 99    # 循环结束后执行
        u_dut.u_if_stage.u_imem.mem[6] = 32'h20100063;
        u_dut.u_if_stage.u_imem.mem[7] = 32'h00000000;
        release_reset();
        
        wait_cycles(80);
        check_register(8, 32'd3);   // $t0 = 3 (循环3次)
        check_register(16, 32'd99); // $s0 = 99 (循环结束)
        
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
        $dumpfile("test_branch.vcd");
        $dumpvars(0, test_branch);
    end

endmodule
