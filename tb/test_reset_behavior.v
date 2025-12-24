//==============================================================================
// Reset Behavior Property Test - 复位行为属性测试
// Property 10: 复位行为正确性
// Validates: Requirements 10.2, 10.3, 10.4
//==============================================================================

`timescale 1ns / 1ps

`include "defines.vh"

module test_reset_behavior;

    //--------------------------------------------------------------------------
    // 参数定义
    //--------------------------------------------------------------------------
    parameter CLK_PERIOD = 20;
    parameter NUM_RESET_TESTS = 10;
    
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
    integer     i;
    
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
    // 应用复位（不等待时钟，在复位期间检查）
    task apply_reset;
        input integer cycles;
        begin
            rst_n = 1'b0;
            repeat(cycles) @(posedge clk);
        end
    endtask
    
    // 释放复位
    task release_reset;
        begin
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
    
    task wait_cycles;
        input integer n;
        begin
            repeat(n) @(posedge clk);
        end
    endtask
    
    //--------------------------------------------------------------------------
    // 属性验证函数
    //--------------------------------------------------------------------------
    
    // Property 10.1: PC初始化为0x00000000
    function check_pc_reset;
        input [31:0] pc_value;
        begin
            check_pc_reset = (pc_value == 32'h0000_0000);
        end
    endfunction
    
    // Property 10.2: 流水线寄存器清零 (使用task+output代替无参数function)
    reg pipeline_regs_ok;
    task check_pipeline_regs_reset;
        begin
            pipeline_regs_ok = 1;
            
            // 检查IF/ID寄存器
            if (u_dut.u_if_id_reg.instruction_out != 32'h0) begin
                $display("ERROR: IF/ID instruction not cleared");
                pipeline_regs_ok = 0;
            end
            
            // 检查ID/EX寄存器控制信号
            if (u_dut.u_id_ex_reg.reg_write_out != 1'b0) begin
                $display("ERROR: ID/EX reg_write not cleared");
                pipeline_regs_ok = 0;
            end
            if (u_dut.u_id_ex_reg.mem_write_out != 1'b0) begin
                $display("ERROR: ID/EX mem_write not cleared");
                pipeline_regs_ok = 0;
            end
            if (u_dut.u_id_ex_reg.mem_read_out != 1'b0) begin
                $display("ERROR: ID/EX mem_read not cleared");
                pipeline_regs_ok = 0;
            end
            
            // 检查EX/MEM寄存器控制信号
            if (u_dut.u_ex_mem_reg.reg_write_out != 1'b0) begin
                $display("ERROR: EX/MEM reg_write not cleared");
                pipeline_regs_ok = 0;
            end
            if (u_dut.u_ex_mem_reg.mem_write_out != 1'b0) begin
                $display("ERROR: EX/MEM mem_write not cleared");
                pipeline_regs_ok = 0;
            end
            
            // 检查MEM/WB寄存器控制信号
            if (u_dut.u_mem_wb_reg.reg_write_out != 1'b0) begin
                $display("ERROR: MEM/WB reg_write not cleared");
                pipeline_regs_ok = 0;
            end
        end
    endtask
    
    // Property 10.3: 控制信号设为安全状态 (使用task+output代替无参数function)
    reg control_signals_ok;
    task check_control_signals_safe;
        begin
            control_signals_ok = 1;
            
            // 安全状态意味着没有写操作
            // 检查没有寄存器写入
            if (u_dut.mem_wb_reg_write != 1'b0) begin
                $display("ERROR: Register write should be disabled after reset");
                control_signals_ok = 0;
            end
            
            // 检查没有存储器写入
            if (u_dut.ex_mem_mem_write != 1'b0) begin
                $display("ERROR: Memory write should be disabled after reset");
                control_signals_ok = 0;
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
        $display("Reset Behavior Property Test");
        $display("Property 10: 复位行为正确性");
        $display("Validates: Requirements 10.2, 10.3, 10.4");
        $display("========================================");
        
        //======================================================================
        // Property 10.1: PC初始化测试
        // *For any* 复位信号断言，CPU应当将PC初始化为0x00000000
        //======================================================================
        $display("\n--- Property 10.1: PC Initialization ---");
        
        // 测试多次复位
        for (i = 0; i < NUM_RESET_TESTS; i = i + 1) begin
            // 先运行一段时间让PC变化
            rst_n = 1'b1;
            wait_cycles(5 + i);
            
            // 应用复位，等待一个时钟周期让复位完全生效
            rst_n = 1'b0;
            @(posedge clk);  // 等待时钟上升沿，复位在此时生效
            #1;  // 小延迟确保信号稳定
            
            // 检查PC值（在复位期间）
            if (check_pc_reset(debug_pc)) begin
                $display("PASS: Reset %d - PC = 0x%h (during reset)", i, debug_pc);
                test_pass = test_pass + 1;
            end
            else begin
                $display("FAIL: Reset %d - PC = 0x%h (expected 0x00000000)", i, debug_pc);
                test_fail = test_fail + 1;
            end
            
            repeat(2) @(posedge clk);
        end
        
        //======================================================================
        // Property 10.2: 流水线寄存器清零测试
        // *For any* 复位信号断言，CPU应当清除所有流水线寄存器
        //======================================================================
        $display("\n--- Property 10.2: Pipeline Registers Clear ---");
        
        // 先释放复位，加载指令并运行
        rst_n = 1'b1;
        @(posedge clk);
        
        // 加载测试指令
        u_dut.u_if_stage.u_imem.mem[0] = 32'h20080005;  // addi $t0, $zero, 5
        u_dut.u_if_stage.u_imem.mem[1] = 32'h20090003;  // addi $t1, $zero, 3
        u_dut.u_if_stage.u_imem.mem[2] = 32'h01095020;  // add $t2, $t0, $t1
        
        // 运行几个周期让流水线填充
        wait_cycles(10);
        
        // 应用复位，等待时钟上升沿
        rst_n = 1'b0;
        @(posedge clk);
        #1;
        
        // 检查流水线寄存器（在复位期间）
        check_pipeline_regs_reset();
        if (pipeline_regs_ok) begin
            $display("PASS: Pipeline registers cleared after reset");
            test_pass = test_pass + 1;
        end
        else begin
            $display("FAIL: Pipeline registers not properly cleared");
            test_fail = test_fail + 1;
        end
        
        repeat(2) @(posedge clk);
        
        //======================================================================
        // Property 10.3: 控制信号安全状态测试
        // *For any* 复位信号断言，CPU应当将所有控制信号设置为安全状态
        //======================================================================
        $display("\n--- Property 10.3: Control Signals Safe State ---");
        
        // 运行一段时间
        rst_n = 1'b1;
        wait_cycles(10);
        
        // 应用复位，等待时钟上升沿
        rst_n = 1'b0;
        @(posedge clk);
        #1;
        
        // 检查控制信号（在复位期间）
        check_control_signals_safe();
        if (control_signals_ok) begin
            $display("PASS: Control signals in safe state after reset");
            test_pass = test_pass + 1;
        end
        else begin
            $display("FAIL: Control signals not in safe state");
            test_fail = test_fail + 1;
        end
        
        repeat(2) @(posedge clk);
        
        //======================================================================
        // Property 10.4: 异步复位测试
        // 复位应该在任何时钟相位都能生效
        //======================================================================
        $display("\n--- Property 10.4: Asynchronous Reset ---");
        
        // 在时钟高电平期间复位
        rst_n = 1'b1;
        wait_cycles(5);
        
        @(posedge clk);
        #(CLK_PERIOD/4);  // 在时钟周期中间
        rst_n = 1'b0;
        #(CLK_PERIOD/2);
        
        // 检查PC是否立即复位
        if (debug_pc == 32'h0000_0000) begin
            $display("PASS: Asynchronous reset works (mid-cycle)");
            test_pass = test_pass + 1;
        end
        else begin
            $display("FAIL: Asynchronous reset failed, PC = 0x%h", debug_pc);
            test_fail = test_fail + 1;
        end
        
        rst_n = 1'b1;
        wait_cycles(2);
        
        //======================================================================
        // Property 10.5: 复位后正常执行测试
        // 复位后CPU应能正常执行指令
        //======================================================================
        $display("\n--- Property 10.5: Normal Execution After Reset ---");
        
        // 在复位期间加载指令
        rst_n = 1'b0;
        clear_imem();
        clear_regs();
        
        // 加载简单测试程序
        u_dut.u_if_stage.u_imem.mem[0] = 32'h2008000A;  // addi $t0, $zero, 10
        u_dut.u_if_stage.u_imem.mem[1] = 32'h00000000;  // nop
        u_dut.u_if_stage.u_imem.mem[2] = 32'h00000000;  // nop
        u_dut.u_if_stage.u_imem.mem[3] = 32'h00000000;  // nop
        u_dut.u_if_stage.u_imem.mem[4] = 32'h00000000;  // nop
        
        repeat(3) @(posedge clk);
        
        // 释放复位
        rst_n = 1'b1;
        @(posedge clk);
        
        // 等待指令执行完成
        wait_cycles(10);
        
        // 检查寄存器值
        if (u_dut.u_id_stage.u_regfile.registers[8] == 32'd10) begin
            $display("PASS: Normal execution after reset ($t0 = %d)", 
                     u_dut.u_id_stage.u_regfile.registers[8]);
            test_pass = test_pass + 1;
        end
        else begin
            $display("FAIL: Execution failed after reset ($t0 = %d, expected 10)",
                     u_dut.u_id_stage.u_regfile.registers[8]);
            test_fail = test_fail + 1;
        end
        
        //======================================================================
        // Property 10.6: 多次复位稳定性测试
        // 多次复位后系统应保持稳定
        //======================================================================
        $display("\n--- Property 10.6: Multiple Reset Stability ---");
        
        for (i = 0; i < 5; i = i + 1) begin
            // 快速连续复位
            rst_n = 1'b0;
            repeat(2) @(posedge clk);
            rst_n = 1'b1;
            wait_cycles(3);
        end
        
        // 最后一次复位后检查状态（在复位期间检查）
        rst_n = 1'b0;
        @(posedge clk);
        #1;
        
        check_pipeline_regs_reset();
        if (debug_pc == 32'h0000_0000 && pipeline_regs_ok) begin
            $display("PASS: System stable after multiple resets");
            test_pass = test_pass + 1;
        end
        else begin
            $display("FAIL: System unstable after multiple resets (PC=0x%h)", debug_pc);
            test_fail = test_fail + 1;
        end
        
        repeat(2) @(posedge clk);
        rst_n = 1'b1;
        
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
        $dumpfile("test_reset_behavior.vcd");
        $dumpvars(0, test_reset_behavior);
    end

endmodule
