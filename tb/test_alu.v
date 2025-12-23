//==============================================================================
// ALU Property Test - ALU属性测试
// Property 1: ALU运算正确性
// Validates: Requirements 7.1, 7.2, 7.3, 7.4, 7.5, 7.6
//==============================================================================

`timescale 1ns / 1ps

`include "../rtl/include/defines.vh"

module test_alu;

    //--------------------------------------------------------------------------
    // 信号声明
    //--------------------------------------------------------------------------
    reg  [31:0] operand_a;
    reg  [31:0] operand_b;
    reg  [3:0]  alu_ctrl;
    reg  [4:0]  shamt;
    wire [31:0] result;
    wire        zero;
    wire        overflow;
    
    // 测试计数
    integer test_pass;
    integer test_fail;
    integer test_count;
    integer i;
    
    // 随机种子
    integer seed;
    
    //--------------------------------------------------------------------------
    // DUT实例化
    //--------------------------------------------------------------------------
    alu u_alu (
        .operand_a (operand_a),
        .operand_b (operand_b),
        .alu_ctrl  (alu_ctrl),
        .shamt     (shamt),
        .result    (result),
        .zero      (zero),
        .overflow  (overflow)
    );
    
    //--------------------------------------------------------------------------
    // 期望结果计算函数
    //--------------------------------------------------------------------------
    function [31:0] expected_result;
        input [31:0] a, b;
        input [3:0]  ctrl;
        input [4:0]  sh;
        reg signed [31:0] sa, sb;
        begin
            sa = a;
            sb = b;
            case (ctrl)
                `ALU_ADD:   expected_result = a + b;
                `ALU_SUB:   expected_result = a - b;
                `ALU_AND:   expected_result = a & b;
                `ALU_OR:    expected_result = a | b;
                `ALU_XOR:   expected_result = a ^ b;
                `ALU_NOR:   expected_result = ~(a | b);
                `ALU_SLT:   expected_result = (sa < sb) ? 32'd1 : 32'd0;
                `ALU_SLTU:  expected_result = (a < b) ? 32'd1 : 32'd0;
                `ALU_SLL:   expected_result = b << sh;
                `ALU_SRL:   expected_result = b >> sh;
                `ALU_SRA:   expected_result = sb >>> sh;
                `ALU_LUI:   expected_result = {b[15:0], 16'b0};
                `ALU_PASS_B: expected_result = b;
                default:    expected_result = 32'd0;
            endcase
        end
    endfunction

    //--------------------------------------------------------------------------
    // 测试任务
    //--------------------------------------------------------------------------
    task test_operation;
        input [31:0] a, b;
        input [3:0]  ctrl;
        input [4:0]  sh;
        reg [31:0] expected;
        begin
            operand_a = a;
            operand_b = b;
            alu_ctrl  = ctrl;
            shamt     = sh;
            #1;
            
            expected = expected_result(a, b, ctrl, sh);
            test_count = test_count + 1;
            
            if (result == expected) begin
                test_pass = test_pass + 1;
            end
            else begin
                test_fail = test_fail + 1;
                $display("FAIL: ctrl=%b a=%h b=%h sh=%d result=%h expected=%h",
                         ctrl, a, b, sh, result, expected);
            end
            
            // 验证零标志
            if ((result == 32'd0) != zero) begin
                $display("FAIL: Zero flag incorrect for result=%h zero=%b", result, zero);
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
        test_count = 0;
        seed = 12345;
        
        $display("========================================");
        $display("ALU Property Test");
        $display("Property 1: ALU运算正确性");
        $display("========================================");
        
        //----------------------------------------------------------------------
        // 测试ADD运算 (100次随机测试)
        //----------------------------------------------------------------------
        $display("\n--- Testing ADD ---");
        for (i = 0; i < 100; i = i + 1) begin
            test_operation($random(seed), $random(seed), `ALU_ADD, 5'd0);
        end
        // 边界测试
        test_operation(32'h7FFFFFFF, 32'h00000001, `ALU_ADD, 5'd0);
        test_operation(32'h80000000, 32'hFFFFFFFF, `ALU_ADD, 5'd0);
        test_operation(32'h00000000, 32'h00000000, `ALU_ADD, 5'd0);
        
        //----------------------------------------------------------------------
        // 测试SUB运算
        //----------------------------------------------------------------------
        $display("\n--- Testing SUB ---");
        for (i = 0; i < 100; i = i + 1) begin
            test_operation($random(seed), $random(seed), `ALU_SUB, 5'd0);
        end
        test_operation(32'h00000000, 32'h00000000, `ALU_SUB, 5'd0);
        test_operation(32'h00000001, 32'h00000001, `ALU_SUB, 5'd0);
        
        //----------------------------------------------------------------------
        // 测试AND运算
        //----------------------------------------------------------------------
        $display("\n--- Testing AND ---");
        for (i = 0; i < 100; i = i + 1) begin
            test_operation($random(seed), $random(seed), `ALU_AND, 5'd0);
        end
        test_operation(32'hFFFFFFFF, 32'h0F0F0F0F, `ALU_AND, 5'd0);
        test_operation(32'h00000000, 32'hFFFFFFFF, `ALU_AND, 5'd0);
        
        //----------------------------------------------------------------------
        // 测试OR运算
        //----------------------------------------------------------------------
        $display("\n--- Testing OR ---");
        for (i = 0; i < 100; i = i + 1) begin
            test_operation($random(seed), $random(seed), `ALU_OR, 5'd0);
        end
        
        //----------------------------------------------------------------------
        // 测试XOR运算
        //----------------------------------------------------------------------
        $display("\n--- Testing XOR ---");
        for (i = 0; i < 100; i = i + 1) begin
            test_operation($random(seed), $random(seed), `ALU_XOR, 5'd0);
        end
        
        //----------------------------------------------------------------------
        // 测试NOR运算
        //----------------------------------------------------------------------
        $display("\n--- Testing NOR ---");
        for (i = 0; i < 100; i = i + 1) begin
            test_operation($random(seed), $random(seed), `ALU_NOR, 5'd0);
        end
        
        //----------------------------------------------------------------------
        // 测试SLT运算 (有符号比较)
        //----------------------------------------------------------------------
        $display("\n--- Testing SLT ---");
        for (i = 0; i < 100; i = i + 1) begin
            test_operation($random(seed), $random(seed), `ALU_SLT, 5'd0);
        end
        test_operation(32'hFFFFFFFF, 32'h00000001, `ALU_SLT, 5'd0); // -1 < 1
        test_operation(32'h00000001, 32'hFFFFFFFF, `ALU_SLT, 5'd0); // 1 < -1
        
        //----------------------------------------------------------------------
        // 测试SLTU运算 (无符号比较)
        //----------------------------------------------------------------------
        $display("\n--- Testing SLTU ---");
        for (i = 0; i < 100; i = i + 1) begin
            test_operation($random(seed), $random(seed), `ALU_SLTU, 5'd0);
        end
        test_operation(32'hFFFFFFFF, 32'h00000001, `ALU_SLTU, 5'd0);
        test_operation(32'h00000001, 32'hFFFFFFFF, `ALU_SLTU, 5'd0);

        //----------------------------------------------------------------------
        // 测试SLL运算 (逻辑左移)
        //----------------------------------------------------------------------
        $display("\n--- Testing SLL ---");
        for (i = 0; i < 100; i = i + 1) begin
            test_operation($random(seed), $random(seed), `ALU_SLL, $random(seed) % 32);
        end
        test_operation(32'd0, 32'h00000001, `ALU_SLL, 5'd4);  // 1 << 4 = 16
        test_operation(32'd0, 32'h00000001, `ALU_SLL, 5'd31); // 1 << 31
        
        //----------------------------------------------------------------------
        // 测试SRL运算 (逻辑右移)
        //----------------------------------------------------------------------
        $display("\n--- Testing SRL ---");
        for (i = 0; i < 100; i = i + 1) begin
            test_operation($random(seed), $random(seed), `ALU_SRL, $random(seed) % 32);
        end
        test_operation(32'd0, 32'h80000000, `ALU_SRL, 5'd4);  // 逻辑右移，高位补0
        
        //----------------------------------------------------------------------
        // 测试SRA运算 (算术右移)
        //----------------------------------------------------------------------
        $display("\n--- Testing SRA ---");
        for (i = 0; i < 100; i = i + 1) begin
            test_operation($random(seed), $random(seed), `ALU_SRA, $random(seed) % 32);
        end
        test_operation(32'd0, 32'h80000000, `ALU_SRA, 5'd4);  // 算术右移，高位补符号位
        test_operation(32'd0, 32'hFFFFFFFF, `ALU_SRA, 5'd4);  // -1 >> 4 = -1
        
        //----------------------------------------------------------------------
        // 测试LUI运算
        //----------------------------------------------------------------------
        $display("\n--- Testing LUI ---");
        for (i = 0; i < 100; i = i + 1) begin
            test_operation($random(seed), $random(seed), `ALU_LUI, 5'd0);
        end
        test_operation(32'd0, 32'h00001234, `ALU_LUI, 5'd0);  // 0x1234 << 16 = 0x12340000
        
        //----------------------------------------------------------------------
        // 测试结果汇总
        //----------------------------------------------------------------------
        $display("\n========================================");
        $display("ALU Property Test Results");
        $display("========================================");
        $display("Total Tests: %0d", test_count);
        $display("PASSED: %0d", test_pass);
        $display("FAILED: %0d", test_fail);
        $display("========================================");
        
        if (test_fail == 0)
            $display("ALL ALU PROPERTY TESTS PASSED!");
        else
            $display("SOME ALU PROPERTY TESTS FAILED!");
        
        #100;
        $finish;
    end

endmodule
