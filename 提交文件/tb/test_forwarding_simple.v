//==============================================================================
// Simple Forwarding Test - 数据前推演示
// 3 instructions, ~10 cycles
//==============================================================================

`timescale 1ns / 1ps
`include "defines.vh"

module test_forwarding_simple;

    parameter CLK_PERIOD = 20;
    
    reg clk, rst_n;
    integer i;
    
    // Key signals for GTKWave
    wire [31:0] pc, inst;
    wire [1:0]  forward_a, forward_b;
    wire        stall_if, stall_id;
    wire [31:0] alu_result;
    wire [4:0]  wb_reg;
    wire [31:0] wb_data;
    wire        wb_en;
    
    // Register values
    wire [31:0] reg_t0, reg_t1, reg_t2;
    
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
    assign forward_a  = u_dut.forward_a;
    assign forward_b  = u_dut.forward_b;
    assign stall_if   = u_dut.stall_if;
    assign stall_id   = u_dut.stall_id;
    assign alu_result = u_dut.ex_alu_result;
    assign wb_reg     = u_dut.mem_wb_write_reg;
    assign wb_data    = u_dut.wb_data;
    assign wb_en      = u_dut.mem_wb_reg_write;
    assign reg_t0     = u_dut.u_id_stage.u_regfile.registers[8];
    assign reg_t1     = u_dut.u_id_stage.u_regfile.registers[9];
    assign reg_t2     = u_dut.u_id_stage.u_regfile.registers[10];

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
        $display("  Forwarding Test (3 instructions)");
        $display("========================================");
        $display("  addi $t0, $0, 5   -> $t0 = 5");
        $display("  add  $t1, $t0, $t0 -> $t1 = 10 (forward)");
        $display("  add  $t2, $t1, $t1 -> $t2 = 20 (forward)");
        $display("========================================");
        
        rst_n = 0;
        for (i = 0; i < 32; i = i + 1) begin
            u_dut.u_if_stage.u_imem.mem[i] = 32'h0;
            u_dut.u_id_stage.u_regfile.registers[i] = 32'h0;
        end
        
        // 3 instructions
        u_dut.u_if_stage.u_imem.mem[0] = I_TYPE(`OP_ADDI, 5'd0, 5'd8, 16'd5);      // $t0 = 5
        u_dut.u_if_stage.u_imem.mem[1] = R_TYPE(5'd8, 5'd8, 5'd9, 5'd0, `FUNCT_ADD);  // $t1 = $t0+$t0
        u_dut.u_if_stage.u_imem.mem[2] = R_TYPE(5'd9, 5'd9, 5'd10, 5'd0, `FUNCT_ADD); // $t2 = $t1+$t1
        
        #(CLK_PERIOD * 2);
        rst_n = 1;
        
        repeat(12) @(posedge clk);
        
        $display("");
        $display("  Results:");
        $display("  $t0 = %0d (expected 5)", reg_t0);
        $display("  $t1 = %0d (expected 10)", reg_t1);
        $display("  $t2 = %0d (expected 20)", reg_t2);
        
        if (reg_t0 == 5 && reg_t1 == 10 && reg_t2 == 20)
            $display("  [PASS] Forwarding works!");
        else
            $display("  [FAIL]");
        
        $display("");
        $display("  Key: forward_a/b = 01 (EX/MEM), 10 (MEM/WB)");
        $display("========================================");
        
        #(CLK_PERIOD);
        $finish;
    end
    
    initial begin
        $dumpfile("forwarding.vcd");
        $dumpvars(0, test_forwarding_simple);
    end

endmodule
