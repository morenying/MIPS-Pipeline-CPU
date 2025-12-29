//==============================================================================
// Simple Load-Use Hazard Test - Load-Use冒险演示
// 2 instructions, ~10 cycles, shows 1 stall cycle
//==============================================================================

`timescale 1ns / 1ps
`include "defines.vh"

module test_loaduse_simple;

    parameter CLK_PERIOD = 20;
    
    reg clk, rst_n;
    integer i;
    
    // Key signals for GTKWave
    wire [31:0] pc, inst;
    wire        stall_if, stall_id;
    wire        flush_if_id, flush_id_ex;
    wire [1:0]  forward_a, forward_b;
    wire [31:0] alu_result;
    wire [4:0]  wb_reg;
    wire [31:0] wb_data;
    wire        mem_read;
    
    // Register values
    wire [31:0] reg_t0, reg_t1;
    
    mips_cpu_top u_dut (
        .clk(clk), .rst_n(rst_n),
        .debug_pc(), .debug_inst(), .debug_reg_data(), .debug_reg_addr()
    );
    
    initial begin
        clk = 0;
        forever #(CLK_PERIOD/2) clk = ~clk;
    end
    
    // Connect signals
    assign pc         = u_dut.if_pc;
    assign inst       = u_dut.if_instruction;
    assign stall_if   = u_dut.stall_if;
    assign stall_id   = u_dut.stall_id;
    assign flush_if_id = u_dut.flush_if_id;
    assign flush_id_ex = u_dut.flush_id_ex;
    assign forward_a  = u_dut.forward_a;
    assign forward_b  = u_dut.forward_b;
    assign alu_result = u_dut.ex_alu_result;
    assign wb_reg     = u_dut.mem_wb_write_reg;
    assign wb_data    = u_dut.wb_data;
    assign mem_read   = u_dut.id_ex_mem_read;
    assign reg_t0     = u_dut.u_id_stage.u_regfile.registers[8];
    assign reg_t1     = u_dut.u_id_stage.u_regfile.registers[9];

    // Instruction encoding
    function [31:0] R_TYPE;
        input [4:0] rs, rt, rd, shamt;
        input [5:0] funct;
        R_TYPE = {6'b000000, rs, rt, rd, shamt, funct};
    endfunction
    
    function [31:0] I_TYPE;
        input [5:0] op;
        input [4:0] rs, rt;
        input [15:0] imm;
        I_TYPE = {op, rs, rt, imm};
    endfunction

    initial begin
        $display("");
        $display("========================================");
        $display("  Load-Use Hazard Test (2 instructions)");
        $display("========================================");
        $display("  lw  $t0, 0($0)    -> $t0 = Mem[0] = 100");
        $display("  add $t1, $t0, $t0 -> $t1 = 200 (STALL!)");
        $display("========================================");
        $display("  Must stall 1 cycle - can't forward");
        $display("  from MEM stage to EX stage!");
        $display("========================================");
        
        rst_n = 0;
        for (i = 0; i < 32; i = i + 1) begin
            u_dut.u_if_stage.u_imem.mem[i] = 32'h0;
            u_dut.u_id_stage.u_regfile.registers[i] = 32'h0;
        end
        for (i = 0; i < 64; i = i + 1)
            u_dut.u_mem_stage.u_dmem.mem[i] = 32'h0;
        
        // Pre-store data in memory
        u_dut.u_mem_stage.u_dmem.mem[0] = 32'd100;
        
        // 2 instructions - Load-Use hazard
        u_dut.u_if_stage.u_imem.mem[0] = I_TYPE(`OP_LW, 5'd0, 5'd8, 16'd0);        // $t0 = Mem[0]
        u_dut.u_if_stage.u_imem.mem[1] = R_TYPE(5'd8, 5'd8, 5'd9, 5'd0, `FUNCT_ADD); // $t1 = $t0+$t0
        
        #(CLK_PERIOD * 2);
        rst_n = 1;
        
        repeat(12) @(posedge clk);
        
        $display("");
        $display("  Results:");
        $display("  $t0 = %0d (expected 100)", reg_t0);
        $display("  $t1 = %0d (expected 200)", reg_t1);
        
        if (reg_t0 == 100 && reg_t1 == 200)
            $display("  [PASS] Load-Use hazard handled!");
        else
            $display("  [FAIL]");
        
        $display("");
        $display("  Key: stall_if/stall_id = 1 for 1 cycle");
        $display("========================================");
        
        #(CLK_PERIOD);
        $finish;
    end
    
    initial begin
        $dumpfile("loaduse.vcd");
        $dumpvars(0, test_loaduse_simple);
    end

endmodule
