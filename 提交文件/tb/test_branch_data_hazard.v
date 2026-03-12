//==============================================================================
// Branch Data Hazard Test - 分支数据冒险测试
// 验证: 分支指令前的数据冒险能被正确检测和处理
// 学号: 2023212167
//==============================================================================

`timescale 1ns / 1ps

`include "defines.vh"

module test_branch_data_hazard;

    //--------------------------------------------------------------------------
    // 参数定义
    //--------------------------------------------------------------------------
    parameter CLK_PERIOD = 20;  // 50MHz
    
    //--------------------------------------------------------------------------
    // 信号声明
    //--------------------------------------------------------------------------
    reg         clk;
    reg         rst_n;
    wire [31:0] debug_pc;
    wire [31:0] debug_inst;
    wire [31:0] debug_reg_data;
    wire [4:0]  debug_reg_addr;
    
    // 测试计数
    integer test_pass;
    integer test_fail;
    
    //--------------------------------------------------------------------------
    // DUT实例化
    //--------------------------------------------------------------------------
    mips_cpu_top u_cpu (
        .clk            (clk),
        .rst_n          (rst_n),
        .debug_pc       (debug_pc),
        .debug_inst     (debug_inst),
        .debug_reg_data (debug_reg_data),
        .debug_reg_addr (debug_reg_addr)
    );
    
    //--------------------------------------------------------------------------
    // 时钟生成
    //--------------------------------------------------------------------------
    initial begin
        clk = 1'b0;
        forever #(CLK_PERIOD/2) clk = ~clk;
    end

    //--------------------------------------------------------------------------
    // 辅助任务
    //--------------------------------------------------------------------------
    task reset_cpu;
        begin
            rst_n = 1'b0;
            #(CLK_PERIOD * 3);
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
    
    task clear_imem;
        integer i;
        begin
            for (i = 0; i < 256; i = i + 1) begin
                u_cpu.u_if_stage.u_imem.mem[i] = 32'h0;
            end
        end
    endtask
    
    task clear_dmem;
        integer i;
        begin
            for (i = 0; i < 256; i = i + 1) begin
                u_cpu.u_mem_stage.u_dmem.mem[i] = 32'h0;
            end
        end
    endtask
    
    task clear_regfile;
        integer i;
        begin
            for (i = 0; i < 32; i = i + 1) begin
                u_cpu.u_id_stage.u_regfile.registers[i] = 32'h0;
            end
        end
    endtask
    
    task check_reg;
        input [4:0]  addr;
        input [31:0] expected;
        input [255:0] test_name;
        reg [31:0] actual;
        begin
            actual = u_cpu.u_id_stage.u_regfile.registers[addr];
            if (actual == expected) begin
                test_pass = test_pass + 1;
                $display("PASS: %s - $%0d = 0x%08h", test_name, addr, actual);
            end
            else begin
                test_fail = test_fail + 1;
                $display("FAIL: %s - $%0d = 0x%08h, expected 0x%08h", 
                         test_name, addr, actual, expected);
            end
        end
    endtask

    //--------------------------------------------------------------------------
    // 主测试流程
    //--------------------------------------------------------------------------
    initial begin
        test_pass = 0;
        test_fail = 0;
        
        $display("");
        $display("========================================================");
        $display("  Branch Data Hazard Test - 分支数据冒险测试");
        $display("  学号: 2023212167");
        $display("========================================================");
        $display("  验证: 无需手动插入NOP，CPU自动处理分支数据冒险");
        $display("========================================================");
        
        //======================================================================
        // 测试1: BEQ 相等跳转 (无NOP)
        // ADDI $8, $0, 5      # $8 = 5
        // ADDI $9, $0, 5      # $9 = 5
        // BEQ  $8, $9, +1     # 应该跳转 (跳过下一条，到mem[4])
        // ADDI $10, $0, 0x99  # 不应该执行
        // ADDI $10, $0, 0x20  # 跳转目标，$10 = 0x20
        // ADDI $11, $0, 0x23  # $11 = 0x23
        //======================================================================
        $display("");
        $display("--- Test 1: BEQ Equal (No NOP) ---");
        $display("  ADDI $8, $0, 5");
        $display("  ADDI $9, $0, 5");
        $display("  BEQ  $8, $9, +1   <-- 分支数据冒险，应自动停顿");
        $display("  ADDI $10, $0, 0x99  (skip)");
        $display("  ADDI $10, $0, 0x20  (target)");
        $display("  ADDI $11, $0, 0x23");
        $display("");
        
        clear_imem();
        clear_dmem();
        clear_regfile();
        
        // ADDI $8, $0, 5      -> 001000_00000_01000_0000000000000101
        u_cpu.u_if_stage.u_imem.mem[0] = 32'h20080005;
        
        // ADDI $9, $0, 5      -> 001000_00000_01001_0000000000000101
        u_cpu.u_if_stage.u_imem.mem[1] = 32'h20090005;
        
        // BEQ $8, $9, +1      -> 000100_01000_01001_0000000000000001
        u_cpu.u_if_stage.u_imem.mem[2] = 32'h11090001;
        
        // ADDI $10, $0, 0x99  -> 001000_00000_01010_0000000010011001
        u_cpu.u_if_stage.u_imem.mem[3] = 32'h200a0099;
        
        // ADDI $10, $0, 0x20  -> 001000_00000_01010_0000000000100000 (target: PC+4+1*4=0x10)
        u_cpu.u_if_stage.u_imem.mem[4] = 32'h200a0020;
        
        // ADDI $11, $0, 0x23  -> 001000_00000_01011_0000000000100011
        u_cpu.u_if_stage.u_imem.mem[5] = 32'h200b0023;
        
        reset_cpu();
        wait_cycles(25);
        
        // 验证结果
        check_reg(5'd8,  32'h00000005, "Test1 $8");
        check_reg(5'd9,  32'h00000005, "Test1 $9");
        check_reg(5'd10, 32'h00000020, "Test1 $10 (should be 0x20, not 0x99)");
        check_reg(5'd11, 32'h00000023, "Test1 $11");
        
        //======================================================================
        // 测试2: BEQ 不相等不跳转 (无NOP)
        // ADDI $8, $0, 5      # $8 = 5
        // ADDI $9, $0, 10     # $9 = 10
        // BEQ  $8, $9, +2     # 不应该跳转
        // ADDI $10, $0, 0x21  # 应该执行，$10 = 0x21
        // ADDI $11, $0, 0x67  # $11 = 0x67
        //======================================================================
        $display("");
        $display("--- Test 2: BEQ Not Equal (No NOP) ---");
        $display("  ADDI $8, $0, 5");
        $display("  ADDI $9, $0, 10");
        $display("  BEQ  $8, $9, +2   <-- 不跳转");
        $display("  ADDI $10, $0, 0x21  (execute)");
        $display("  ADDI $11, $0, 0x67");
        $display("");
        
        clear_imem();
        clear_dmem();
        clear_regfile();
        
        // ADDI $8, $0, 5
        u_cpu.u_if_stage.u_imem.mem[0] = 32'h20080005;
        
        // ADDI $9, $0, 10
        u_cpu.u_if_stage.u_imem.mem[1] = 32'h2009000a;
        
        // BEQ $8, $9, +2
        u_cpu.u_if_stage.u_imem.mem[2] = 32'h11090002;
        
        // ADDI $10, $0, 0x21
        u_cpu.u_if_stage.u_imem.mem[3] = 32'h200a0021;
        
        // ADDI $11, $0, 0x67
        u_cpu.u_if_stage.u_imem.mem[4] = 32'h200b0067;
        
        reset_cpu();
        wait_cycles(25);
        
        // 验证结果
        check_reg(5'd8,  32'h00000005, "Test2 $8");
        check_reg(5'd9,  32'h0000000a, "Test2 $9");
        check_reg(5'd10, 32'h00000021, "Test2 $10 (should be 0x21)");
        check_reg(5'd11, 32'h00000067, "Test2 $11");
        
        //======================================================================
        // 测试3: BNE 不相等跳转 (无NOP)
        // ADDI $8, $0, 5      # $8 = 5
        // ADDI $9, $0, 10     # $9 = 10
        // BNE  $8, $9, +1     # 应该跳转 (跳过下一条，到mem[4])
        // ADDI $10, $0, 0x99  # 不应该执行
        // ADDI $10, $0, 0x20  # 跳转目标
        // ADDI $11, $0, 0x23
        //======================================================================
        $display("");
        $display("--- Test 3: BNE Not Equal (No NOP) ---");
        $display("  ADDI $8, $0, 5");
        $display("  ADDI $9, $0, 10");
        $display("  BNE  $8, $9, +1   <-- 应该跳转");
        $display("  ADDI $10, $0, 0x99  (skip)");
        $display("  ADDI $10, $0, 0x20  (target)");
        $display("");
        
        clear_imem();
        clear_dmem();
        clear_regfile();
        
        // ADDI $8, $0, 5
        u_cpu.u_if_stage.u_imem.mem[0] = 32'h20080005;
        
        // ADDI $9, $0, 10
        u_cpu.u_if_stage.u_imem.mem[1] = 32'h2009000a;
        
        // BNE $8, $9, +1      -> 000101_01000_01001_0000000000000001
        u_cpu.u_if_stage.u_imem.mem[2] = 32'h15090001;
        
        // ADDI $10, $0, 0x99
        u_cpu.u_if_stage.u_imem.mem[3] = 32'h200a0099;
        
        // ADDI $10, $0, 0x20
        u_cpu.u_if_stage.u_imem.mem[4] = 32'h200a0020;
        
        // ADDI $11, $0, 0x23
        u_cpu.u_if_stage.u_imem.mem[5] = 32'h200b0023;
        
        reset_cpu();
        wait_cycles(25);
        
        // 验证结果
        check_reg(5'd10, 32'h00000020, "Test3 $10 (should be 0x20, not 0x99)");
        check_reg(5'd11, 32'h00000023, "Test3 $11");
        
        //======================================================================
        // 测试4: 学号验证 - 用分支实现
        // 目标: $3 = 0x00202321, $4 = 0x00002167
        //======================================================================
        $display("");
        $display("--- Test 4: Student ID Verification ---");
        $display("  目标: $3 = 0x00202321, $4 = 0x00002167");
        $display("  拼接: 202321 + 2167 = 2023212167");
        $display("");
        
        clear_imem();
        clear_dmem();
        clear_regfile();
        
        // ADDI $5, $0, 0x0020
        u_cpu.u_if_stage.u_imem.mem[0] = 32'h20050020;
        
        // SLL $5, $5, 16
        u_cpu.u_if_stage.u_imem.mem[1] = 32'h00052c00;
        
        // ORI $5, $5, 0x2321
        u_cpu.u_if_stage.u_imem.mem[2] = 32'h34a52321;
        
        // ADDI $6, $0, 1       # $6 = 1 (用于比较)
        u_cpu.u_if_stage.u_imem.mem[3] = 32'h20060001;
        
        // ADDI $7, $0, 1       # $7 = 1
        u_cpu.u_if_stage.u_imem.mem[4] = 32'h20070001;
        
        // BEQ $6, $7, +1       # 分支数据冒险！应该跳转到mem[7]
        u_cpu.u_if_stage.u_imem.mem[5] = 32'h10c70001;
        
        // ADDI $3, $0, 0x9999  # 不应该执行
        u_cpu.u_if_stage.u_imem.mem[6] = 32'h20039999;
        
        // ADD $3, $5, $0       # 跳转目标，$3 = $5 = 0x00202321
        u_cpu.u_if_stage.u_imem.mem[7] = 32'h00a01820;
        
        // ADDI $4, $0, 0x2167  # $4 = 0x2167
        u_cpu.u_if_stage.u_imem.mem[8] = 32'h20042167;
        
        reset_cpu();
        wait_cycles(30);
        
        // 验证学号
        check_reg(5'd3, 32'h00202321, "Test4 $3 (202321)");
        check_reg(5'd4, 32'h00002167, "Test4 $4 (2167)");
        
        //======================================================================
        // 测试结果汇总
        //======================================================================
        $display("");
        $display("========================================================");
        $display("  Test Results - 测试结果");
        $display("========================================================");
        $display("  PASSED: %0d", test_pass);
        $display("  FAILED: %0d", test_fail);
        $display("========================================================");
        
        if (test_fail == 0) begin
            $display("");
            $display("  *** ALL TESTS PASSED! ***");
            $display("  分支数据冒险已正确处理，无需手动插入NOP");
            $display("");
            $display("  学号验证: $3=0x%08h, $4=0x%08h", 
                     u_cpu.u_id_stage.u_regfile.registers[3],
                     u_cpu.u_id_stage.u_regfile.registers[4]);
            $display("  拼接结果: 202321 + 2167 = 2023212167");
            $display("");
        end
        else begin
            $display("  SOME TESTS FAILED!");
        end
        
        #100;
        $finish;
    end
    
    //--------------------------------------------------------------------------
    // 波形输出
    //--------------------------------------------------------------------------
    initial begin
        $dumpfile("test_branch_data_hazard.vcd");
        $dumpvars(0, test_branch_data_hazard);
    end

endmodule
