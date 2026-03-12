`timescale 1ns/1ps

module test_cpi_compare;
    reg clk, rst_n;
    
    // CPU1: 有前推
    wire [31:0] cpu1_pc, cpu1_inst, cpu1_reg_data;
    wire [4:0]  cpu1_reg_addr;
    wire [31:0] cpu1_cycles, cpu1_insts;
    wire        cpu1_done;
    
    // CPU2: 无前推
    wire [31:0] cpu2_pc, cpu2_inst, cpu2_reg_data;
    wire [4:0]  cpu2_reg_addr;
    wire [31:0] cpu2_cycles, cpu2_insts;
    wire        cpu2_done;
    
    mips_cpu_configurable #(.ENABLE_FORWARDING(1)) u_cpu_fwd (
        .clk(clk), .rst_n(rst_n),
        .debug_pc(cpu1_pc), .debug_inst(cpu1_inst),
        .debug_reg_data(cpu1_reg_data), .debug_reg_addr(cpu1_reg_addr),
        .cycle_count(cpu1_cycles), .inst_count(cpu1_insts),
        .program_done(cpu1_done)
    );
    
    mips_cpu_configurable #(.ENABLE_FORWARDING(0)) u_cpu_no_fwd (
        .clk(clk), .rst_n(rst_n),
        .debug_pc(cpu2_pc), .debug_inst(cpu2_inst),
        .debug_reg_data(cpu2_reg_data), .debug_reg_addr(cpu2_reg_addr),
        .cycle_count(cpu2_cycles), .inst_count(cpu2_insts),
        .program_done(cpu2_done)
    );
    
    // 时钟
    initial clk = 0;
    always #5 clk = ~clk;
    
    // 测试
    initial begin
        $display("=== CPI Compare Test ===");
        $display("Test Program: 20 consecutive RAW data hazard instructions");
        $display("");
        
        rst_n = 0;
        #20 rst_n = 1;
        
        // 等待两个CPU都完成
        wait(cpu1_done && cpu2_done);
        #10;
        
        $display("========== Results ==========");
        $display("");
        $display("[With Forwarding CPU]");
        $display("  Cycles: %d", cpu1_cycles);
        $display("  Instructions: %d", cpu1_insts);
        $display("  CPI: %f", $itor(cpu1_cycles) / $itor(cpu1_insts));
        $display("");
        $display("[Without Forwarding CPU]");
        $display("  Cycles: %d", cpu2_cycles);
        $display("  Instructions: %d", cpu2_insts);
        $display("  CPI: %f", $itor(cpu2_cycles) / $itor(cpu2_insts));
        $display("");
        $display("[Performance Improvement]");
        $display("  Cycles Saved: %d (%.1f%%)", 
                 cpu2_cycles - cpu1_cycles,
                 100.0 * (cpu2_cycles - cpu1_cycles) / cpu2_cycles);
        $display("==============================");
        
        $finish;
    end
    
endmodule
