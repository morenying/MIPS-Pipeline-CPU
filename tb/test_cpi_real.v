//==============================================================================
// Real CPI Measurement Test - 真实CPI测量
// Student ID: 2023212167
// 包含流水线填充和排空的完整开销
// 精确到小数点后两位
//==============================================================================

`timescale 1ns / 1ps

`include "defines.vh"

module test_cpi_real;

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
    
    // 计数器
    integer     cycle_count;        // 从复位释放开始的周期数
    integer     inst_count;         // 提交的指令数
    integer     stall_count;        // 停顿周期
    integer     flush_count;        // 冲刷次数
    
    // 测试控制
    integer     i;
    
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
    // 指令提交检测
    //--------------------------------------------------------------------------
    // 有效指令提交条件:
    // 1. 寄存器写回 (reg_write=1 且 目标不是$0)
    // 2. 存储指令 (SW) - 在EX/MEM阶段检测
    // 3. 分支/跳转指令 - 不写寄存器也不写内存，但也是有效指令
    //    这些在ID阶段就完成了，需要单独计数
    wire wb_writes_reg = u_dut.mem_wb_reg_write && (u_dut.mem_wb_write_reg != 5'd0);
    wire mem_writes = u_dut.ex_mem_mem_write;
    
    // 检测分支/跳转指令 (在ID阶段完成，不进入后续流水线)
    // 只有当分支实际发生时才计数，避免重复计数
    wire branch_inst_retired = u_dut.id_branch && !u_dut.stall_id;
    wire jump_inst_retired = (u_dut.id_jump || u_dut.id_jump_reg) && !u_dut.stall_id;
    
    // 综合指令提交
    wire inst_retired = rst_n && (wb_writes_reg || mem_writes);
    
    //--------------------------------------------------------------------------
    // 周期计数 (从复位释放开始)
    //--------------------------------------------------------------------------
    always @(posedge clk) begin
        if (!rst_n)
            cycle_count <= 0;
        else
            cycle_count <= cycle_count + 1;
    end
    
    //--------------------------------------------------------------------------
    // 指令提交计数
    //--------------------------------------------------------------------------
    always @(posedge clk) begin
        if (!rst_n)
            inst_count <= 0;
        else if (inst_retired)
            inst_count <= inst_count + 1;
    end
    
    //--------------------------------------------------------------------------
    // 停顿计数
    //--------------------------------------------------------------------------
    always @(posedge clk) begin
        if (!rst_n)
            stall_count <= 0;
        else if (u_dut.stall_if || u_dut.stall_id)
            stall_count <= stall_count + 1;
    end
    
    //--------------------------------------------------------------------------
    // 冲刷计数
    //--------------------------------------------------------------------------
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
    
    task init_test;
        begin
            rst_n = 1'b0;
            clear_all();
            #(CLK_PERIOD * 2);
        end
    endtask
    
    task start_test;
        begin
            rst_n = 1'b1;
            @(posedge clk);
        end
    endtask
    
    task wait_until_done;
        input integer expected_inst;
        input integer max_cycles;
        integer timeout;
        integer final_cycle;
        begin
            timeout = 0;
            // 等待所有指令提交完成
            while (inst_count < expected_inst && timeout < max_cycles) begin
                @(posedge clk);
                timeout = timeout + 1;
            end
            // 记录最终周期数（在流水线排空前）
            final_cycle = cycle_count;
            // 再等几个周期确保流水线排空（但不计入CPI）
            repeat(5) @(posedge clk);
        end
    endtask
    
    // 保存最终周期数用于CPI计算
    integer final_cycles;
    
    task report_cpi;
        input [255:0] test_name;
        input integer expected_inst;
        begin
            $display("");
            $display("  Cycles (total):     %0d", cycle_count);
            $display("  Instructions:       %0d", inst_count);
            $display("  Stall cycles:       %0d", stall_count);
            $display("  Flush events:       %0d", flush_count);
            
            if (inst_count > 0) begin
                cpi = 1.0 * cycle_count / inst_count;
                $display("");
                $display("  +========================================+");
                $display("  |         CPI = %0d.%02d                     |", 
                         $rtoi(cpi), $rtoi((cpi - $rtoi(cpi)) * 100));
                $display("  +========================================+");
            end else begin
                $display("  ERROR: No instructions completed!");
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
    
    function [31:0] J_TYPE;
        input [5:0]  opcode;
        input [25:0] addr;
        begin
            J_TYPE = {opcode, addr};
        end
    endfunction

    //--------------------------------------------------------------------------
    // 主测试流程
    //--------------------------------------------------------------------------
    initial begin
        $display("");
        $display("+==============================================================+");
        $display("|         MIPS CPU Real CPI Measurement                        |");
        $display("|         Student ID: 2023212167                               |");
        $display("|         All overhead included (fill + drain + hazards)       |");
        $display("+==============================================================+");
        
        //======================================================================
        // Test 1: 理想情况 - 无冒险的独立指令
        // N条独立指令，理论最优CPI = (N + 4) / N (5级流水线填充4周期)
        // 当N很大时趋近于1.0
        //======================================================================
        $display("");
        $display("================================================================");
        $display("Test 1: IDEAL - Independent Instructions (No Hazards)");
        $display("  20 independent ADDI instructions");
        $display("  Theoretical CPI = (20 + 4) / 20 = 1.20");
        $display("================================================================");
        
        init_test();
        
        // 20条独立ADDI指令
        u_dut.u_if_stage.u_imem.mem[0]  = I_TYPE(`OP_ADDI, 5'd0, 5'd1,  16'd1);
        u_dut.u_if_stage.u_imem.mem[1]  = I_TYPE(`OP_ADDI, 5'd0, 5'd2,  16'd2);
        u_dut.u_if_stage.u_imem.mem[2]  = I_TYPE(`OP_ADDI, 5'd0, 5'd3,  16'd3);
        u_dut.u_if_stage.u_imem.mem[3]  = I_TYPE(`OP_ADDI, 5'd0, 5'd4,  16'd4);
        u_dut.u_if_stage.u_imem.mem[4]  = I_TYPE(`OP_ADDI, 5'd0, 5'd5,  16'd5);
        u_dut.u_if_stage.u_imem.mem[5]  = I_TYPE(`OP_ADDI, 5'd0, 5'd6,  16'd6);
        u_dut.u_if_stage.u_imem.mem[6]  = I_TYPE(`OP_ADDI, 5'd0, 5'd7,  16'd7);
        u_dut.u_if_stage.u_imem.mem[7]  = I_TYPE(`OP_ADDI, 5'd0, 5'd8,  16'd8);
        u_dut.u_if_stage.u_imem.mem[8]  = I_TYPE(`OP_ADDI, 5'd0, 5'd9,  16'd9);
        u_dut.u_if_stage.u_imem.mem[9]  = I_TYPE(`OP_ADDI, 5'd0, 5'd10, 16'd10);
        u_dut.u_if_stage.u_imem.mem[10] = I_TYPE(`OP_ADDI, 5'd0, 5'd11, 16'd11);
        u_dut.u_if_stage.u_imem.mem[11] = I_TYPE(`OP_ADDI, 5'd0, 5'd12, 16'd12);
        u_dut.u_if_stage.u_imem.mem[12] = I_TYPE(`OP_ADDI, 5'd0, 5'd13, 16'd13);
        u_dut.u_if_stage.u_imem.mem[13] = I_TYPE(`OP_ADDI, 5'd0, 5'd14, 16'd14);
        u_dut.u_if_stage.u_imem.mem[14] = I_TYPE(`OP_ADDI, 5'd0, 5'd15, 16'd15);
        u_dut.u_if_stage.u_imem.mem[15] = I_TYPE(`OP_ADDI, 5'd0, 5'd16, 16'd16);
        u_dut.u_if_stage.u_imem.mem[16] = I_TYPE(`OP_ADDI, 5'd0, 5'd17, 16'd17);
        u_dut.u_if_stage.u_imem.mem[17] = I_TYPE(`OP_ADDI, 5'd0, 5'd18, 16'd18);
        u_dut.u_if_stage.u_imem.mem[18] = I_TYPE(`OP_ADDI, 5'd0, 5'd19, 16'd19);
        u_dut.u_if_stage.u_imem.mem[19] = I_TYPE(`OP_ADDI, 5'd0, 5'd20, 16'd20);
        
        start_test();
        wait_until_done(20, 50);
        report_cpi("Ideal", 20);


        //======================================================================
        // Test 2: 数据冒险 - 连续RAW依赖 (有前推)
        // 前推应该消除大部分停顿
        //======================================================================
        $display("");
        $display("================================================================");
        $display("Test 2: DATA HAZARDS - RAW Dependencies with Forwarding");
        $display("  10 dependent ADD instructions (chain)");
        $display("  With forwarding: should have minimal stalls");
        $display("================================================================");
        
        init_test();
        
        // 依赖链: 每条指令依赖前一条
        u_dut.u_if_stage.u_imem.mem[0]  = I_TYPE(`OP_ADDI, 5'd0, 5'd1, 16'd1);        // $1 = 1
        u_dut.u_if_stage.u_imem.mem[1]  = R_TYPE(5'd1, 5'd1, 5'd2, 5'd0, `FUNCT_ADD); // $2 = $1+$1 = 2
        u_dut.u_if_stage.u_imem.mem[2]  = R_TYPE(5'd2, 5'd2, 5'd3, 5'd0, `FUNCT_ADD); // $3 = $2+$2 = 4
        u_dut.u_if_stage.u_imem.mem[3]  = R_TYPE(5'd3, 5'd3, 5'd4, 5'd0, `FUNCT_ADD); // $4 = $3+$3 = 8
        u_dut.u_if_stage.u_imem.mem[4]  = R_TYPE(5'd4, 5'd4, 5'd5, 5'd0, `FUNCT_ADD); // $5 = $4+$4 = 16
        u_dut.u_if_stage.u_imem.mem[5]  = R_TYPE(5'd5, 5'd5, 5'd6, 5'd0, `FUNCT_ADD); // $6 = $5+$5 = 32
        u_dut.u_if_stage.u_imem.mem[6]  = R_TYPE(5'd6, 5'd6, 5'd7, 5'd0, `FUNCT_ADD); // $7 = $6+$6 = 64
        u_dut.u_if_stage.u_imem.mem[7]  = R_TYPE(5'd7, 5'd7, 5'd8, 5'd0, `FUNCT_ADD); // $8 = $7+$7 = 128
        u_dut.u_if_stage.u_imem.mem[8]  = R_TYPE(5'd8, 5'd8, 5'd9, 5'd0, `FUNCT_ADD); // $9 = $8+$8 = 256
        u_dut.u_if_stage.u_imem.mem[9]  = R_TYPE(5'd9, 5'd9, 5'd10, 5'd0, `FUNCT_ADD);// $10 = $9+$9 = 512
        
        start_test();
        wait_until_done(10, 50);
        report_cpi("Data Hazards (Forwarding)", 10);
        
        // 验证结果
        $display("  Verify: $10 = %0d (expected 512)", u_dut.u_id_stage.u_regfile.registers[10]);
        
        //======================================================================
        // Test 3: Load-Use冒险 - 必须停顿1周期
        //======================================================================
        $display("");
        $display("================================================================");
        $display("Test 3: LOAD-USE HAZARDS - Must Stall 1 Cycle");
        $display("  LW followed immediately by dependent instruction");
        $display("  Each LW-use pair adds 1 stall cycle");
        $display("================================================================");
        
        init_test();
        
        // 预存数据
        u_dut.u_mem_stage.u_dmem.mem[0] = 32'd100;
        u_dut.u_mem_stage.u_dmem.mem[1] = 32'd200;
        u_dut.u_mem_stage.u_dmem.mem[2] = 32'd300;
        
        // 5对 Load-Use (每对产生1个停顿)
        u_dut.u_if_stage.u_imem.mem[0]  = I_TYPE(`OP_LW, 5'd0, 5'd1, 16'd0);          // $1 = Mem[0] = 100
        u_dut.u_if_stage.u_imem.mem[1]  = R_TYPE(5'd1, 5'd1, 5'd2, 5'd0, `FUNCT_ADD); // $2 = $1+$1 (STALL)
        u_dut.u_if_stage.u_imem.mem[2]  = I_TYPE(`OP_LW, 5'd0, 5'd3, 16'd4);          // $3 = Mem[4] = 200
        u_dut.u_if_stage.u_imem.mem[3]  = R_TYPE(5'd3, 5'd3, 5'd4, 5'd0, `FUNCT_ADD); // $4 = $3+$3 (STALL)
        u_dut.u_if_stage.u_imem.mem[4]  = I_TYPE(`OP_LW, 5'd0, 5'd5, 16'd8);          // $5 = Mem[8] = 300
        u_dut.u_if_stage.u_imem.mem[5]  = R_TYPE(5'd5, 5'd5, 5'd6, 5'd0, `FUNCT_ADD); // $6 = $5+$5 (STALL)
        u_dut.u_if_stage.u_imem.mem[6]  = I_TYPE(`OP_LW, 5'd0, 5'd7, 16'd0);          // $7 = 100
        u_dut.u_if_stage.u_imem.mem[7]  = R_TYPE(5'd7, 5'd7, 5'd8, 5'd0, `FUNCT_ADD); // $8 = $7+$7 (STALL)
        u_dut.u_if_stage.u_imem.mem[8]  = I_TYPE(`OP_LW, 5'd0, 5'd9, 16'd4);          // $9 = 200
        u_dut.u_if_stage.u_imem.mem[9]  = R_TYPE(5'd9, 5'd9, 5'd10, 5'd0, `FUNCT_ADD);// $10 = $9+$9 (STALL)
        
        start_test();
        wait_until_done(10, 50);
        report_cpi("Load-Use Hazards", 10);
        
        // 验证
        $display("  Verify: $2=%0d, $4=%0d, $6=%0d, $8=%0d, $10=%0d", 
                 u_dut.u_id_stage.u_regfile.registers[2],
                 u_dut.u_id_stage.u_regfile.registers[4],
                 u_dut.u_id_stage.u_regfile.registers[6],
                 u_dut.u_id_stage.u_regfile.registers[8],
                 u_dut.u_id_stage.u_regfile.registers[10]);
        
        //======================================================================
        // Test 4: 分支冒险 - 分支跳转
        //======================================================================
        $display("");
        $display("================================================================");
        $display("Test 4: BRANCH HAZARDS - Taken Branches");
        $display("  BEQ/BNE with branch taken");
        $display("  Tests branch prediction and pipeline flush");
        $display("================================================================");
        
        init_test();
        
        // 简单分支测试
        u_dut.u_if_stage.u_imem.mem[0]  = I_TYPE(`OP_ADDI, 5'd0, 5'd1, 16'd5);    // $1 = 5
        u_dut.u_if_stage.u_imem.mem[1]  = I_TYPE(`OP_ADDI, 5'd0, 5'd2, 16'd5);    // $2 = 5
        u_dut.u_if_stage.u_imem.mem[2]  = I_TYPE(`OP_ADDI, 5'd0, 5'd3, 16'd10);   // $3 = 10
        u_dut.u_if_stage.u_imem.mem[3]  = I_TYPE(`OP_ADDI, 5'd0, 5'd4, 16'd20);   // $4 = 20
        // BEQ: $1 == $2, 跳转到 mem[7]
        u_dut.u_if_stage.u_imem.mem[4]  = I_TYPE(`OP_BEQ, 5'd1, 5'd2, 16'd2);     // skip 2 inst
        u_dut.u_if_stage.u_imem.mem[5]  = I_TYPE(`OP_ADDI, 5'd0, 5'd5, 16'd99);   // SKIPPED
        u_dut.u_if_stage.u_imem.mem[6]  = I_TYPE(`OP_ADDI, 5'd0, 5'd6, 16'd99);   // SKIPPED
        u_dut.u_if_stage.u_imem.mem[7]  = I_TYPE(`OP_ADDI, 5'd0, 5'd7, 16'd7);    // $7 = 7 (target)
        u_dut.u_if_stage.u_imem.mem[8]  = I_TYPE(`OP_ADDI, 5'd0, 5'd8, 16'd8);    // $8 = 8
        
        start_test();
        wait_until_done(7, 50);  // 7条有效指令 (2条被跳过)
        report_cpi("Branch Hazards", 7);
        
        // 验证跳转正确
        $display("  Verify: $5=%0d (should be 0), $7=%0d (should be 7)", 
                 u_dut.u_id_stage.u_regfile.registers[5],
                 u_dut.u_id_stage.u_regfile.registers[7]);


        //======================================================================
        // Test 5: 混合负载 - 真实程序模拟
        //======================================================================
        $display("");
        $display("================================================================");
        $display("Test 5: MIXED WORKLOAD - Realistic Program");
        $display("  Combination of ALU, Memory, Branch operations");
        $display("================================================================");
        
        init_test();
        
        // 预存数据
        u_dut.u_mem_stage.u_dmem.mem[0] = 32'd10;
        u_dut.u_mem_stage.u_dmem.mem[1] = 32'd20;
        
        // 混合指令
        u_dut.u_if_stage.u_imem.mem[0]  = I_TYPE(`OP_ADDI, 5'd0, 5'd1, 16'd1);        // $1 = 1
        u_dut.u_if_stage.u_imem.mem[1]  = I_TYPE(`OP_ADDI, 5'd0, 5'd2, 16'd2);        // $2 = 2
        u_dut.u_if_stage.u_imem.mem[2]  = R_TYPE(5'd1, 5'd2, 5'd3, 5'd0, `FUNCT_ADD); // $3 = 3
        u_dut.u_if_stage.u_imem.mem[3]  = I_TYPE(`OP_SW, 5'd0, 5'd3, 16'd8);          // Mem[8] = 3
        u_dut.u_if_stage.u_imem.mem[4]  = I_TYPE(`OP_LW, 5'd0, 5'd4, 16'd0);          // $4 = 10
        u_dut.u_if_stage.u_imem.mem[5]  = I_TYPE(`OP_ADDI, 5'd0, 5'd5, 16'd10);       // $5 = 10 (no hazard)
        u_dut.u_if_stage.u_imem.mem[6]  = R_TYPE(5'd4, 5'd5, 5'd6, 5'd0, `FUNCT_ADD); // $6 = $4+$5 = 20
        u_dut.u_if_stage.u_imem.mem[7]  = I_TYPE(`OP_LW, 5'd0, 5'd7, 16'd4);          // $7 = 20
        u_dut.u_if_stage.u_imem.mem[8]  = R_TYPE(5'd6, 5'd7, 5'd8, 5'd0, `FUNCT_ADD); // $8 = 20+20 = 40 (load-use)
        u_dut.u_if_stage.u_imem.mem[9]  = I_TYPE(`OP_SW, 5'd0, 5'd8, 16'd12);         // Mem[12] = 40
        u_dut.u_if_stage.u_imem.mem[10] = I_TYPE(`OP_ADDI, 5'd0, 5'd9, 16'd40);       // $9 = 40
        u_dut.u_if_stage.u_imem.mem[11] = I_TYPE(`OP_BEQ, 5'd8, 5'd9, 16'd2);         // if $8==$9, skip 2
        u_dut.u_if_stage.u_imem.mem[12] = I_TYPE(`OP_ADDI, 5'd0, 5'd10, 16'd99);      // SKIPPED
        u_dut.u_if_stage.u_imem.mem[13] = I_TYPE(`OP_ADDI, 5'd0, 5'd11, 16'd99);      // SKIPPED
        u_dut.u_if_stage.u_imem.mem[14] = I_TYPE(`OP_ADDI, 5'd0, 5'd12, 16'd12);      // $12 = 12 (target)
        u_dut.u_if_stage.u_imem.mem[15] = R_TYPE(5'd8, 5'd12, 5'd13, 5'd0, `FUNCT_ADD);// $13 = 40+12 = 52
        
        start_test();
        wait_until_done(14, 60);  // 14条有效指令
        report_cpi("Mixed Workload", 14);
        
        $display("  Verify: $8=%0d, $13=%0d", 
                 u_dut.u_id_stage.u_regfile.registers[8],
                 u_dut.u_id_stage.u_regfile.registers[13]);
        
        //======================================================================
        // Test 6: 学号计算 - 2023212167
        //======================================================================
        $display("");
        $display("================================================================");
        $display("Test 6: STUDENT ID CALCULATION - 2023212167");
        $display("  Calculate each digit using different instructions");
        $display("================================================================");
        
        init_test();
        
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
        
        start_test();
        wait_until_done(15, 50);
        report_cpi("Student ID Calculation", 15);
        
        // 验证学号
        $display("");
        $display("  +--------------------------------------------------+");
        $display("  | Student ID Verification                          |");
        $display("  | $s0 $s1 $s2 $s3 $s4 $s5 $s6 $s7 $t8 $t9          |");
        $display("  |  %0d   %0d   %0d   %0d   %0d   %0d   %0d   %0d   %0d   %0d           |",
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
        $display("  +--------------------------------------------------+");
        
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
            $display("  Result: 2023212167 [CORRECT]");
        else
            $display("  Result: VERIFICATION FAILED!");
        
        //======================================================================
        // Summary
        //======================================================================
        $display("");
        $display("+==============================================================+");
        $display("|                    CPI SUMMARY                               |");
        $display("+==============================================================+");
        $display("|  Test                    | Theoretical | Notes               |");
        $display("|--------------------------|-------------|---------------------|");
        $display("|  1. Ideal (20 inst)      | 1.20        | (20+4)/20           |");
        $display("|  2. RAW Forwarding       | ~1.40       | With forwarding     |");
        $display("|  3. Load-Use             | ~1.90       | 5 stalls in 10 inst |");
        $display("|  4. Branch               | ~1.50-2.00  | Prediction dependent|");
        $display("|  5. Mixed                | ~1.50-2.00  | Realistic workload  |");
        $display("|  6. Student ID           | ~1.30       | Mostly ALU ops      |");
        $display("+==============================================================+");
        $display("");
        $display("  For 5-stage pipeline:");
        $display("  - Ideal CPI (infinite instructions) = 1.00");
        $display("  - Practical CPI with N instructions = (N + 4) / N + hazard_penalty");
        $display("  - Typical real-world CPI = 1.20 ~ 2.00");
        $display("");
        
        #100;
        $finish;
    end
    
    //--------------------------------------------------------------------------
    // 波形输出
    //--------------------------------------------------------------------------
    initial begin
        $dumpfile("test_cpi_real.vcd");
        $dumpvars(0, test_cpi_real);
    end

endmodule
