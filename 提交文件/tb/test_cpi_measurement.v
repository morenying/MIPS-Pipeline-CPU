//==============================================================================
// CPI Measurement Test - CPI性能测量测试
// Student ID: 2023212167
// 测量不同场景下的CPI (Cycles Per Instruction)
//==============================================================================

`timescale 1ns / 1ps

`include "defines.vh"

module test_cpi_measurement;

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
    
    // 性能计数器
    integer     cycle_count;
    integer     inst_count;
    integer     stall_count;
    integer     flush_count;
    
    // 测试控制
    integer     i;
    integer     start_cycle;
    integer     end_cycle;
    integer     test_inst_count;
    
    // CPI计算
    real        cpi;
    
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
    // 性能计数器
    //--------------------------------------------------------------------------
    
    // 周期计数
    always @(posedge clk) begin
        if (!rst_n)
            cycle_count <= 0;
        else
            cycle_count <= cycle_count + 1;
    end
    
    // 指令提交计数 (WB阶段有有效写回)
    // 判断条件: reg_write=1 且 write_reg!=0，或者是SW指令，或者是分支/跳转
    wire wb_valid_inst = (u_dut.mem_wb_reg_write && u_dut.mem_wb_write_reg != 5'd0);
    wire mem_store_inst = u_dut.ex_mem_mem_write;
    wire inst_retired = rst_n && (wb_valid_inst || mem_store_inst);
    
    always @(posedge clk) begin
        if (!rst_n)
            inst_count <= 0;
        else if (inst_retired)
            inst_count <= inst_count + 1;
    end
    
    // 停顿计数
    always @(posedge clk) begin
        if (!rst_n)
            stall_count <= 0;
        else if (u_dut.stall_if || u_dut.stall_id)
            stall_count <= stall_count + 1;
    end
    
    // 冲刷计数
    always @(posedge clk) begin
        if (!rst_n)
            flush_count <= 0;
        else if (u_dut.flush_if_id || u_dut.flush_id_ex)
            flush_count <= flush_count + 1;
    end
    
    //--------------------------------------------------------------------------
    // 辅助任务
    //--------------------------------------------------------------------------
    task clear_all;
        begin
            for (i = 0; i < 256; i = i + 1)
                u_dut.u_if_stage.u_imem.mem[i] = 32'h00000000;
            for (i = 0; i < 32; i = i + 1)
                u_dut.u_id_stage.u_regfile.registers[i] = 32'h00000000;
            for (i = 0; i < 64; i = i + 1)
                u_dut.u_branch_pred.bht[i] = 2'b01;
            for (i = 0; i < 1024; i = i + 1)
                u_dut.u_mem_stage.u_dmem.mem[i] = 32'h00000000;
        end
    endtask
    
    task load_and_reset;
        begin
            rst_n = 1'b0;
            clear_all();
            cycle_count = 0;
            inst_count = 0;
            stall_count = 0;
            flush_count = 0;
            #(CLK_PERIOD * 2);
        end
    endtask
    
    task release_reset;
        begin
            #(CLK_PERIOD);
            rst_n = 1'b1;
            @(posedge clk);
        end
    endtask
    
    task wait_cycles;
        input integer n;
        begin
            repeat(n) @(posedge clk);
        end
    endtask
    
    task report_cpi;
        input [255:0] test_name;
        input integer expected_inst;
        integer effective_cycles;
        begin
            // 减去流水线填充周期 (约4-5个周期)
            // 实际有效周期 = 总周期 - 流水线延迟
            effective_cycles = cycle_count - 4;  // 5级流水线需要4周期填充
            if (effective_cycles < 1) effective_cycles = cycle_count;
            
            if (inst_count > 0) begin
                cpi = 1.0 * effective_cycles / inst_count;
                $display("  Total Cycles:     %0d", cycle_count);
                $display("  Effective Cycles: %0d (excluding pipeline fill)", effective_cycles);
                $display("  Instructions:     %0d (expected: %0d)", inst_count, expected_inst);
                $display("  Stalls:           %0d", stall_count);
                $display("  Flushes:          %0d", flush_count);
                $display("  CPI:              %0.2f", cpi);
                if (cpi < 1.2)
                    $display("  Rating:           EXCELLENT (CPI < 1.2)");
                else if (cpi < 1.5)
                    $display("  Rating:           GOOD (CPI < 1.5)");
                else if (cpi < 2.0)
                    $display("  Rating:           FAIR (CPI < 2.0)");
                else
                    $display("  Rating:           NEEDS IMPROVEMENT (CPI >= 2.0)");
            end else begin
                $display("  ERROR: No instructions retired!");
            end
        end
    endtask

    //--------------------------------------------------------------------------
    // 指令编码函数
    //--------------------------------------------------------------------------
    function [31:0] R_TYPE;
        input [4:0]  rs, rt, rd;
        input [4:0]  shamt;
        input [5:0]  funct;
        begin
            R_TYPE = {6'b000000, rs, rt, rd, shamt, funct};
        end
    endfunction
    
    function [31:0] I_TYPE;
        input [5:0]  opcode;
        input [4:0]  rs, rt;
        input [15:0] imm;
        begin
            I_TYPE = {opcode, rs, rt, imm};
        end
    endfunction


    //--------------------------------------------------------------------------
    // 主测试流程
    //--------------------------------------------------------------------------
    initial begin
        $display("");
        $display("+--------------------------------------------------------------+");
        $display("|           MIPS CPU CPI Measurement Test                      |");
        $display("|           Student ID: 2023212167                             |");
        $display("+--------------------------------------------------------------+");
        $display("");
        
        //======================================================================
        // Test 1: Ideal CPI (No Hazards)
        // 连续独立指令，无数据依赖，无分支
        // 理想CPI应该接近1.0
        //======================================================================
        $display("================================================================");
        $display("Test 1: IDEAL CPI (No Hazards)");
        $display("  - 10 independent ADDI instructions");
        $display("  - No data dependencies");
        $display("  - Expected CPI: ~1.0");
        $display("================================================================");
        
        load_and_reset();
        
        // 10条独立的ADDI指令，写入不同寄存器
        u_dut.u_if_stage.u_imem.mem[0]  = I_TYPE(`OP_ADDI, 5'd0, 5'd1,  16'd1);   // $1 = 1
        u_dut.u_if_stage.u_imem.mem[1]  = I_TYPE(`OP_ADDI, 5'd0, 5'd2,  16'd2);   // $2 = 2
        u_dut.u_if_stage.u_imem.mem[2]  = I_TYPE(`OP_ADDI, 5'd0, 5'd3,  16'd3);   // $3 = 3
        u_dut.u_if_stage.u_imem.mem[3]  = I_TYPE(`OP_ADDI, 5'd0, 5'd4,  16'd4);   // $4 = 4
        u_dut.u_if_stage.u_imem.mem[4]  = I_TYPE(`OP_ADDI, 5'd0, 5'd5,  16'd5);   // $5 = 5
        u_dut.u_if_stage.u_imem.mem[5]  = I_TYPE(`OP_ADDI, 5'd0, 5'd6,  16'd6);   // $6 = 6
        u_dut.u_if_stage.u_imem.mem[6]  = I_TYPE(`OP_ADDI, 5'd0, 5'd7,  16'd7);   // $7 = 7
        u_dut.u_if_stage.u_imem.mem[7]  = I_TYPE(`OP_ADDI, 5'd0, 5'd8,  16'd8);   // $8 = 8
        u_dut.u_if_stage.u_imem.mem[8]  = I_TYPE(`OP_ADDI, 5'd0, 5'd9,  16'd9);   // $9 = 9
        u_dut.u_if_stage.u_imem.mem[9]  = I_TYPE(`OP_ADDI, 5'd0, 5'd10, 16'd10);  // $10 = 10
        // NOPs
        u_dut.u_if_stage.u_imem.mem[10] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[11] = 32'h00000000;
        
        release_reset();
        wait_cycles(20);  // 等待流水线排空
        
        report_cpi("Ideal CPI", 10);
        
        //======================================================================
        // Test 2: Data Hazards (RAW with Forwarding)
        // 连续数据依赖，测试前推效率
        // 有前推时CPI应该接近1.0
        //======================================================================
        $display("");
        $display("================================================================");
        $display("Test 2: DATA HAZARDS (RAW with Forwarding)");
        $display("  - Chain of dependent ADD instructions");
        $display("  - Tests EX-to-EX and MEM-to-EX forwarding");
        $display("  - Expected CPI: ~1.0 (with forwarding)");
        $display("================================================================");
        
        load_and_reset();
        
        // 依赖链: $1 -> $2 -> $3 -> $4 -> $5
        u_dut.u_if_stage.u_imem.mem[0] = I_TYPE(`OP_ADDI, 5'd0, 5'd1, 16'd1);     // $1 = 1
        u_dut.u_if_stage.u_imem.mem[1] = R_TYPE(5'd1, 5'd1, 5'd2, 5'd0, `FUNCT_ADD);  // $2 = $1 + $1 = 2
        u_dut.u_if_stage.u_imem.mem[2] = R_TYPE(5'd2, 5'd2, 5'd3, 5'd0, `FUNCT_ADD);  // $3 = $2 + $2 = 4
        u_dut.u_if_stage.u_imem.mem[3] = R_TYPE(5'd3, 5'd3, 5'd4, 5'd0, `FUNCT_ADD);  // $4 = $3 + $3 = 8
        u_dut.u_if_stage.u_imem.mem[4] = R_TYPE(5'd4, 5'd4, 5'd5, 5'd0, `FUNCT_ADD);  // $5 = $4 + $4 = 16
        u_dut.u_if_stage.u_imem.mem[5] = R_TYPE(5'd5, 5'd5, 5'd6, 5'd0, `FUNCT_ADD);  // $6 = $5 + $5 = 32
        u_dut.u_if_stage.u_imem.mem[6] = R_TYPE(5'd6, 5'd6, 5'd7, 5'd0, `FUNCT_ADD);  // $7 = $6 + $6 = 64
        u_dut.u_if_stage.u_imem.mem[7] = R_TYPE(5'd7, 5'd7, 5'd8, 5'd0, `FUNCT_ADD);  // $8 = $7 + $7 = 128
        // NOPs
        u_dut.u_if_stage.u_imem.mem[8] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[9] = 32'h00000000;
        
        release_reset();
        wait_cycles(20);
        
        report_cpi("Data Hazards (Forwarding)", 8);
        
        //======================================================================
        // Test 3: Load-Use Hazards
        // LW后立即使用，必须停顿1周期
        // CPI应该 > 1.0
        //======================================================================
        $display("");
        $display("================================================================");
        $display("Test 3: LOAD-USE HAZARDS");
        $display("  - LW followed by dependent instruction");
        $display("  - Requires 1-cycle stall");
        $display("  - Expected CPI: ~1.5");
        $display("================================================================");
        
        load_and_reset();
        
        // 预存数据
        u_dut.u_mem_stage.u_dmem.mem[0] = 32'd100;
        u_dut.u_mem_stage.u_dmem.mem[1] = 32'd200;
        
        // Load-Use模式
        u_dut.u_if_stage.u_imem.mem[0] = I_TYPE(`OP_LW, 5'd0, 5'd1, 16'd0);       // $1 = Mem[0] = 100
        u_dut.u_if_stage.u_imem.mem[1] = R_TYPE(5'd1, 5'd1, 5'd2, 5'd0, `FUNCT_ADD);  // $2 = $1 + $1 (STALL)
        u_dut.u_if_stage.u_imem.mem[2] = I_TYPE(`OP_LW, 5'd0, 5'd3, 16'd4);       // $3 = Mem[4] = 200
        u_dut.u_if_stage.u_imem.mem[3] = R_TYPE(5'd3, 5'd3, 5'd4, 5'd0, `FUNCT_ADD);  // $4 = $3 + $3 (STALL)
        u_dut.u_if_stage.u_imem.mem[4] = I_TYPE(`OP_LW, 5'd0, 5'd5, 16'd0);       // $5 = Mem[0] = 100
        u_dut.u_if_stage.u_imem.mem[5] = R_TYPE(5'd5, 5'd5, 5'd6, 5'd0, `FUNCT_ADD);  // $6 = $5 + $5 (STALL)
        // NOPs
        u_dut.u_if_stage.u_imem.mem[6] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[7] = 32'h00000000;
        
        release_reset();
        wait_cycles(20);
        
        report_cpi("Load-Use Hazards", 6);
        
        //======================================================================
        // Test 4: Branch Hazards (Taken)
        // 分支跳转，测试分支预测
        //======================================================================
        $display("");
        $display("================================================================");
        $display("Test 4: BRANCH HAZARDS (Taken Branches)");
        $display("  - BEQ instructions that are taken");
        $display("  - Tests branch prediction and flush");
        $display("  - Expected CPI: depends on prediction accuracy");
        $display("================================================================");
        
        load_and_reset();
        
        // 设置相等的值用于BEQ
        u_dut.u_if_stage.u_imem.mem[0] = I_TYPE(`OP_ADDI, 5'd0, 5'd1, 16'd5);     // $1 = 5
        u_dut.u_if_stage.u_imem.mem[1] = I_TYPE(`OP_ADDI, 5'd0, 5'd2, 16'd5);     // $2 = 5
        u_dut.u_if_stage.u_imem.mem[2] = I_TYPE(`OP_ADDI, 5'd0, 5'd3, 16'd10);    // $3 = 10
        // BEQ跳转
        u_dut.u_if_stage.u_imem.mem[3] = I_TYPE(`OP_BEQ, 5'd1, 5'd2, 16'd2);      // if $1==$2, skip 2
        u_dut.u_if_stage.u_imem.mem[4] = I_TYPE(`OP_ADDI, 5'd0, 5'd4, 16'd99);    // skipped
        u_dut.u_if_stage.u_imem.mem[5] = I_TYPE(`OP_ADDI, 5'd0, 5'd5, 16'd99);    // skipped
        u_dut.u_if_stage.u_imem.mem[6] = I_TYPE(`OP_ADDI, 5'd0, 5'd6, 16'd6);     // $6 = 6 (target)
        u_dut.u_if_stage.u_imem.mem[7] = I_TYPE(`OP_ADDI, 5'd0, 5'd7, 16'd7);     // $7 = 7
        // NOPs
        u_dut.u_if_stage.u_imem.mem[8] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[9] = 32'h00000000;
        
        release_reset();
        wait_cycles(25);
        
        report_cpi("Branch Hazards (Taken)", 6);
        
        //======================================================================
        // Test 5: Mixed Workload (Realistic)
        // 混合负载，模拟真实程序
        //======================================================================
        $display("");
        $display("================================================================");
        $display("Test 5: MIXED WORKLOAD (Realistic)");
        $display("  - Combination of ALU, Memory, Branch");
        $display("  - Simulates real program behavior");
        $display("  - Expected CPI: 1.2 ~ 2.0");
        $display("================================================================");
        
        load_and_reset();
        
        // 预存数据
        u_dut.u_mem_stage.u_dmem.mem[0] = 32'd10;
        
        // 混合指令序列
        u_dut.u_if_stage.u_imem.mem[0]  = I_TYPE(`OP_ADDI, 5'd0, 5'd1, 16'd1);    // $1 = 1
        u_dut.u_if_stage.u_imem.mem[1]  = I_TYPE(`OP_ADDI, 5'd0, 5'd2, 16'd2);    // $2 = 2
        u_dut.u_if_stage.u_imem.mem[2]  = R_TYPE(5'd1, 5'd2, 5'd3, 5'd0, `FUNCT_ADD); // $3 = $1+$2 = 3
        u_dut.u_if_stage.u_imem.mem[3]  = I_TYPE(`OP_SW, 5'd0, 5'd3, 16'd4);      // Mem[4] = $3
        u_dut.u_if_stage.u_imem.mem[4]  = I_TYPE(`OP_LW, 5'd0, 5'd4, 16'd0);      // $4 = Mem[0] = 10
        u_dut.u_if_stage.u_imem.mem[5]  = I_TYPE(`OP_ADDI, 5'd0, 5'd5, 16'd10);   // $5 = 10 (no hazard)
        u_dut.u_if_stage.u_imem.mem[6]  = I_TYPE(`OP_BEQ, 5'd4, 5'd5, 16'd2);     // if $4==$5, skip 2
        u_dut.u_if_stage.u_imem.mem[7]  = I_TYPE(`OP_ADDI, 5'd0, 5'd6, 16'd99);   // skipped
        u_dut.u_if_stage.u_imem.mem[8]  = I_TYPE(`OP_ADDI, 5'd0, 5'd7, 16'd99);   // skipped
        u_dut.u_if_stage.u_imem.mem[9]  = I_TYPE(`OP_ADDI, 5'd0, 5'd8, 16'd8);    // $8 = 8 (target)
        u_dut.u_if_stage.u_imem.mem[10] = R_TYPE(5'd3, 5'd8, 5'd9, 5'd0, `FUNCT_ADD); // $9 = $3+$8 = 11
        // NOPs
        u_dut.u_if_stage.u_imem.mem[11] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[12] = 32'h00000000;
        
        release_reset();
        wait_cycles(30);
        
        report_cpi("Mixed Workload", 9);


        //======================================================================
        // Test 6: Student ID Calculation (2023212167)
        // 用学号计算测试CPI
        //======================================================================
        $display("");
        $display("================================================================");
        $display("Test 6: STUDENT ID CALCULATION (2023212167)");
        $display("  - Calculate student ID digits using various instructions");
        $display("  - Tests overall CPU efficiency");
        $display("================================================================");
        
        load_and_reset();
        
        // 准备基础值
        u_dut.u_if_stage.u_imem.mem[0]  = I_TYPE(`OP_ADDIU, 5'd0, 5'd8, 16'd1);   // $t0 = 1
        u_dut.u_if_stage.u_imem.mem[1]  = I_TYPE(`OP_ADDI, 5'd0, 5'd9, 16'd2);    // $t1 = 2
        u_dut.u_if_stage.u_imem.mem[2]  = I_TYPE(`OP_ORI, 5'd0, 5'd10, 16'd3);    // $t2 = 3
        u_dut.u_if_stage.u_imem.mem[3]  = I_TYPE(`OP_ORI, 5'd0, 5'd11, 16'd5);    // $t3 = 5
        u_dut.u_if_stage.u_imem.mem[4]  = I_TYPE(`OP_ORI, 5'd0, 5'd12, 16'd7);    // $t4 = 7
        
        // 计算学号数字
        u_dut.u_if_stage.u_imem.mem[5]  = R_TYPE(5'd8, 5'd8, 5'd16, 5'd0, `FUNCT_ADD);   // $s0 = 1+1 = 2
        u_dut.u_if_stage.u_imem.mem[6]  = R_TYPE(5'd8, 5'd0, 5'd17, 5'd0, `FUNCT_AND);   // $s1 = 1&0 = 0
        u_dut.u_if_stage.u_imem.mem[7]  = R_TYPE(5'd0, 5'd8, 5'd18, 5'd1, `FUNCT_SLL);   // $s2 = 1<<1 = 2
        u_dut.u_if_stage.u_imem.mem[8]  = R_TYPE(5'd8, 5'd9, 5'd19, 5'd0, `FUNCT_OR);    // $s3 = 1|2 = 3
        u_dut.u_if_stage.u_imem.mem[9]  = R_TYPE(5'd8, 5'd8, 5'd20, 5'd0, `FUNCT_ADDU);  // $s4 = 1+1 = 2
        u_dut.u_if_stage.u_imem.mem[10] = R_TYPE(5'd0, 5'd9, 5'd21, 5'd1, `FUNCT_SRL);   // $s5 = 2>>1 = 1
        u_dut.u_if_stage.u_imem.mem[11] = R_TYPE(5'd10, 5'd8, 5'd22, 5'd0, `FUNCT_SUB);  // $s6 = 3-1 = 2
        u_dut.u_if_stage.u_imem.mem[12] = R_TYPE(5'd8, 5'd9, 5'd23, 5'd0, `FUNCT_SLT);   // $s7 = (1<2) = 1
        u_dut.u_if_stage.u_imem.mem[13] = R_TYPE(5'd11, 5'd10, 5'd24, 5'd0, `FUNCT_XOR); // $t8 = 5^3 = 6
        u_dut.u_if_stage.u_imem.mem[14] = R_TYPE(5'd12, 5'd0, 5'd25, 5'd0, `FUNCT_SUBU); // $t9 = 7-0 = 7
        // NOPs
        u_dut.u_if_stage.u_imem.mem[15] = 32'h00000000;
        u_dut.u_if_stage.u_imem.mem[16] = 32'h00000000;
        
        release_reset();
        wait_cycles(25);
        
        report_cpi("Student ID Calculation", 15);
        
        // 验证学号
        $display("");
        $display("  Student ID Verification:");
        $display("  $s0=$s1=$s2=$s3=$s4=$s5=$s6=$s7=$t8=$t9");
        $display("    %0d   %0d   %0d   %0d   %0d   %0d   %0d   %0d   %0d   %0d",
                 u_dut.u_id_stage.u_regfile.registers[16],
                 u_dut.u_id_stage.u_regfile.registers[17],
                 u_dut.u_id_stage.u_regfile.registers[18],
                 u_dut.u_id_stage.u_regfile.registers[19],
                 u_dut.u_id_stage.u_regfile.registers[20],
                 u_dut.u_id_stage.u_regfile.registers[21],
                 u_dut.u_id_stage.u_regfile.registers[22],
                 u_dut.u_id_stage.u_regfile.registers[23],
                 u_dut.u_id_stage.u_regfile.registers[24],
                 u_dut.u_id_stage.u_regfile.registers[25]);
        
        if (u_dut.u_id_stage.u_regfile.registers[16] == 2 &&
            u_dut.u_id_stage.u_regfile.registers[17] == 0 &&
            u_dut.u_id_stage.u_regfile.registers[18] == 2 &&
            u_dut.u_id_stage.u_regfile.registers[19] == 3 &&
            u_dut.u_id_stage.u_regfile.registers[20] == 2 &&
            u_dut.u_id_stage.u_regfile.registers[21] == 1 &&
            u_dut.u_id_stage.u_regfile.registers[22] == 2 &&
            u_dut.u_id_stage.u_regfile.registers[23] == 1 &&
            u_dut.u_id_stage.u_regfile.registers[24] == 6 &&
            u_dut.u_id_stage.u_regfile.registers[25] == 7)
            $display("  Result: 2023212167 [VERIFIED]");
        else
            $display("  Result: VERIFICATION FAILED");
        
        //======================================================================
        // Summary
        //======================================================================
        $display("");
        $display("================================================================");
        $display("                    CPI MEASUREMENT SUMMARY                     ");
        $display("================================================================");
        $display("");
        $display("  Test Scenario              | Expected CPI | Notes");
        $display("  ---------------------------|--------------|------------------");
        $display("  1. Ideal (No Hazards)      | ~1.0         | Baseline");
        $display("  2. Data Hazards (Forward)  | ~1.0         | With forwarding");
        $display("  3. Load-Use Hazards        | ~1.5         | 1-cycle stall");
        $display("  4. Branch Hazards          | ~1.5-2.0     | Prediction dependent");
        $display("  5. Mixed Workload          | ~1.2-2.0     | Realistic");
        $display("  6. Student ID Calc         | ~1.0-1.2     | Mostly ALU ops");
        $display("");
        $display("  CPI Rating Guide:");
        $display("  - EXCELLENT: CPI < 1.5 (efficient pipeline)");
        $display("  - GOOD:      CPI < 2.0 (acceptable performance)");
        $display("  - FAIR:      CPI < 3.0 (room for improvement)");
        $display("  - POOR:      CPI >= 3.0 (significant stalls)");
        $display("");
        $display("  For a 5-stage pipeline with forwarding:");
        $display("  - Ideal CPI = 1.0");
        $display("  - Typical CPI = 1.2 ~ 1.8");
        $display("");
        $display("================================================================");
        
        #100;
        $finish;
    end
    
    //--------------------------------------------------------------------------
    // 波形输出
    //--------------------------------------------------------------------------
    initial begin
        $dumpfile("test_cpi_measurement.vcd");
        $dumpvars(0, test_cpi_measurement);
    end

endmodule
