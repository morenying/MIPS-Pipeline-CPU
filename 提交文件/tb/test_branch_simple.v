//==============================================================================
// Simple Branch Test - 分支预测演示
// 4 instructions, ~12 cycles
//==============================================================================

`timescale 1ns / 1ps
`include "defines.vh"

module test_branch_simple;

    parameter CLK_PERIOD = 20;
    
    reg clk, rst_n;
    integer i;
    
    // Key signals for GTKWave
    wire [31:0] pc, inst;
    wire        branch, branch_taken;
    wire        pred_taken, pred_wrong;
    wire        flush_if_id, flush_id_ex;
    wire        stall_if, stall_id;
    wire [4:0]  wb_reg;
    wire [31:0] wb_data;
    
    // Register values
    wire [31:0] reg_t0, reg_t1, reg_t2, reg_t3;
    
    mips_cpu_top u_dut (
        .clk(clk), .rst_n(rst_n),
        .debug_pc(), .debug_inst(), .debug_reg_data(), .debug_reg_addr()
    );
    
    initial begin
        clk = 0;
        forever #(CLK_PERIOD/2) clk = ~clk;
    end
    
    // Connect signals
    assign pc          = u_dut.if_pc;
    assign inst        = u_dut.if_instruction;
    assign branch      = u_dut.id_branch;
    assign branch_taken = u_dut.branch_taken;
    assign pred_taken  = u_dut.pred_taken;
    assign pred_wrong  = u_dut.pred_wrong;
    assign flush_if_id = u_dut.flush_if_id;
    assign flush_id_ex = u_dut.flush_id_ex;
    assign stall_if    = u_dut.stall_if;
    assign stall_id    = u_dut.stall_id;
    assign wb_reg      = u_dut.mem_wb_write_reg;
    assign wb_data     = u_dut.wb_data;
    assign reg_t0      = u_dut.u_id_stage.u_regfile.registers[8];
    assign reg_t1      = u_dut.u_id_stage.u_regfile.registers[9];
    assign reg_t2      = u_dut.u_id_stage.u_regfile.registers[10];
    assign reg_t3      = u_dut.u_id_stage.u_regfile.registers[11];

    // Instruction encoding
    function [31:0] I_TYPE;
        input [5:0] op;
        input [4:0] rs, rt;
        input [15:0] imm;
        I_TYPE = {op, rs, rt, imm};
    endfunction

    initial begin
        $display("");
        $display("========================================");
        $display("  Branch Prediction Test (4 instructions)");
        $display("========================================");
        $display("  addi $t0, $0, 5   -> $t0 = 5");
        $display("  addi $t1, $0, 5   -> $t1 = 5");
        $display("  beq  $t0, $t1, +2 -> TAKEN (skip next)");
        $display("  addi $t2, $0, 99  -> SKIPPED (flushed)");
        $display("  addi $t3, $0, 7   -> $t3 = 7 (target)");
        $display("========================================");
        
        rst_n = 0;
        for (i = 0; i < 32; i = i + 1) begin
            u_dut.u_if_stage.u_imem.mem[i] = 32'h0;
            u_dut.u_id_stage.u_regfile.registers[i] = 32'h0;
        end
        for (i = 0; i < 64; i = i + 1)
            u_dut.u_branch_pred.bht[i] = 2'b01;  // Weakly not taken
        
        // 4 instructions (1 skipped)
        u_dut.u_if_stage.u_imem.mem[0] = I_TYPE(`OP_ADDI, 5'd0, 5'd8, 16'd5);   // $t0 = 5
        u_dut.u_if_stage.u_imem.mem[1] = I_TYPE(`OP_ADDI, 5'd0, 5'd9, 16'd5);   // $t1 = 5
        u_dut.u_if_stage.u_imem.mem[2] = I_TYPE(`OP_BEQ, 5'd8, 5'd9, 16'd1);    // beq $t0,$t1,+1
        u_dut.u_if_stage.u_imem.mem[3] = I_TYPE(`OP_ADDI, 5'd0, 5'd10, 16'd99); // $t2 = 99 (SKIP)
        u_dut.u_if_stage.u_imem.mem[4] = I_TYPE(`OP_ADDI, 5'd0, 5'd11, 16'd7);  // $t3 = 7
        
        #(CLK_PERIOD * 2);
        rst_n = 1;
        
        repeat(15) @(posedge clk);
        
        $display("");
        $display("  Results:");
        $display("  $t0 = %0d (expected 5)", reg_t0);
        $display("  $t1 = %0d (expected 5)", reg_t1);
        $display("  $t2 = %0d (expected 0 - skipped!)", reg_t2);
        $display("  $t3 = %0d (expected 7)", reg_t3);
        
        if (reg_t0 == 5 && reg_t1 == 5 && reg_t2 == 0 && reg_t3 == 7)
            $display("  [PASS] Branch works correctly!");
        else
            $display("  [FAIL]");
        
        $display("");
        $display("  Key signals:");
        $display("  - branch_taken = 1 when BEQ executes");
        $display("  - flush_if_id = 1 to flush wrong path");
        $display("  - $t2 stays 0 (instruction flushed)");
        $display("========================================");
        
        #(CLK_PERIOD);
        $finish;
    end
    
    initial begin
        $dumpfile("branch.vcd");
        $dumpvars(0, test_branch_simple);
    end

endmodule
