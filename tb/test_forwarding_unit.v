//==============================================================================
// Forwarding Unit Property Test - 前推单元属性测试
// Property 4: 前推单元优先级正确性
// Validates: Requirements 3.1, 3.2, 3.3, 3.4, 3.5
//==============================================================================

`timescale 1ns / 1ps

`include "../rtl/include/defines.vh"

module test_forwarding_unit;

    //--------------------------------------------------------------------------
    // 参数定义
    //--------------------------------------------------------------------------
    parameter NUM_TESTS = 100;  // 属性测试迭代次数
    
    //--------------------------------------------------------------------------
    // 信号声明
    //--------------------------------------------------------------------------
    // 输入信号
    reg  [4:0]  id_ex_rs;
    reg  [4:0]  id_ex_rt;
    reg  [4:0]  ex_mem_rd;
    reg         ex_mem_reg_write;
    reg  [4:0]  mem_wb_rd;
    reg         mem_wb_reg_write;
    
    // 输出信号
    wire [1:0]  forward_a;
    wire [1:0]  forward_b;
    
    // 测试统计
    integer     test_pass;
    integer     test_fail;
    integer     i;
    integer     seed;
    
    //--------------------------------------------------------------------------
    // DUT实例化
    //--------------------------------------------------------------------------
    forwarding_unit u_dut (
        .id_ex_rs         (id_ex_rs),
        .id_ex_rt         (id_ex_rt),
        .ex_mem_rd        (ex_mem_rd),
        .ex_mem_reg_write (ex_mem_reg_write),
        .mem_wb_rd        (mem_wb_rd),
        .mem_wb_reg_write (mem_wb_reg_write),
        .forward_a        (forward_a),
        .forward_b        (forward_b)
    );
    
    //--------------------------------------------------------------------------
    // 随机数生成函数
    //--------------------------------------------------------------------------
    function [4:0] random_reg;
        input integer seed_val;
        begin
            random_reg = $random(seed_val) % 32;
        end
    endfunction
    
    //--------------------------------------------------------------------------
    // 属性验证函数
    //--------------------------------------------------------------------------
    
    // Property 4.1: EX/MEM前推优先级高于MEM/WB
    // 当EX/MEM和MEM/WB都有有效的前推源时，应选择EX/MEM
    function check_priority_property;
        input [4:0]  rs, rt;
        input [4:0]  ex_mem_dest, mem_wb_dest;
        input        ex_mem_we, mem_wb_we;
        input [1:0]  fwd_a, fwd_b;
        reg          expected_fwd_a_mem, expected_fwd_a_wb;
        reg          expected_fwd_b_mem, expected_fwd_b_wb;
        begin
            check_priority_property = 1;
            
            // 计算期望的前推选择 - Forward A
            expected_fwd_a_mem = ex_mem_we && (ex_mem_dest != 5'd0) && (ex_mem_dest == rs);
            expected_fwd_a_wb  = mem_wb_we && (mem_wb_dest != 5'd0) && (mem_wb_dest == rs) && !expected_fwd_a_mem;
            
            // 验证Forward A
            if (expected_fwd_a_mem) begin
                if (fwd_a != `FWD_MEM) begin
                    $display("ERROR: Forward A should be FWD_MEM (EX/MEM priority)");
                    $display("  rs=%d, ex_mem_rd=%d, mem_wb_rd=%d", rs, ex_mem_dest, mem_wb_dest);
                    check_priority_property = 0;
                end
            end
            else if (expected_fwd_a_wb) begin
                if (fwd_a != `FWD_WB) begin
                    $display("ERROR: Forward A should be FWD_WB");
                    $display("  rs=%d, ex_mem_rd=%d, mem_wb_rd=%d", rs, ex_mem_dest, mem_wb_dest);
                    check_priority_property = 0;
                end
            end
            else begin
                if (fwd_a != `FWD_NONE) begin
                    $display("ERROR: Forward A should be FWD_NONE");
                    $display("  rs=%d, ex_mem_rd=%d, mem_wb_rd=%d", rs, ex_mem_dest, mem_wb_dest);
                    check_priority_property = 0;
                end
            end
            
            // 计算期望的前推选择 - Forward B
            expected_fwd_b_mem = ex_mem_we && (ex_mem_dest != 5'd0) && (ex_mem_dest == rt);
            expected_fwd_b_wb  = mem_wb_we && (mem_wb_dest != 5'd0) && (mem_wb_dest == rt) && !expected_fwd_b_mem;
            
            // 验证Forward B
            if (expected_fwd_b_mem) begin
                if (fwd_b != `FWD_MEM) begin
                    $display("ERROR: Forward B should be FWD_MEM (EX/MEM priority)");
                    $display("  rt=%d, ex_mem_rd=%d, mem_wb_rd=%d", rt, ex_mem_dest, mem_wb_dest);
                    check_priority_property = 0;
                end
            end
            else if (expected_fwd_b_wb) begin
                if (fwd_b != `FWD_WB) begin
                    $display("ERROR: Forward B should be FWD_WB");
                    $display("  rt=%d, ex_mem_rd=%d, mem_wb_rd=%d", rt, ex_mem_dest, mem_wb_dest);
                    check_priority_property = 0;
                end
            end
            else begin
                if (fwd_b != `FWD_NONE) begin
                    $display("ERROR: Forward B should be FWD_NONE");
                    $display("  rt=%d, ex_mem_rd=%d, mem_wb_rd=%d", rt, ex_mem_dest, mem_wb_dest);
                    check_priority_property = 0;
                end
            end
        end
    endfunction
    
    // Property 4.2: $0寄存器不应被前推
    function check_zero_reg_property;
        input [1:0] fwd_a, fwd_b;
        input [4:0] rs, rt;
        begin
            check_zero_reg_property = 1;
            
            // 当源寄存器是$0时，不应该有前推
            // 注意：这个属性检查的是目标寄存器为$0时不应前推
            // 实际上forwarding_unit检查的是ex_mem_rd和mem_wb_rd不为0
        end
    endfunction

    //--------------------------------------------------------------------------
    // 主测试流程
    //--------------------------------------------------------------------------
    initial begin
        test_pass = 0;
        test_fail = 0;
        seed = 12345;
        
        $display("========================================");
        $display("Forwarding Unit Property Test");
        $display("Property 4: 前推单元优先级正确性");
        $display("Validates: Requirements 3.1, 3.2, 3.3, 3.4, 3.5");
        $display("========================================");
        
        //----------------------------------------------------------------------
        // Property Test 4.1: 随机测试前推优先级
        // *For any* 存在多级数据依赖的指令序列，前推单元应当选择最近的有效数据源
        //----------------------------------------------------------------------
        $display("\n--- Property 4.1: Forwarding Priority (Random Tests) ---");
        
        for (i = 0; i < NUM_TESTS; i = i + 1) begin
            // 生成随机输入
            id_ex_rs = $random(seed) % 32;
            id_ex_rt = $random(seed) % 32;
            ex_mem_rd = $random(seed) % 32;
            mem_wb_rd = $random(seed) % 32;
            ex_mem_reg_write = $random(seed) % 2;
            mem_wb_reg_write = $random(seed) % 2;
            
            #1; // 等待组合逻辑稳定
            
            // 验证属性
            if (check_priority_property(id_ex_rs, id_ex_rt, ex_mem_rd, mem_wb_rd,
                                        ex_mem_reg_write, mem_wb_reg_write,
                                        forward_a, forward_b)) begin
                test_pass = test_pass + 1;
            end
            else begin
                test_fail = test_fail + 1;
                $display("FAIL at iteration %d", i);
            end
        end
        
        //----------------------------------------------------------------------
        // Property Test 4.2: EX/MEM优先级测试 (特定场景)
        // 当EX/MEM和MEM/WB同时匹配时，必须选择EX/MEM
        //----------------------------------------------------------------------
        $display("\n--- Property 4.2: EX/MEM Priority Over MEM/WB ---");
        
        // 场景：rs同时匹配EX/MEM和MEM/WB
        id_ex_rs = 5'd5;
        id_ex_rt = 5'd6;
        ex_mem_rd = 5'd5;
        mem_wb_rd = 5'd5;
        ex_mem_reg_write = 1'b1;
        mem_wb_reg_write = 1'b1;
        
        #1;
        
        if (forward_a == `FWD_MEM) begin
            $display("PASS: EX/MEM priority for Forward A when both match");
            test_pass = test_pass + 1;
        end
        else begin
            $display("FAIL: Expected FWD_MEM, got %b", forward_a);
            test_fail = test_fail + 1;
        end
        
        // 场景：rt同时匹配EX/MEM和MEM/WB
        id_ex_rs = 5'd7;
        id_ex_rt = 5'd8;
        ex_mem_rd = 5'd8;
        mem_wb_rd = 5'd8;
        ex_mem_reg_write = 1'b1;
        mem_wb_reg_write = 1'b1;
        
        #1;
        
        if (forward_b == `FWD_MEM) begin
            $display("PASS: EX/MEM priority for Forward B when both match");
            test_pass = test_pass + 1;
        end
        else begin
            $display("FAIL: Expected FWD_MEM, got %b", forward_b);
            test_fail = test_fail + 1;
        end
        
        //----------------------------------------------------------------------
        // Property Test 4.3: $0寄存器不前推
        // 目标寄存器为$0时不应产生前推
        //----------------------------------------------------------------------
        $display("\n--- Property 4.3: No Forwarding for $0 Register ---");
        
        // 场景：EX/MEM目标是$0
        id_ex_rs = 5'd0;
        id_ex_rt = 5'd0;
        ex_mem_rd = 5'd0;
        mem_wb_rd = 5'd0;
        ex_mem_reg_write = 1'b1;
        mem_wb_reg_write = 1'b1;
        
        #1;
        
        if (forward_a == `FWD_NONE && forward_b == `FWD_NONE) begin
            $display("PASS: No forwarding when destination is $0");
            test_pass = test_pass + 1;
        end
        else begin
            $display("FAIL: Should not forward when destination is $0");
            test_fail = test_fail + 1;
        end
        
        //----------------------------------------------------------------------
        // Property Test 4.4: 写使能关闭时不前推
        //----------------------------------------------------------------------
        $display("\n--- Property 4.4: No Forwarding When Write Disabled ---");
        
        id_ex_rs = 5'd10;
        id_ex_rt = 5'd11;
        ex_mem_rd = 5'd10;
        mem_wb_rd = 5'd11;
        ex_mem_reg_write = 1'b0;  // 写使能关闭
        mem_wb_reg_write = 1'b0;  // 写使能关闭
        
        #1;
        
        if (forward_a == `FWD_NONE && forward_b == `FWD_NONE) begin
            $display("PASS: No forwarding when write enable is off");
            test_pass = test_pass + 1;
        end
        else begin
            $display("FAIL: Should not forward when write enable is off");
            test_fail = test_fail + 1;
        end
        
        //----------------------------------------------------------------------
        // Property Test 4.5: MEM/WB前推（EX/MEM不匹配时）
        //----------------------------------------------------------------------
        $display("\n--- Property 4.5: MEM/WB Forwarding When EX/MEM Not Match ---");
        
        id_ex_rs = 5'd15;
        id_ex_rt = 5'd16;
        ex_mem_rd = 5'd20;  // 不匹配
        mem_wb_rd = 5'd15;  // 匹配rs
        ex_mem_reg_write = 1'b1;
        mem_wb_reg_write = 1'b1;
        
        #1;
        
        if (forward_a == `FWD_WB) begin
            $display("PASS: MEM/WB forwarding when EX/MEM not match");
            test_pass = test_pass + 1;
        end
        else begin
            $display("FAIL: Expected FWD_WB, got %b", forward_a);
            test_fail = test_fail + 1;
        end
        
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
        $dumpfile("test_forwarding_unit.vcd");
        $dumpvars(0, test_forwarding_unit);
    end

endmodule
