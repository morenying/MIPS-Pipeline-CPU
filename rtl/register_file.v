//==============================================================================
// Register File - 寄存器堆
// 功能: 32个32位通用寄存器，双读端口，单写端口
// 目标平台: Xilinx Artix-7 FPGA
//==============================================================================

`include "defines.vh"

module register_file (
    input  wire        clk,           // 时钟信号
    input  wire        rst_n,         // 异步复位（低有效）
    
    // 读端口1
    input  wire [4:0]  read_addr1,    // 读地址1
    output wire [31:0] read_data1,    // 读数据1
    
    // 读端口2
    input  wire [4:0]  read_addr2,    // 读地址2
    output wire [31:0] read_data2,    // 读数据2
    
    // 写端口
    input  wire        write_en,      // 写使能
    input  wire [4:0]  write_addr,    // 写地址
    input  wire [31:0] write_data     // 写数据
);

    //--------------------------------------------------------------------------
    // 寄存器堆存储
    //--------------------------------------------------------------------------
    reg [31:0] registers [0:31];
    
    // 循环变量
    integer i;
    
    //--------------------------------------------------------------------------
    // 写操作 - 时钟上升沿同步写入
    //--------------------------------------------------------------------------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            // 异步复位：清零所有寄存器
            for (i = 0; i < 32; i = i + 1) begin
                registers[i] <= 32'd0;
            end
        end
        else if (write_en && (write_addr != 5'd0)) begin
            // 写使能有效且目标不是$0寄存器时写入
            registers[write_addr] <= write_data;
        end
    end
    
    //--------------------------------------------------------------------------
    // 读操作 - 组合逻辑读取（带写后读旁路）
    //--------------------------------------------------------------------------
    // 读端口1：$0寄存器始终返回0，支持写后读旁路
    assign read_data1 = (read_addr1 == 5'd0) ? 32'd0 :
                        (write_en && (write_addr == read_addr1)) ? write_data :
                        registers[read_addr1];
    
    // 读端口2：$0寄存器始终返回0，支持写后读旁路
    assign read_data2 = (read_addr2 == 5'd0) ? 32'd0 :
                        (write_en && (write_addr == read_addr2)) ? write_data :
                        registers[read_addr2];

endmodule
