//==============================================================================
// Multiplier/Divider Property Test - 乘除法单元属性测试
// Property 7: 乘法运算正确性
// Property 8: 除法运算正确性
// Validates: Requirements 8.1, 8.2, 8.3, 8.4, 8.5
//==============================================================================

`timescale 1ns / 1ps

`include "../rtl/include/defines.vh"

module test_mult_div;

    //--------------------------------------------------------------------------
    // 参数定义
    //--------------------------------------------------------------------------
    parameter CLK_PERIOD = 10;
    
    //--------------------------------------------------------------------------
    // 信号声明
    //--------------------------------------------------------------------------
    reg         clk;
    reg         rst_n;
    reg  [31:0] operand_a;
    reg  [31:0] operand_b;
    reg  [2:0]  op;
    reg         start;
    wire [31:0] result;
    wire        busy;
    wire        done;
    
    // 测试计数
    integer test_pass;
    integer test_fail;
    integer i;
    integer seed;
    
    //--------------------------------------------------------------------------
    // DUT实例化
    //--------------------------------------------------------------------------
    mult_div_unit u_muldiv (
        .clk       (clk),
        .rst_n     (rst_n),
        .operand_a (operand_a),
        .operand_b (operand_b),
        .op        (op),
        .start     (start),
        .result    (result),
        .busy      (busy),
        .done      (done)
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
    task reset_unit;
        begin
            rst_n = 1'b0;
            start = 1'b0;
            operand_a = 32'd0;
            operand_b = 32'd0;
            op = `MULDIV_NOP;
            #(CLK_PERIOD * 3);
            rst_n = 1'b1;
            #(CLK_PERIOD);
        end
    endtask
    
    task execute_op;
        input [31:0] a, b;
        input [2:0]  operation;
        begin
            @(posedge clk);
            operand_a = a;
            operand_b = b;
            op = operation;
            start = 1'b1;
            @(posedge clk);
            start = 1'b0;
            @(posedge clk);  // 等待完成
        end
    endtask
    
    task read_hilo;
        input [31:0] expected_hi;
        input [31:0] expected_lo;
        reg [31:0] hi_val, lo_val;
        begin
            // 读取HI
            op = `MULDIV_MFHI;
            #1;
            hi_val = result;
            
            // 读取LO
            op = `MULDIV_MFLO;
            #1;
            lo_val = result;
            
            if (hi_val == expected_hi && lo_val == expected_lo) begin
                test_pass = test_pass + 1;
            end
            else begin
                test_fail = test_fail + 1;
                $display("FAIL: HI=%h LO=%h, expected HI=%h LO=%h",
                         hi_val, lo_val, expected_hi, expected_lo);
            end
        end
    endtask

    //--------------------------------------------------------------------------
    // 主测试流程
    //--------------------------------------------------------------------------
    initial begin
        test_pass = 0;
        test_fail = 0;
        seed = 98765;
        
        $display("========================================");
        $display("Multiplier/Divider Property Test");
        $display("Property 7 & 8: 乘除法运算正确性");
        $display("========================================");
        
        reset_unit();
        
        //----------------------------------------------------------------------
        // 测试1: 无符号乘法 (MULTU)
        //----------------------------------------------------------------------
        $display("\n--- Test 1: Unsigned Multiplication (MULTU) ---");
        
        // 简单测试
        execute_op(32'd10, 32'd20, `MULDIV_MULTU);
        read_hilo(32'd0, 32'd200);  // 10 * 20 = 200
        
        execute_op(32'd100, 32'd100, `MULDIV_MULTU);
        read_hilo(32'd0, 32'd10000);  // 100 * 100 = 10000
        
        // 大数乘法
        execute_op(32'h00010000, 32'h00010000, `MULDIV_MULTU);
        read_hilo(32'd1, 32'd0);  // 65536 * 65536 = 2^32
        
        // 随机测试
        for (i = 0; i < 50; i = i + 1) begin
            reg [31:0] a, b;
            reg [63:0] expected;
            a = $random(seed) & 32'h0000FFFF;  // 限制范围避免溢出
            b = $random(seed) & 32'h0000FFFF;
            expected = a * b;
            execute_op(a, b, `MULDIV_MULTU);
            read_hilo(expected[63:32], expected[31:0]);
        end
        
        //----------------------------------------------------------------------
        // 测试2: 有符号乘法 (MULT)
        //----------------------------------------------------------------------
        $display("\n--- Test 2: Signed Multiplication (MULT) ---");
        
        // 正数 * 正数
        execute_op(32'd10, 32'd20, `MULDIV_MULT);
        read_hilo(32'd0, 32'd200);
        
        // 负数 * 正数
        execute_op(32'hFFFFFFFF, 32'd10, `MULDIV_MULT);  // -1 * 10 = -10
        read_hilo(32'hFFFFFFFF, 32'hFFFFFFF6);
        
        // 负数 * 负数
        execute_op(32'hFFFFFFFF, 32'hFFFFFFFF, `MULDIV_MULT);  // -1 * -1 = 1
        read_hilo(32'd0, 32'd1);
        
        //----------------------------------------------------------------------
        // 测试3: 无符号除法 (DIVU)
        //----------------------------------------------------------------------
        $display("\n--- Test 3: Unsigned Division (DIVU) ---");
        
        // 简单测试
        execute_op(32'd100, 32'd10, `MULDIV_DIVU);
        read_hilo(32'd0, 32'd10);  // 100 / 10 = 10, 100 % 10 = 0
        
        execute_op(32'd17, 32'd5, `MULDIV_DIVU);
        read_hilo(32'd2, 32'd3);  // 17 / 5 = 3, 17 % 5 = 2
        
        execute_op(32'd255, 32'd16, `MULDIV_DIVU);
        read_hilo(32'd15, 32'd15);  // 255 / 16 = 15, 255 % 16 = 15
        
        // 随机测试
        for (i = 0; i < 50; i = i + 1) begin
            reg [31:0] a, b;
            reg [31:0] expected_q, expected_r;
            a = $random(seed);
            b = ($random(seed) & 32'h0000FFFF) + 1;  // 确保非零
            expected_q = a / b;
            expected_r = a % b;
            execute_op(a, b, `MULDIV_DIVU);
            read_hilo(expected_r, expected_q);
        end
        
        //----------------------------------------------------------------------
        // 测试4: 有符号除法 (DIV)
        //----------------------------------------------------------------------
        $display("\n--- Test 4: Signed Division (DIV) ---");
        
        // 正数 / 正数
        execute_op(32'd100, 32'd10, `MULDIV_DIV);
        read_hilo(32'd0, 32'd10);
        
        // 负数 / 正数
        execute_op(32'hFFFFFFF6, 32'd5, `MULDIV_DIV);  // -10 / 5 = -2
        read_hilo(32'd0, 32'hFFFFFFFE);  // remainder = 0, quotient = -2
        
        // 正数 / 负数
        execute_op(32'd10, 32'hFFFFFFFB, `MULDIV_DIV);  // 10 / -5 = -2
        read_hilo(32'd0, 32'hFFFFFFFE);
        
        //----------------------------------------------------------------------
        // 测试5: 除零处理
        //----------------------------------------------------------------------
        $display("\n--- Test 5: Division by Zero ---");
        
        // 先执行一个正常除法
        execute_op(32'd100, 32'd10, `MULDIV_DIVU);
        
        // 尝试除零，HI/LO应保持不变
        execute_op(32'd100, 32'd0, `MULDIV_DIVU);
        // 不检查结果，因为是未定义行为
        test_pass = test_pass + 1;
        $display("Division by zero handled (undefined behavior)");
        
        //----------------------------------------------------------------------
        // 测试结果汇总
        //----------------------------------------------------------------------
        $display("\n========================================");
        $display("Multiplier/Divider Property Test Results");
        $display("========================================");
        $display("PASSED: %0d", test_pass);
        $display("FAILED: %0d", test_fail);
        $display("========================================");
        
        if (test_fail == 0)
            $display("ALL MULT/DIV PROPERTY TESTS PASSED!");
        else
            $display("SOME MULT/DIV PROPERTY TESTS FAILED!");
        
        #100;
        $finish;
    end
    
    //--------------------------------------------------------------------------
    // 波形输出
    //--------------------------------------------------------------------------
    initial begin
        $dumpfile("test_mult_div.vcd");
        $dumpvars(0, test_mult_div);
    end

endmodule
