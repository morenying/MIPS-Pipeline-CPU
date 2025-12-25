//==============================================================================
// Load-Use Hazard Test - Load-Use冒险对比测试
// 学号: 2023212167
// 测试目标: 验证Load-Use冒险检测和停顿机制
//==============================================================================

`timescale 1ns / 1ps

`include "defines.vh"

module test_load_use_hazard;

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
    integer cycle_count;
    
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
    // 周期计数
    //--------------------------------------------------------------------------
    always @(posedge clk) begin
        if (!rst_n)
            cycle_count <= 0;
        else
            cycle_count <= cycle_count + 1;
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
        $display("  Load-Use Hazard Test - 学号: 2023212167");
        $display("========================================================");
        $display("  目标: $3 = 0x00202321, $4 = 0x00002167");
        $display("  拼接: 202321 + 2167 = 2023212167");
        $display("========================================================");
        
        //======================================================================
        // 测试1: Load-Use 冒险 (LW后紧跟使用)
        //======================================================================
        $display("");
        $display("--- Test 1: Load-Use Hazard (需要停顿) ---");
        $display("指令序列:");
        $display("  ADDI $5, $0, 0x0020");
        $display("  SLL  $5, $5, 16");
        $display("  ORI  $5, $5, 0x2321");
        $display("  SW   $5, 0($0)");
        $display("  LW   $2, 0($0)");
        $display("  ADD  $3, $2, $0    <-- Load-Use冒险!");
        $display("  ADDI $4, $0, 0x2167");
        $display("");
        
        clear_imem();
        clear_dmem();
        clear_regfile();
        
        // 加载指令
        // ADDI $5, $0, 0x0020  -> 001000_00000_00101_0000000000100000
        u_cpu.u_if_stage.u_imem.mem[0] = 32'h20050020;
        
        // SLL $5, $5, 16       -> 000000_00000_00101_00101_10000_000000
        u_cpu.u_if_stage.u_imem.mem[1] = 32'h00052c00;
        
        // ORI $5, $5, 0x2321   -> 001101_00101_00101_0010001100100001
        u_cpu.u_if_stage.u_imem.mem[2] = 32'h34a52321;
        
        // SW $5, 0($0)         -> 101011_00000_00101_0000000000000000
        u_cpu.u_if_stage.u_imem.mem[3] = 32'hac050000;
        
        // LW $2, 0($0)         -> 100011_00000_00010_0000000000000000
        u_cpu.u_if_stage.u_imem.mem[4] = 32'h8c020000;
        
        // ADD $3, $2, $0       -> 000000_00010_00000_00011_00000_100000
        u_cpu.u_if_stage.u_imem.mem[5] = 32'h00401820;
        
        // ADDI $4, $0, 0x2167  -> 001000_00000_00100_0010000101100111
        u_cpu.u_if_stage.u_imem.mem[6] = 32'h20042167;
        
        // NOP (结束)
        u_cpu.u_if_stage.u_imem.mem[7] = 32'h00000000;
        
        reset_cpu();
        
        // 等待足够周期让流水线完成
        wait_cycles(20);
        
        // 检查结果
        check_reg(5'd3, 32'h00202321, "Test1 $3 (Load-Use)");
        check_reg(5'd4, 32'h00002167, "Test1 $4");
        
        $display("");
        $display("波形中观察: stall_if, stall_id 应该在LW->ADD时触发");
        
        //======================================================================
        // 测试2: Load 无冒险 (LW后隔一条无关指令)
        //======================================================================
        $display("");
        $display("--- Test 2: Load No Hazard (无需停顿) ---");
        $display("指令序列:");
        $display("  ADDI $5, $0, 0x0020");
        $display("  SLL  $5, $5, 16");
        $display("  ORI  $5, $5, 0x2321");
        $display("  SW   $5, 0($0)");
        $display("  LW   $2, 0($0)");
        $display("  ADDI $4, $0, 0x2167  <-- 无关指令");
        $display("  ADD  $3, $2, $0      <-- 通过前推获取$2");
        $display("");
        
        clear_imem();
        clear_dmem();
        clear_regfile();
        
        // 加载指令
        // ADDI $5, $0, 0x0020
        u_cpu.u_if_stage.u_imem.mem[0] = 32'h20050020;
        
        // SLL $5, $5, 16
        u_cpu.u_if_stage.u_imem.mem[1] = 32'h00052c00;
        
        // ORI $5, $5, 0x2321
        u_cpu.u_if_stage.u_imem.mem[2] = 32'h34a52321;
        
        // SW $5, 0($0)
        u_cpu.u_if_stage.u_imem.mem[3] = 32'hac050000;
        
        // LW $2, 0($0)
        u_cpu.u_if_stage.u_imem.mem[4] = 32'h8c020000;
        
        // ADDI $4, $0, 0x2167  (无关指令，隔开LW和ADD)
        u_cpu.u_if_stage.u_imem.mem[5] = 32'h20042167;
        
        // ADD $3, $2, $0       (通过MEM/WB前推获取$2)
        u_cpu.u_if_stage.u_imem.mem[6] = 32'h00401820;
        
        // NOP (结束)
        u_cpu.u_if_stage.u_imem.mem[7] = 32'h00000000;
        
        reset_cpu();
        
        // 等待足够周期
        wait_cycles(20);
        
        // 检查结果
        check_reg(5'd3, 32'h00202321, "Test2 $3 (No Hazard)");
        check_reg(5'd4, 32'h00002167, "Test2 $4");
        
        $display("");
        $display("波形中观察: 无停顿信号，forward_a/forward_b 应该触发");
        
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
        $dumpfile("test_load_use_hazard.vcd");
        $dumpvars(0, test_load_use_hazard);
        
        // 额外dump关键信号
        $dumpvars(1, u_cpu.stall_if);
        $dumpvars(1, u_cpu.stall_id);
        $dumpvars(1, u_cpu.flush_id_ex);
        $dumpvars(1, u_cpu.forward_a);
        $dumpvars(1, u_cpu.forward_b);
    end

endmodule
