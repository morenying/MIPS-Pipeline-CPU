//==============================================================================
// Pipeline Registers Property Test - 流水线寄存器属性测试
// Property 9: 流水线寄存器数据传递
// Validates: Requirements 2.6
//==============================================================================

`timescale 1ns / 1ps

`include "defines.vh"

module test_pipeline_regs;

    //--------------------------------------------------------------------------
    // 参数定义
    //--------------------------------------------------------------------------
    parameter CLK_PERIOD = 20;
    parameter NUM_TESTS = 100;
    
    //--------------------------------------------------------------------------
    // 时钟和复位
    //--------------------------------------------------------------------------
    reg clk;
    reg rst_n;
    
    // 测试统计
    integer test_pass;
    integer test_fail;
    integer i;
    integer seed;
    
    //--------------------------------------------------------------------------
    // IF/ID 寄存器信号
    //--------------------------------------------------------------------------
    reg         if_id_stall;
    reg         if_id_flush;
    reg  [31:0] if_id_pc_in;
    reg  [31:0] if_id_pc_plus4_in;
    reg  [31:0] if_id_instruction_in;
    wire [31:0] if_id_pc_out;
    wire [31:0] if_id_pc_plus4_out;
    wire [31:0] if_id_instruction_out;
    
    //--------------------------------------------------------------------------
    // ID/EX 寄存器信号
    //--------------------------------------------------------------------------
    reg         id_ex_flush;
    reg  [31:0] id_ex_pc_plus4_in;
    reg  [31:0] id_ex_read_data1_in;
    reg  [31:0] id_ex_read_data2_in;
    reg  [31:0] id_ex_imm_extended_in;
    reg  [4:0]  id_ex_rs_in;
    reg  [4:0]  id_ex_rt_in;
    reg  [4:0]  id_ex_rd_in;
    reg  [4:0]  id_ex_shamt_in;
    reg  [5:0]  id_ex_funct_in;
    reg  [5:0]  id_ex_opcode_in;
    reg         id_ex_reg_write_in;
    reg         id_ex_mem_to_reg_in;
    reg         id_ex_mem_write_in;
    reg         id_ex_mem_read_in;
    reg         id_ex_alu_src_in;
    reg  [1:0]  id_ex_alu_op_in;
    reg         id_ex_reg_dst_in;
    reg         id_ex_mult_div_op_in;
    reg         id_ex_mfhi_mflo_in;

    wire [31:0] id_ex_pc_plus4_out;
    wire [31:0] id_ex_read_data1_out;
    wire [31:0] id_ex_read_data2_out;
    wire [31:0] id_ex_imm_extended_out;
    wire [4:0]  id_ex_rs_out;
    wire [4:0]  id_ex_rt_out;
    wire [4:0]  id_ex_rd_out;
    wire [4:0]  id_ex_shamt_out;
    wire [5:0]  id_ex_funct_out;
    wire [5:0]  id_ex_opcode_out;
    wire        id_ex_reg_write_out;
    wire        id_ex_mem_to_reg_out;
    wire        id_ex_mem_write_out;
    wire        id_ex_mem_read_out;
    wire        id_ex_alu_src_out;
    wire [1:0]  id_ex_alu_op_out;
    wire        id_ex_reg_dst_out;
    wire        id_ex_mult_div_op_out;
    wire        id_ex_mfhi_mflo_out;
    
    //--------------------------------------------------------------------------
    // EX/MEM 寄存器信号
    //--------------------------------------------------------------------------
    reg  [31:0] ex_mem_alu_result_in;
    reg  [31:0] ex_mem_write_data_in;
    reg  [4:0]  ex_mem_write_reg_in;
    reg  [31:0] ex_mem_pc_plus4_in;
    reg         ex_mem_reg_write_in;
    reg         ex_mem_mem_to_reg_in;
    reg         ex_mem_mem_write_in;
    reg         ex_mem_mem_read_in;
    reg         ex_mem_link_in;
    wire [31:0] ex_mem_alu_result_out;
    wire [31:0] ex_mem_write_data_out;
    wire [4:0]  ex_mem_write_reg_out;
    wire [31:0] ex_mem_pc_plus4_out;
    wire        ex_mem_reg_write_out;
    wire        ex_mem_mem_to_reg_out;
    wire        ex_mem_mem_write_out;
    wire        ex_mem_mem_read_out;
    wire        ex_mem_link_out;
    
    //--------------------------------------------------------------------------
    // MEM/WB 寄存器信号
    //--------------------------------------------------------------------------
    reg  [31:0] mem_wb_alu_result_in;
    reg  [31:0] mem_wb_mem_data_in;
    reg  [4:0]  mem_wb_write_reg_in;
    reg  [31:0] mem_wb_pc_plus4_in;
    reg         mem_wb_reg_write_in;
    reg         mem_wb_mem_to_reg_in;
    reg         mem_wb_link_in;
    wire [31:0] mem_wb_alu_result_out;
    wire [31:0] mem_wb_mem_data_out;
    wire [4:0]  mem_wb_write_reg_out;
    wire [31:0] mem_wb_pc_plus4_out;
    wire        mem_wb_reg_write_out;
    wire        mem_wb_mem_to_reg_out;
    wire        mem_wb_link_out;

    //--------------------------------------------------------------------------
    // DUT 实例化
    //--------------------------------------------------------------------------
    if_id_reg u_if_id (
        .clk            (clk),
        .rst_n          (rst_n),
        .stall          (if_id_stall),
        .flush          (if_id_flush),
        .pc_in          (if_id_pc_in),
        .pc_plus4_in    (if_id_pc_plus4_in),
        .instruction_in (if_id_instruction_in),
        .pc_out         (if_id_pc_out),
        .pc_plus4_out   (if_id_pc_plus4_out),
        .instruction_out(if_id_instruction_out)
    );
    
    id_ex_reg u_id_ex (
        .clk              (clk),
        .rst_n            (rst_n),
        .flush            (id_ex_flush),
        .pc_plus4_in      (id_ex_pc_plus4_in),
        .read_data1_in    (id_ex_read_data1_in),
        .read_data2_in    (id_ex_read_data2_in),
        .imm_extended_in  (id_ex_imm_extended_in),
        .rs_in            (id_ex_rs_in),
        .rt_in            (id_ex_rt_in),
        .rd_in            (id_ex_rd_in),
        .shamt_in         (id_ex_shamt_in),
        .funct_in         (id_ex_funct_in),
        .opcode_in        (id_ex_opcode_in),
        .reg_write_in     (id_ex_reg_write_in),
        .mem_to_reg_in    (id_ex_mem_to_reg_in),
        .mem_write_in     (id_ex_mem_write_in),
        .mem_read_in      (id_ex_mem_read_in),
        .alu_src_in       (id_ex_alu_src_in),
        .alu_op_in        (id_ex_alu_op_in),
        .reg_dst_in       (id_ex_reg_dst_in),
        .mult_div_op_in   (id_ex_mult_div_op_in),
        .mfhi_mflo_in     (id_ex_mfhi_mflo_in),
        .pc_plus4_out     (id_ex_pc_plus4_out),
        .read_data1_out   (id_ex_read_data1_out),
        .read_data2_out   (id_ex_read_data2_out),
        .imm_extended_out (id_ex_imm_extended_out),
        .rs_out           (id_ex_rs_out),
        .rt_out           (id_ex_rt_out),
        .rd_out           (id_ex_rd_out),
        .shamt_out        (id_ex_shamt_out),
        .funct_out        (id_ex_funct_out),
        .opcode_out       (id_ex_opcode_out),
        .reg_write_out    (id_ex_reg_write_out),
        .mem_to_reg_out   (id_ex_mem_to_reg_out),
        .mem_write_out    (id_ex_mem_write_out),
        .mem_read_out     (id_ex_mem_read_out),
        .alu_src_out      (id_ex_alu_src_out),
        .alu_op_out       (id_ex_alu_op_out),
        .reg_dst_out      (id_ex_reg_dst_out),
        .mult_div_op_out  (id_ex_mult_div_op_out),
        .mfhi_mflo_out    (id_ex_mfhi_mflo_out)
    );

    ex_mem_reg u_ex_mem (
        .clk            (clk),
        .rst_n          (rst_n),
        .alu_result_in  (ex_mem_alu_result_in),
        .write_data_in  (ex_mem_write_data_in),
        .write_reg_in   (ex_mem_write_reg_in),
        .pc_plus4_in    (ex_mem_pc_plus4_in),
        .reg_write_in   (ex_mem_reg_write_in),
        .mem_to_reg_in  (ex_mem_mem_to_reg_in),
        .mem_write_in   (ex_mem_mem_write_in),
        .mem_read_in    (ex_mem_mem_read_in),
        .link_in        (ex_mem_link_in),
        .alu_result_out (ex_mem_alu_result_out),
        .write_data_out (ex_mem_write_data_out),
        .write_reg_out  (ex_mem_write_reg_out),
        .pc_plus4_out   (ex_mem_pc_plus4_out),
        .reg_write_out  (ex_mem_reg_write_out),
        .mem_to_reg_out (ex_mem_mem_to_reg_out),
        .mem_write_out  (ex_mem_mem_write_out),
        .mem_read_out   (ex_mem_mem_read_out),
        .link_out       (ex_mem_link_out)
    );
    
    mem_wb_reg u_mem_wb (
        .clk            (clk),
        .rst_n          (rst_n),
        .alu_result_in  (mem_wb_alu_result_in),
        .mem_data_in    (mem_wb_mem_data_in),
        .write_reg_in   (mem_wb_write_reg_in),
        .pc_plus4_in    (mem_wb_pc_plus4_in),
        .reg_write_in   (mem_wb_reg_write_in),
        .mem_to_reg_in  (mem_wb_mem_to_reg_in),
        .link_in        (mem_wb_link_in),
        .alu_result_out (mem_wb_alu_result_out),
        .mem_data_out   (mem_wb_mem_data_out),
        .write_reg_out  (mem_wb_write_reg_out),
        .pc_plus4_out   (mem_wb_pc_plus4_out),
        .reg_write_out  (mem_wb_reg_write_out),
        .mem_to_reg_out (mem_wb_mem_to_reg_out),
        .link_out       (mem_wb_link_out)
    );
    
    //--------------------------------------------------------------------------
    // 时钟生成
    //--------------------------------------------------------------------------
    initial begin
        clk = 1'b0;
        forever #(CLK_PERIOD/2) clk = ~clk;
    end

    //--------------------------------------------------------------------------
    // 主测试流程
    //--------------------------------------------------------------------------
    initial begin
        test_pass = 0;
        test_fail = 0;
        seed = 12345;
        
        $display("========================================");
        $display("Pipeline Registers Property Test");
        $display("Property 9: 流水线寄存器数据传递");
        $display("Validates: Requirements 2.6");
        $display("========================================");
        
        // 初始化信号
        rst_n = 1'b0;
        if_id_stall = 1'b0;
        if_id_flush = 1'b0;
        id_ex_flush = 1'b0;
        
        //======================================================================
        // Property 9.1: IF/ID 寄存器数据传递
        //======================================================================
        $display("\n--- Property 9.1: IF/ID Register Data Transfer ---");
        
        // 复位测试
        rst_n = 1'b0;
        #(CLK_PERIOD * 2);
        rst_n = 1'b1;
        @(posedge clk);
        
        // 随机数据传递测试
        for (i = 0; i < NUM_TESTS; i = i + 1) begin
            if_id_pc_in = $random(seed);
            if_id_pc_plus4_in = if_id_pc_in + 4;
            if_id_instruction_in = $random(seed);
            
            @(posedge clk);
            #1;
            
            if (if_id_pc_out == if_id_pc_in &&
                if_id_pc_plus4_out == if_id_pc_plus4_in &&
                if_id_instruction_out == if_id_instruction_in) begin
                test_pass = test_pass + 1;
            end
            else begin
                $display("FAIL: IF/ID transfer %0d", i);
                test_fail = test_fail + 1;
            end
        end
        $display("IF/ID data transfer: %0d/%0d passed", test_pass, NUM_TESTS);

        //======================================================================
        // Property 9.2: IF/ID 停顿功能
        //======================================================================
        $display("\n--- Property 9.2: IF/ID Stall Function ---");
        
        // 设置初始值
        if_id_pc_in = 32'hAAAAAAAA;
        if_id_pc_plus4_in = 32'hAAAAAAAA + 4;
        if_id_instruction_in = 32'h12345678;
        @(posedge clk);
        #1;
        
        // 启用停顿，改变输入
        if_id_stall = 1'b1;
        if_id_pc_in = 32'hBBBBBBBB;
        if_id_pc_plus4_in = 32'hBBBBBBBB + 4;
        if_id_instruction_in = 32'h87654321;
        @(posedge clk);
        #1;
        
        // 检查输出保持不变
        if (if_id_pc_out == 32'hAAAAAAAA &&
            if_id_instruction_out == 32'h12345678) begin
            $display("PASS: IF/ID stall holds data");
            test_pass = test_pass + 1;
        end
        else begin
            $display("FAIL: IF/ID stall did not hold data");
            test_fail = test_fail + 1;
        end
        
        if_id_stall = 1'b0;
        
        //======================================================================
        // Property 9.3: IF/ID 冲刷功能
        //======================================================================
        $display("\n--- Property 9.3: IF/ID Flush Function ---");
        
        // 设置非零值
        if_id_pc_in = 32'hCCCCCCCC;
        if_id_instruction_in = 32'hDDDDDDDD;
        @(posedge clk);
        #1;
        
        // 冲刷
        if_id_flush = 1'b1;
        @(posedge clk);
        #1;
        
        // 检查输出被清零（NOP）
        if (if_id_instruction_out == `NOP_INST) begin
            $display("PASS: IF/ID flush inserts NOP");
            test_pass = test_pass + 1;
        end
        else begin
            $display("FAIL: IF/ID flush did not insert NOP");
            test_fail = test_fail + 1;
        end
        
        if_id_flush = 1'b0;

        //======================================================================
        // Property 9.4: ID/EX 寄存器数据传递
        //======================================================================
        $display("\n--- Property 9.4: ID/EX Register Data Transfer ---");
        
        id_ex_flush = 1'b0;
        
        for (i = 0; i < NUM_TESTS; i = i + 1) begin
            id_ex_pc_plus4_in = $random(seed);
            id_ex_read_data1_in = $random(seed);
            id_ex_read_data2_in = $random(seed);
            id_ex_imm_extended_in = $random(seed);
            id_ex_rs_in = $random(seed) % 32;
            id_ex_rt_in = $random(seed) % 32;
            id_ex_rd_in = $random(seed) % 32;
            id_ex_shamt_in = $random(seed) % 32;
            id_ex_funct_in = $random(seed) % 64;
            id_ex_opcode_in = $random(seed) % 64;
            id_ex_reg_write_in = $random(seed) % 2;
            id_ex_alu_src_in = $random(seed) % 2;
            id_ex_alu_op_in = $random(seed) % 4;
            id_ex_reg_dst_in = $random(seed) % 2;
            
            @(posedge clk);
            #1;
            
            if (id_ex_pc_plus4_out == id_ex_pc_plus4_in &&
                id_ex_read_data1_out == id_ex_read_data1_in &&
                id_ex_read_data2_out == id_ex_read_data2_in &&
                id_ex_rs_out == id_ex_rs_in &&
                id_ex_rt_out == id_ex_rt_in &&
                id_ex_rd_out == id_ex_rd_in) begin
                test_pass = test_pass + 1;
            end
            else begin
                $display("FAIL: ID/EX transfer %0d", i);
                test_fail = test_fail + 1;
            end
        end
        $display("ID/EX data transfer: passed");
        
        //======================================================================
        // Property 9.5: ID/EX 冲刷功能
        //======================================================================
        $display("\n--- Property 9.5: ID/EX Flush Function ---");
        
        id_ex_reg_write_in = 1'b1;
        id_ex_mem_write_in = 1'b1;
        id_ex_mem_read_in = 1'b1;
        @(posedge clk);
        #1;
        
        id_ex_flush = 1'b1;
        @(posedge clk);
        #1;
        
        if (id_ex_reg_write_out == 1'b0 &&
            id_ex_mem_write_out == 1'b0 &&
            id_ex_mem_read_out == 1'b0) begin
            $display("PASS: ID/EX flush clears control signals");
            test_pass = test_pass + 1;
        end
        else begin
            $display("FAIL: ID/EX flush did not clear control signals");
            test_fail = test_fail + 1;
        end
        
        id_ex_flush = 1'b0;

        //======================================================================
        // Property 9.6: EX/MEM 寄存器数据传递
        //======================================================================
        $display("\n--- Property 9.6: EX/MEM Register Data Transfer ---");
        
        for (i = 0; i < NUM_TESTS; i = i + 1) begin
            ex_mem_alu_result_in = $random(seed);
            ex_mem_write_data_in = $random(seed);
            ex_mem_write_reg_in = $random(seed) % 32;
            ex_mem_pc_plus4_in = $random(seed);
            ex_mem_reg_write_in = $random(seed) % 2;
            ex_mem_mem_to_reg_in = $random(seed) % 2;
            ex_mem_mem_write_in = $random(seed) % 2;
            ex_mem_mem_read_in = $random(seed) % 2;
            ex_mem_link_in = $random(seed) % 2;
            
            @(posedge clk);
            #1;
            
            if (ex_mem_alu_result_out == ex_mem_alu_result_in &&
                ex_mem_write_data_out == ex_mem_write_data_in &&
                ex_mem_write_reg_out == ex_mem_write_reg_in &&
                ex_mem_reg_write_out == ex_mem_reg_write_in) begin
                test_pass = test_pass + 1;
            end
            else begin
                $display("FAIL: EX/MEM transfer %0d", i);
                test_fail = test_fail + 1;
            end
        end
        $display("EX/MEM data transfer: passed");
        
        //======================================================================
        // Property 9.7: MEM/WB 寄存器数据传递
        //======================================================================
        $display("\n--- Property 9.7: MEM/WB Register Data Transfer ---");
        
        for (i = 0; i < NUM_TESTS; i = i + 1) begin
            mem_wb_alu_result_in = $random(seed);
            mem_wb_mem_data_in = $random(seed);
            mem_wb_write_reg_in = $random(seed) % 32;
            mem_wb_pc_plus4_in = $random(seed);
            mem_wb_reg_write_in = $random(seed) % 2;
            mem_wb_mem_to_reg_in = $random(seed) % 2;
            mem_wb_link_in = $random(seed) % 2;
            
            @(posedge clk);
            #1;
            
            if (mem_wb_alu_result_out == mem_wb_alu_result_in &&
                mem_wb_mem_data_out == mem_wb_mem_data_in &&
                mem_wb_write_reg_out == mem_wb_write_reg_in &&
                mem_wb_reg_write_out == mem_wb_reg_write_in) begin
                test_pass = test_pass + 1;
            end
            else begin
                $display("FAIL: MEM/WB transfer %0d", i);
                test_fail = test_fail + 1;
            end
        end
        $display("MEM/WB data transfer: passed");

        //======================================================================
        // Property 9.8: 复位清零
        //======================================================================
        $display("\n--- Property 9.8: Reset Clears All Registers ---");
        
        // 设置非零值
        if_id_pc_in = 32'hFFFFFFFF;
        if_id_instruction_in = 32'hFFFFFFFF;
        id_ex_read_data1_in = 32'hFFFFFFFF;
        ex_mem_alu_result_in = 32'hFFFFFFFF;
        mem_wb_alu_result_in = 32'hFFFFFFFF;
        @(posedge clk);
        
        // 复位
        rst_n = 1'b0;
        @(posedge clk);
        #1;
        
        // 检查 IF/ID 复位
        if (if_id_instruction_out == `NOP_INST) begin
            $display("PASS: IF/ID reset to NOP");
            test_pass = test_pass + 1;
        end
        else begin
            $display("FAIL: IF/ID not reset");
            test_fail = test_fail + 1;
        end
        
        // 检查 ID/EX 复位
        if (id_ex_reg_write_out == 1'b0 && id_ex_mem_write_out == 1'b0) begin
            $display("PASS: ID/EX control signals reset");
            test_pass = test_pass + 1;
        end
        else begin
            $display("FAIL: ID/EX not reset");
            test_fail = test_fail + 1;
        end
        
        // 检查 EX/MEM 复位
        if (ex_mem_reg_write_out == 1'b0 && ex_mem_mem_write_out == 1'b0) begin
            $display("PASS: EX/MEM control signals reset");
            test_pass = test_pass + 1;
        end
        else begin
            $display("FAIL: EX/MEM not reset");
            test_fail = test_fail + 1;
        end
        
        // 检查 MEM/WB 复位
        if (mem_wb_reg_write_out == 1'b0) begin
            $display("PASS: MEM/WB control signals reset");
            test_pass = test_pass + 1;
        end
        else begin
            $display("FAIL: MEM/WB not reset");
            test_fail = test_fail + 1;
        end
        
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
        $dumpfile("test_pipeline_regs.vcd");
        $dumpvars(0, test_pipeline_regs);
    end

endmodule
