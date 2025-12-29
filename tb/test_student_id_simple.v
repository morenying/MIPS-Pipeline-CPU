//==============================================================================
// Simple Student ID Test - 2023212167
// Minimal cycles for easy GTKWave viewing
//==============================================================================

`timescale 1ns / 1ps
`include "defines.vh"

module test_student_id_simple;

    parameter CLK_PERIOD = 20;
    
    reg         clk;
    reg         rst_n;
    wire [31:0] debug_pc;
    wire [31:0] debug_inst;
    wire [31:0] debug_reg_data;
    wire [4:0]  debug_reg_addr;
    
    integer i;
    
    // Signals for GTKWave display
    wire [31:0] current_pc;
    wire [31:0] current_inst;
    wire [4:0]  wb_reg_addr;
    wire [31:0] wb_reg_data;
    wire        wb_reg_en;
    
    // Student ID digits for easy viewing
    wire [3:0] digit_0, digit_1, digit_2, digit_3, digit_4;
    wire [3:0] digit_5, digit_6, digit_7, digit_8, digit_9;
    
    // DUT
    mips_cpu_top u_dut (
        .clk           (clk),
        .rst_n         (rst_n),
        .debug_pc      (debug_pc),
        .debug_inst    (debug_inst),
        .debug_reg_data(debug_reg_data),
        .debug_reg_addr(debug_reg_addr)
    );
    
    // Clock
    initial begin
        clk = 1'b0;
        forever #(CLK_PERIOD/2) clk = ~clk;
    end
    
    // Instruction encoding
    function [31:0] I_TYPE;
        input [5:0]  opcode;
        input [4:0]  rs, rt;
        input [15:0] imm;
        begin
            I_TYPE = {opcode, rs, rt, imm};
        end
    endfunction

    // Main test
    initial begin
        $display("");
        $display("================================================");
        $display("    Student ID Test: 2023212167");
        $display("    Name: Mo Renying (MoRenYing)");
        $display("    Simple version for GTKWave");
        $display("================================================");
        
        // Initialize
        rst_n = 1'b0;
        for (i = 0; i < 64; i = i + 1)
            u_dut.u_if_stage.u_imem.mem[i] = 32'h00000000;
        for (i = 0; i < 32; i = i + 1)
            u_dut.u_id_stage.u_regfile.registers[i] = 32'h00000000;
        
        // Load student ID digits directly using ADDI
        // Student ID: 2 0 2 3 2 1 2 1 6 7
        // Use $s0-$s7, $t8, $t9 (registers 16-25)
        
        u_dut.u_if_stage.u_imem.mem[0]  = I_TYPE(`OP_ADDI, 5'd0, 5'd16, 16'd2);  // $s0 = 2
        u_dut.u_if_stage.u_imem.mem[1]  = I_TYPE(`OP_ADDI, 5'd0, 5'd17, 16'd0);  // $s1 = 0
        u_dut.u_if_stage.u_imem.mem[2]  = I_TYPE(`OP_ADDI, 5'd0, 5'd18, 16'd2);  // $s2 = 2
        u_dut.u_if_stage.u_imem.mem[3]  = I_TYPE(`OP_ADDI, 5'd0, 5'd19, 16'd3);  // $s3 = 3
        u_dut.u_if_stage.u_imem.mem[4]  = I_TYPE(`OP_ADDI, 5'd0, 5'd20, 16'd2);  // $s4 = 2
        u_dut.u_if_stage.u_imem.mem[5]  = I_TYPE(`OP_ADDI, 5'd0, 5'd21, 16'd1);  // $s5 = 1
        u_dut.u_if_stage.u_imem.mem[6]  = I_TYPE(`OP_ADDI, 5'd0, 5'd22, 16'd2);  // $s6 = 2
        u_dut.u_if_stage.u_imem.mem[7]  = I_TYPE(`OP_ADDI, 5'd0, 5'd23, 16'd1);  // $s7 = 1
        u_dut.u_if_stage.u_imem.mem[8]  = I_TYPE(`OP_ADDI, 5'd0, 5'd24, 16'd6);  // $t8 = 6
        u_dut.u_if_stage.u_imem.mem[9]  = I_TYPE(`OP_ADDI, 5'd0, 5'd25, 16'd7);  // $t9 = 7
        
        #(CLK_PERIOD * 2);
        
        // Release reset
        rst_n = 1'b1;
        $display("    Reset released at %0t", $time);
        
        // Wait for all 10 instructions (10 + 4 pipeline fill = ~14 cycles)
        repeat(20) @(posedge clk);
        
        // Display results
        $display("");
        $display("+------------------------------------------+");
        $display("|         Student ID: 2023212167           |");
        $display("|         Name: Mo Renying                 |");
        $display("+----------+-------+-----------------------+");
        $display("| Register | Value | Expected Digit        |");
        $display("+----------+-------+-----------------------+");
        $display("| $s0 (16) |   %0d   | 2                     |", u_dut.u_id_stage.u_regfile.registers[16]);
        $display("| $s1 (17) |   %0d   | 0                     |", u_dut.u_id_stage.u_regfile.registers[17]);
        $display("| $s2 (18) |   %0d   | 2                     |", u_dut.u_id_stage.u_regfile.registers[18]);
        $display("| $s3 (19) |   %0d   | 3                     |", u_dut.u_id_stage.u_regfile.registers[19]);
        $display("| $s4 (20) |   %0d   | 2                     |", u_dut.u_id_stage.u_regfile.registers[20]);
        $display("| $s5 (21) |   %0d   | 1                     |", u_dut.u_id_stage.u_regfile.registers[21]);
        $display("| $s6 (22) |   %0d   | 2                     |", u_dut.u_id_stage.u_regfile.registers[22]);
        $display("| $s7 (23) |   %0d   | 1                     |", u_dut.u_id_stage.u_regfile.registers[23]);
        $display("| $t8 (24) |   %0d   | 6                     |", u_dut.u_id_stage.u_regfile.registers[24]);
        $display("| $t9 (25) |   %0d   | 7                     |", u_dut.u_id_stage.u_regfile.registers[25]);
        $display("+----------+-------+-----------------------+");
        
        // Verify
        if (u_dut.u_id_stage.u_regfile.registers[16] == 2 &&
            u_dut.u_id_stage.u_regfile.registers[17] == 0 &&
            u_dut.u_id_stage.u_regfile.registers[18] == 2 &&
            u_dut.u_id_stage.u_regfile.registers[19] == 3 &&
            u_dut.u_id_stage.u_regfile.registers[20] == 2 &&
            u_dut.u_id_stage.u_regfile.registers[21] == 1 &&
            u_dut.u_id_stage.u_regfile.registers[22] == 2 &&
            u_dut.u_id_stage.u_regfile.registers[23] == 1 &&
            u_dut.u_id_stage.u_regfile.registers[24] == 6 &&
            u_dut.u_id_stage.u_regfile.registers[25] == 7) begin
            $display("");
            $display("    [PASS] Student ID 2023212167 verified!");
        end else begin
            $display("");
            $display("    [FAIL] Verification failed!");
        end
        
        $display("");
        $display("    Total simulation time: %0t", $time);
        $display("    (~%0d clock cycles)", ($time - 40) / CLK_PERIOD);
        $display("================================================");
        
        #(CLK_PERIOD * 2);
        $finish;
    end
    
    // Waveform - short filename
    initial begin
        $dumpfile("student_id.vcd");
        $dumpvars(0, test_student_id_simple);
    end
    
    // Connect signals for GTKWave
    assign current_pc   = u_dut.if_pc;
    assign current_inst = u_dut.if_instruction;
    assign wb_reg_addr  = u_dut.mem_wb_write_reg;
    assign wb_reg_data  = u_dut.wb_data;
    assign wb_reg_en    = u_dut.mem_wb_reg_write;
    
    // Extract student ID digits from registers (2023212167)
    assign digit_0 = u_dut.u_id_stage.u_regfile.registers[16][3:0];  // 2
    assign digit_1 = u_dut.u_id_stage.u_regfile.registers[17][3:0];  // 0
    assign digit_2 = u_dut.u_id_stage.u_regfile.registers[18][3:0];  // 2
    assign digit_3 = u_dut.u_id_stage.u_regfile.registers[19][3:0];  // 3
    assign digit_4 = u_dut.u_id_stage.u_regfile.registers[20][3:0];  // 2
    assign digit_5 = u_dut.u_id_stage.u_regfile.registers[21][3:0];  // 1
    assign digit_6 = u_dut.u_id_stage.u_regfile.registers[22][3:0];  // 2
    assign digit_7 = u_dut.u_id_stage.u_regfile.registers[23][3:0];  // 1
    assign digit_8 = u_dut.u_id_stage.u_regfile.registers[24][3:0];  // 6
    assign digit_9 = u_dut.u_id_stage.u_regfile.registers[25][3:0];  // 7

endmodule
