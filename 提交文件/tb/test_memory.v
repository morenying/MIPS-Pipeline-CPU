//==============================================================================
// Memory Property Test - 存储器属性测试
// Property 3: 存储器访问Round-Trip
// Validates: Requirements 9.2, 9.3, 9.4, 1.4
//==============================================================================

`timescale 1ns / 1ps

`include "defines.vh"

module test_memory;

    //--------------------------------------------------------------------------
    // 参数定义
    //--------------------------------------------------------------------------
    parameter CLK_PERIOD = 10;
    
    //--------------------------------------------------------------------------
    // 信号声明
    //--------------------------------------------------------------------------
    reg         clk;
    reg         mem_write;
    reg         mem_read;
    reg  [31:0] addr;
    reg  [31:0] write_data;
    wire [31:0] read_data;
    
    // 测试计数
    integer test_pass;
    integer test_fail;
    integer i;
    integer seed;
    
    // 临时变量
    reg [31:0] rand_addr;
    reg [31:0] rand_data;
    
    //--------------------------------------------------------------------------
    // DUT实例化
    //--------------------------------------------------------------------------
    data_memory u_dmem (
        .clk        (clk),
        .mem_write  (mem_write),
        .mem_read   (mem_read),
        .addr       (addr),
        .write_data (write_data),
        .read_data  (read_data)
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
    task write_memory;
        input [31:0] address;
        input [31:0] data;
        begin
            // 在时钟下降沿设置信号，确保在上升沿前稳定
            @(negedge clk);
            addr = address;
            write_data = data;
            mem_write = 1'b1;
            mem_read = 1'b0;
            // 等待上升沿完成写入
            @(posedge clk);
            #1;
            mem_write = 1'b0;
        end
    endtask
    
    task read_and_check;
        input [31:0] address;
        input [31:0] expected;
        begin
            @(posedge clk);
            addr = address;
            mem_read = 1'b1;
            mem_write = 1'b0;
            #1;
            
            if (read_data == expected) begin
                test_pass = test_pass + 1;
            end
            else begin
                test_fail = test_fail + 1;
                $display("FAIL: Addr=%h Read=%h Expected=%h", address, read_data, expected);
            end
            
            @(posedge clk);
            mem_read = 1'b0;
        end
    endtask

    //--------------------------------------------------------------------------
    // 主测试流程
    //--------------------------------------------------------------------------
    initial begin
        test_pass = 0;
        test_fail = 0;
        seed = 11111;
        
        mem_write = 1'b0;
        mem_read = 1'b0;
        addr = 32'd0;
        write_data = 32'd0;
        
        #(CLK_PERIOD * 2);
        
        $display("========================================");
        $display("Memory Property Test");
        $display("Property 3: 存储器访问Round-Trip");
        $display("========================================");
        
        //----------------------------------------------------------------------
        // 测试1: 基本写入读取 (Round-Trip)
        //----------------------------------------------------------------------
        $display("\n--- Test 1: Basic Write-Read Round-Trip ---");
        
        write_memory(32'h00000000, 32'hDEADBEEF);
        read_and_check(32'h00000000, 32'hDEADBEEF);
        
        write_memory(32'h00000004, 32'h12345678);
        read_and_check(32'h00000004, 32'h12345678);
        
        write_memory(32'h00000008, 32'hCAFEBABE);
        read_and_check(32'h00000008, 32'hCAFEBABE);
        
        //----------------------------------------------------------------------
        // 测试2: 字对齐地址测试
        //----------------------------------------------------------------------
        $display("\n--- Test 2: Word-Aligned Address ---");
        
        // 地址低2位被忽略，所以0x00, 0x01, 0x02, 0x03都访问同一个字
        write_memory(32'h00000010, 32'hAAAAAAAA);
        read_and_check(32'h00000010, 32'hAAAAAAAA);
        read_and_check(32'h00000011, 32'hAAAAAAAA);  // 同一个字
        read_and_check(32'h00000012, 32'hAAAAAAAA);  // 同一个字
        read_and_check(32'h00000013, 32'hAAAAAAAA);  // 同一个字
        
        //----------------------------------------------------------------------
        // 测试3: 连续地址写入读取
        //----------------------------------------------------------------------
        $display("\n--- Test 3: Sequential Address Access ---");
        
        // 写入连续地址
        for (i = 0; i < 16; i = i + 1) begin
            write_memory(i * 4, i * 100);
        end
        
        // 读取并验证
        for (i = 0; i < 16; i = i + 1) begin
            read_and_check(i * 4, i * 100);
        end
        
        //----------------------------------------------------------------------
        // 测试4: 随机地址写入读取 (100次)
        //----------------------------------------------------------------------
        $display("\n--- Test 4: Random Address Access (100 iterations) ---");
        
        for (i = 0; i < 100; i = i + 1) begin
            rand_addr = ($unsigned($random(seed)) % 256) * 4;  // 字对齐地址
            rand_data = $random(seed);
            
            write_memory(rand_addr, rand_data);
            read_and_check(rand_addr, rand_data);
        end
        
        //----------------------------------------------------------------------
        // 测试5: 覆盖写入测试
        //----------------------------------------------------------------------
        $display("\n--- Test 5: Overwrite Test ---");
        
        write_memory(32'h00000100, 32'h11111111);
        read_and_check(32'h00000100, 32'h11111111);
        
        write_memory(32'h00000100, 32'h22222222);
        read_and_check(32'h00000100, 32'h22222222);
        
        write_memory(32'h00000100, 32'h33333333);
        read_and_check(32'h00000100, 32'h33333333);
        
        //----------------------------------------------------------------------
        // 测试6: 边界地址测试
        //----------------------------------------------------------------------
        $display("\n--- Test 6: Boundary Address Test ---");
        
        // 最小地址
        write_memory(32'h00000000, 32'hFEDCBA98);
        read_and_check(32'h00000000, 32'hFEDCBA98);
        
        // 接近最大地址 (1024字 = 4096字节)
        write_memory(32'h00000FFC, 32'h76543210);
        read_and_check(32'h00000FFC, 32'h76543210);
        
        //----------------------------------------------------------------------
        // 测试结果汇总
        //----------------------------------------------------------------------
        $display("\n========================================");
        $display("Memory Property Test Results");
        $display("========================================");
        $display("PASSED: %0d", test_pass);
        $display("FAILED: %0d", test_fail);
        $display("========================================");
        
        if (test_fail == 0)
            $display("ALL MEMORY PROPERTY TESTS PASSED!");
        else
            $display("SOME MEMORY PROPERTY TESTS FAILED!");
        
        #100;
        $finish;
    end
    
    //--------------------------------------------------------------------------
    // 波形输出
    //--------------------------------------------------------------------------
    initial begin
        $dumpfile("test_memory.vcd");
        $dumpvars(0, test_memory);
    end

endmodule
