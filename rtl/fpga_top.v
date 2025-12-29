//==============================================================================
// FPGA Top - EGO1开发板顶层模块
// 目标平台: EGO1 Artix-7 (xc7a35tcsg324-1)
//==============================================================================

module fpga_top (
    input  wire        sys_clk,      // 100MHz系统时钟
    input  wire        sys_rst_n,    // 复位按键（低有效）
    
    // 按键
    input  wire [3:0]  btn,          // 4个按键
    
    // 开关
    input  wire [7:0]  sw,           // 8个拨码开关
    
    // LED
    output wire [7:0]  led,          // 8个LED
    
    // 七段数码管（共阳极，8位）
    output wire [7:0]  seg,          // 段选（a-g, dp）
    output wire [7:0]  an            // 位选（8位数码管）
);

    //==========================================================================
    // 时钟分频 - 将100MHz分频到合适的CPU时钟
    //==========================================================================
    reg [25:0] clk_div;
    wire cpu_clk;
    
    always @(posedge sys_clk or negedge sys_rst_n) begin
        if (!sys_rst_n)
            clk_div <= 26'd0;
        else
            clk_div <= clk_div + 1'b1;
    end
    
    // 使用分频后的时钟（约1.5Hz，方便观察）
    // 可以通过sw[7:6]选择不同速度
    wire clk_slow = clk_div[25];  // ~1.5Hz
    wire clk_med  = clk_div[23];  // ~6Hz
    wire clk_fast = clk_div[20];  // ~48Hz
    wire clk_vfast = clk_div[17]; // ~381Hz
    
    assign cpu_clk = sw[7] ? (sw[6] ? clk_vfast : clk_fast) : 
                             (sw[6] ? clk_med : clk_slow);
    
    //==========================================================================
    // CPU实例
    //==========================================================================
    wire [31:0] debug_pc;
    wire [31:0] debug_inst;
    wire [31:0] debug_reg_data;
    wire [4:0]  debug_reg_addr;
    
    mips_cpu_top u_cpu (
        .clk            (cpu_clk),
        .rst_n          (sys_rst_n),
        .debug_pc       (debug_pc),
        .debug_inst     (debug_inst),
        .debug_reg_data (debug_reg_data),
        .debug_reg_addr (debug_reg_addr)
    );
    
    //==========================================================================
    // LED显示
    //==========================================================================
    // LED[7:4]: PC低4位
    // LED[3:0]: 当前指令opcode
    assign led[7:4] = debug_pc[5:2];      // PC的指令地址部分
    assign led[3:0] = debug_inst[31:28];  // 指令高4位
    
    //==========================================================================
    // 七段数码管显示（8位数码管）
    //==========================================================================
    reg [31:0] display_data;
    reg [2:0]  digit_sel;
    reg [16:0] refresh_cnt;
    
    // 选择显示内容：sw[5:4]
    // 00: PC值（32位）
    // 01: 当前指令（32位）
    // 10: 寄存器数据（32位）
    // 11: 学号显示 2023212167
    always @(*) begin
        case (sw[5:4])
            2'b00: display_data = debug_pc;
            2'b01: display_data = debug_inst;
            2'b10: display_data = debug_reg_data;
            2'b11: display_data = 32'h20232121;  // 学号前8位
        endcase
    end
    
    // 数码管刷新计数器
    always @(posedge sys_clk or negedge sys_rst_n) begin
        if (!sys_rst_n)
            refresh_cnt <= 17'd0;
        else
            refresh_cnt <= refresh_cnt + 1'b1;
    end
    
    assign digit_sel = refresh_cnt[16:14];
    
    // 位选信号（共阳极，低有效，8位）
    reg [7:0] an_reg;
    always @(*) begin
        case (digit_sel)
            3'b000: an_reg = 8'b11111110;
            3'b001: an_reg = 8'b11111101;
            3'b010: an_reg = 8'b11111011;
            3'b011: an_reg = 8'b11110111;
            3'b100: an_reg = 8'b11101111;
            3'b101: an_reg = 8'b11011111;
            3'b110: an_reg = 8'b10111111;
            3'b111: an_reg = 8'b01111111;
        endcase
    end
    assign an = an_reg;
    
    // 选择当前显示的4位数据
    reg [3:0] hex_digit;
    always @(*) begin
        case (digit_sel)
            3'b000: hex_digit = display_data[3:0];
            3'b001: hex_digit = display_data[7:4];
            3'b010: hex_digit = display_data[11:8];
            3'b011: hex_digit = display_data[15:12];
            3'b100: hex_digit = display_data[19:16];
            3'b101: hex_digit = display_data[23:20];
            3'b110: hex_digit = display_data[27:24];
            3'b111: hex_digit = display_data[31:28];
        endcase
    end
    
    // 七段译码（共阳极，低有效）
    reg [7:0] seg_reg;
    always @(*) begin
        case (hex_digit)
            4'h0: seg_reg = 8'b11000000;
            4'h1: seg_reg = 8'b11111001;
            4'h2: seg_reg = 8'b10100100;
            4'h3: seg_reg = 8'b10110000;
            4'h4: seg_reg = 8'b10011001;
            4'h5: seg_reg = 8'b10010010;
            4'h6: seg_reg = 8'b10000010;
            4'h7: seg_reg = 8'b11111000;
            4'h8: seg_reg = 8'b10000000;
            4'h9: seg_reg = 8'b10010000;
            4'hA: seg_reg = 8'b10001000;
            4'hB: seg_reg = 8'b10000011;
            4'hC: seg_reg = 8'b11000110;
            4'hD: seg_reg = 8'b10100001;
            4'hE: seg_reg = 8'b10000110;
            4'hF: seg_reg = 8'b10001110;
        endcase
    end
    assign seg = seg_reg;

endmodule
