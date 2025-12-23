//==============================================================================
// Register File Property Test - 寄存器堆属性测试
// Property 2: 寄存器堆读写一致性
// Validates: Requirements 6.2, 6.3, 6.4, 6.5
//==============================================================================

`timescale 1ns / 1ps

`include "../rtl/include/defines.vh"

module test_register_file;

    //--------------------------------------------------------------------------
    // 参数定义
    //--------------------------------------------------------------------------
    parameter CLK_PERIOD = 10;
    
    //--------------------------------------------------------------------------
    // 信号声明
    //--------------------------------------------------------------------------
    reg         clk;
    reg         rst_n;
    reg  [4:0]  read_addr1;
    reg  [4:0]  read_addr2;
    wire [31:0] read_data1;
    wire [31:0] read_data2;
    reg         write_en;
    reg  [4:0]  write_addr;
    reg  [31:0] write_data;
    
    // 测试计数
    integer test_pass;
    integer test_fail;
    integer i;
    integer seed;
    
    //--------------------------------------------------------------------------
    // DUT实例化
    //--------------------------------------------------------------------------
    register_file u_regfile (
        .clk        (clk),
        .rst_n      (rst_n),
        .read_addr1 (read_addr1),
        .read_data1 (read_data1),
        .read_addr2 (read_addr2),
        .read_data2 (read_data2),
        .write_en   (write_en),
        .write_addr (write_addr),
        .write_data (write_data)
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
    task reset_regfile;
        begin
            rst_n = 1'b0;
            write_en = 1'b0;
            write_addr = 5'd0;
            write_data = 32'd0;
            read_addr1 = 5'd0;
            read_addr2 = 5'd0;
            #(CLK_PERIOD * 3);
            rst_n = 1'b1;
            #(CLK_PERIOD);
        end
    endtask
    
    task write_register;
        input [4:0]  addr;
        input [31:0] data;
        begin
            @(posedge clk);
            write_en   = 1'b1;
            write_addr = addr;
            write_data = data;
            @(posedge clk);
            write_en   = 1'b0;
        end
    endtask
    
    task read_and_check;
        input [4:0]  addr;
        input [31:0] expected;
        begin
            read_addr1 = addr;
            #1;
            if (read_data1 == expected) begin
                test_pass = test_pass + 1;
            end
            else begin
                test_fail = test_fail + 1;
                $display("FAIL: Read $%0d = %h, expected %h", addr, read_data1, expected);
            end
        end
    endtask

    //--------------------------------------------------------------------------
    // 主测试流程
    //--------------------------------------------------------------------------
    initial begin
        test_pass = 0;
        test_fail = 0;
        seed = 54321;
        
        $display("========================================");
        $display("Register File Property Test");
        $display("Property 2: 寄存器堆读写一致性");
        $display("========================================");
        
        reset_regfile();
        
        //----------------------------------------------------------------------
        // 测试1: $0寄存器始终返回0
        //----------------------------------------------------------------------
        $display("\n--- Test 1: $0 Always Returns Zero ---");
        
        // 尝试写入$0
        write_register(5'd0, 32'hDEADBEEF);
        read_and_check(5'd0, 32'd0);
        
        // 多次尝试写入不同值
        for (i = 0; i < 10; i = i + 1) begin
            write_register(5'd0, $random(seed));
            read_and_check(5'd0, 32'd0);
        end
        
        //----------------------------------------------------------------------
        // 测试2: 写入后读取一致性 (Round-Trip)
        //----------------------------------------------------------------------
        $display("\n--- Test 2: Write-Read Consistency ---");
        
        // 对所有非零寄存器进行写入读取测试
        for (i = 1; i < 32; i = i + 1) begin
            reg [31:0] test_value;
            test_value = $random(seed);
            write_register(i[4:0], test_value);
            read_and_check(i[4:0], test_value);
        end
        
        //----------------------------------------------------------------------
        // 测试3: 双读端口同时读取
        //----------------------------------------------------------------------
        $display("\n--- Test 3: Dual Read Ports ---");
        
        reset_regfile();
        
        // 写入不同值到不同寄存器
        write_register(5'd1, 32'h11111111);
        write_register(5'd2, 32'h22222222);
        write_register(5'd3, 32'h33333333);
        
        // 同时读取两个寄存器
        read_addr1 = 5'd1;
        read_addr2 = 5'd2;
        #1;
        
        if (read_data1 == 32'h11111111 && read_data2 == 32'h22222222) begin
            test_pass = test_pass + 1;
            $display("PASS: Dual read $1=%h $2=%h", read_data1, read_data2);
        end
        else begin
            test_fail = test_fail + 1;
            $display("FAIL: Dual read $1=%h $2=%h", read_data1, read_data2);
        end
        
        // 同时读取同一个寄存器
        read_addr1 = 5'd3;
        read_addr2 = 5'd3;
        #1;
        
        if (read_data1 == 32'h33333333 && read_data2 == 32'h33333333) begin
            test_pass = test_pass + 1;
            $display("PASS: Same register read $3=%h %h", read_data1, read_data2);
        end
        else begin
            test_fail = test_fail + 1;
            $display("FAIL: Same register read $3=%h %h", read_data1, read_data2);
        end
        
        //----------------------------------------------------------------------
        // 测试4: 随机写入读取测试 (100次)
        //----------------------------------------------------------------------
        $display("\n--- Test 4: Random Write-Read (100 iterations) ---");
        
        for (i = 0; i < 100; i = i + 1) begin
            reg [4:0]  rand_addr;
            reg [31:0] rand_data;
            
            rand_addr = ($random(seed) % 31) + 1;  // 1-31
            rand_data = $random(seed);
            
            write_register(rand_addr, rand_data);
            read_and_check(rand_addr, rand_data);
        end
        
        //----------------------------------------------------------------------
        // 测试5: 复位后所有寄存器为0
        //----------------------------------------------------------------------
        $display("\n--- Test 5: Reset Clears All Registers ---");
        
        // 先写入一些值
        for (i = 1; i < 32; i = i + 1) begin
            write_register(i[4:0], 32'hFFFFFFFF);
        end
        
        // 复位
        reset_regfile();
        
        // 验证所有寄存器为0
        for (i = 0; i < 32; i = i + 1) begin
            read_and_check(i[4:0], 32'd0);
        end
        
        //----------------------------------------------------------------------
        // 测试结果汇总
        //----------------------------------------------------------------------
        $display("\n========================================");
        $display("Register File Property Test Results");
        $display("========================================");
        $display("PASSED: %0d", test_pass);
        $display("FAILED: %0d", test_fail);
        $display("========================================");
        
        if (test_fail == 0)
            $display("ALL REGISTER FILE PROPERTY TESTS PASSED!");
        else
            $display("SOME REGISTER FILE PROPERTY TESTS FAILED!");
        
        #100;
        $finish;
    end
    
    //--------------------------------------------------------------------------
    // 波形输出
    //--------------------------------------------------------------------------
    initial begin
        $dumpfile("test_register_file.vcd");
        $dumpvars(0, test_register_file);
    end

endmodule
