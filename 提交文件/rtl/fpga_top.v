//==============================================================================
// FPGA Top - EGO1开发板顶层模块（CPI对比版）
// SW7654功能表（最左是SW7）：
// 0000: PC值
// 0001: 前推版CPI (X.YYY)
// 0010: 无前推版CPI (X.YYY)
// 0011: 学号 23212167
// 0100: 前推版周期数
// 0101: 无前推版周期数
// 0110: 前推版指令数
// 0111: 无前推版指令数
// 1xxx: 快速模式（同上功能）
//==============================================================================

module fpga_top (
    input  wire        sys_clk,
    input  wire        sys_rst_n,
    input  wire [3:0]  btn,
    input  wire [7:0]  sw,
    output wire [7:0]  led,
    output wire [7:0]  seg0,
    output wire [7:0]  seg1,
    output wire [7:0]  an
);

    //==========================================================================
    // 时钟分频
    //==========================================================================
    reg [25:0] clk_div;
    always @(posedge sys_clk or negedge sys_rst_n) begin
        if (!sys_rst_n) clk_div <= 0;
        else clk_div <= clk_div + 1;
    end
    
    // SW7=1快速，SW7=0慢速
    wire cpu_clk = sw[7] ? clk_div[15] : clk_div[23];

    //==========================================================================
    // CPU1: 启用前推
    //==========================================================================
    wire [31:0] cpu1_pc, cpu1_inst, cpu1_reg_data;
    wire [4:0]  cpu1_reg_addr;
    wire [31:0] cpu1_cycles, cpu1_insts;
    wire        cpu1_done;
    
    mips_cpu_configurable #(.ENABLE_FORWARDING(1)) u_cpu_fwd (
        .clk(cpu_clk), .rst_n(sys_rst_n),
        .debug_pc(cpu1_pc), .debug_inst(cpu1_inst),
        .debug_reg_data(cpu1_reg_data), .debug_reg_addr(cpu1_reg_addr),
        .cycle_count(cpu1_cycles), .inst_count(cpu1_insts),
        .program_done(cpu1_done)
    );

    //==========================================================================
    // CPU2: 禁用前推
    //==========================================================================
    wire [31:0] cpu2_pc, cpu2_inst, cpu2_reg_data;
    wire [4:0]  cpu2_reg_addr;
    wire [31:0] cpu2_cycles, cpu2_insts;
    wire        cpu2_done;
    
    mips_cpu_configurable #(.ENABLE_FORWARDING(0)) u_cpu_no_fwd (
        .clk(cpu_clk), .rst_n(sys_rst_n),
        .debug_pc(cpu2_pc), .debug_inst(cpu2_inst),
        .debug_reg_data(cpu2_reg_data), .debug_reg_addr(cpu2_reg_addr),
        .cycle_count(cpu2_cycles), .inst_count(cpu2_insts),
        .program_done(cpu2_done)
    );

    wire both_done = cpu1_done && cpu2_done;

    //==========================================================================
    // CPI计算：CPI * 1000（保留3位小数）
    //==========================================================================
    wire [31:0] cpu1_cpi_x1000 = (cpu1_insts > 0) ? ((cpu1_cycles * 1000) / cpu1_insts) : 0;
    wire [31:0] cpu2_cpi_x1000 = (cpu2_insts > 0) ? ((cpu2_cycles * 1000) / cpu2_insts) : 0;
    
    // 分解CPI各位
    wire [3:0] cpu1_cpi_int = cpu1_cpi_x1000 / 1000;
    wire [3:0] cpu1_cpi_d1  = (cpu1_cpi_x1000 / 100) % 10;
    wire [3:0] cpu1_cpi_d2  = (cpu1_cpi_x1000 / 10) % 10;
    wire [3:0] cpu1_cpi_d3  = cpu1_cpi_x1000 % 10;
    
    wire [3:0] cpu2_cpi_int = cpu2_cpi_x1000 / 1000;
    wire [3:0] cpu2_cpi_d1  = (cpu2_cpi_x1000 / 100) % 10;
    wire [3:0] cpu2_cpi_d2  = (cpu2_cpi_x1000 / 10) % 10;
    wire [3:0] cpu2_cpi_d3  = cpu2_cpi_x1000 % 10;

    //==========================================================================
    // 闪烁效果（程序结束后闪烁4秒）
    //==========================================================================
    reg [28:0] blink_cnt;
    reg blink_state;
    reg blink_done;
    
    always @(posedge sys_clk or negedge sys_rst_n) begin
        if (!sys_rst_n) begin
            blink_cnt <= 0;
            blink_state <= 1;
            blink_done <= 0;
        end else if (both_done && !blink_done) begin
            blink_cnt <= blink_cnt + 1;
            if (blink_cnt[24:0] == 25'd12_500_000)  // 0.125秒切换
                blink_state <= ~blink_state;
            if (blink_cnt >= 29'd400_000_000)       // 4秒后停止
                blink_done <= 1;
        end
    end

    //==========================================================================
    // LED显示
    //==========================================================================
    assign led = (both_done && !blink_done) ? (blink_state ? 8'hFF : 8'h00) : 
                 {4'b0000, cpu1_done, cpu2_done, 2'b00};

    //==========================================================================
    // 数码管显示
    //==========================================================================
    reg [16:0] refresh_cnt;
    always @(posedge sys_clk or negedge sys_rst_n) begin
        if (!sys_rst_n) refresh_cnt <= 0;
        else refresh_cnt <= refresh_cnt + 1;
    end
    wire [2:0] digit_sel = refresh_cnt[16:14];

    // 功能选择
    wire [2:0] func_sel = sw[6:4];
    wire show_cpi1 = (func_sel == 3'b001);
    wire show_cpi2 = (func_sel == 3'b010);
    wire show_cpi = show_cpi1 || show_cpi2;

    // 显示数据选择
    reg [31:0] display_data;
    always @(*) begin
        case (func_sel)
            3'b000: display_data = cpu1_pc;
            3'b001: display_data = cpu1_cpi_x1000;
            3'b010: display_data = cpu2_cpi_x1000;
            3'b011: display_data = 32'h23212167;
            3'b100: display_data = cpu1_cycles;
            3'b101: display_data = cpu2_cycles;
            3'b110: display_data = cpu1_insts;
            3'b111: display_data = cpu2_insts;
        endcase
    end

    // 位选（共阴极，高有效）
    reg [7:0] an_reg;
    always @(*) begin
        case (digit_sel)
            3'd0: an_reg = 8'b00000001;
            3'd1: an_reg = 8'b00000010;
            3'd2: an_reg = 8'b00000100;
            3'd3: an_reg = 8'b00001000;
            3'd4: an_reg = 8'b00010000;
            3'd5: an_reg = 8'b00100000;
            3'd6: an_reg = 8'b01000000;
            3'd7: an_reg = 8'b10000000;
        endcase
    end
    assign an = an_reg;

    // 数字选择
    reg [3:0] hex_digit;
    reg show_dp;
    
    wire [3:0] cpi_int = show_cpi1 ? cpu1_cpi_int : cpu2_cpi_int;
    wire [3:0] cpi_d1  = show_cpi1 ? cpu1_cpi_d1 : cpu2_cpi_d1;
    wire [3:0] cpi_d2  = show_cpi1 ? cpu1_cpi_d2 : cpu2_cpi_d2;
    wire [3:0] cpi_d3  = show_cpi1 ? cpu1_cpi_d3 : cpu2_cpi_d3;
    
    always @(*) begin
        show_dp = 0;
        if (show_cpi) begin
            // CPI显示：右4位显示 X.YYY
            case (digit_sel)
                3'd0: hex_digit = 4'h0;
                3'd1: hex_digit = 4'h0;
                3'd2: hex_digit = 4'h0;
                3'd3: hex_digit = 4'h0;
                3'd4: begin hex_digit = cpi_int; show_dp = 1; end
                3'd5: hex_digit = cpi_d1;
                3'd6: hex_digit = cpi_d2;
                3'd7: hex_digit = cpi_d3;
            endcase
        end else begin
            case (digit_sel)
                3'd0: hex_digit = display_data[31:28];
                3'd1: hex_digit = display_data[27:24];
                3'd2: hex_digit = display_data[23:20];
                3'd3: hex_digit = display_data[19:16];
                3'd4: hex_digit = display_data[15:12];
                3'd5: hex_digit = display_data[11:8];
                3'd6: hex_digit = display_data[7:4];
                3'd7: hex_digit = display_data[3:0];
            endcase
        end
    end

    // 七段译码（共阴极）
    reg [7:0] seg_reg;
    always @(*) begin
        case (hex_digit)
            4'h0: seg_reg = 8'b00111111;
            4'h1: seg_reg = 8'b00000110;
            4'h2: seg_reg = 8'b01011011;
            4'h3: seg_reg = 8'b01001111;
            4'h4: seg_reg = 8'b01100110;
            4'h5: seg_reg = 8'b01101101;
            4'h6: seg_reg = 8'b01111101;
            4'h7: seg_reg = 8'b00000111;
            4'h8: seg_reg = 8'b01111111;
            4'h9: seg_reg = 8'b01101111;
            4'hA: seg_reg = 8'b01110111;
            4'hB: seg_reg = 8'b01111100;
            4'hC: seg_reg = 8'b00111001;
            4'hD: seg_reg = 8'b01011110;
            4'hE: seg_reg = 8'b01111001;
            4'hF: seg_reg = 8'b01110001;
            default: seg_reg = 8'b00000000;
        endcase
        if (show_dp) seg_reg[7] = 1;
    end
    
    wire use_left = (digit_sel <= 3'd3);
    assign seg0 = use_left ? seg_reg : 8'h00;
    assign seg1 = use_left ? 8'h00 : seg_reg;

endmodule
