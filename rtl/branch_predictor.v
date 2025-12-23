//==============================================================================
// Branch Predictor - 分支预测器
// 功能: 使用两位饱和计数器进行分支预测
// 目标平台: Xilinx Artix-7 FPGA
//==============================================================================

`include "include/defines.vh"

module branch_predictor #(
    parameter BHT_SIZE = `BHT_SIZE,           // 分支历史表大小
    parameter INDEX_WIDTH = `BHT_INDEX_WIDTH  // 索引位数
)(
    input  wire        clk,
    input  wire        rst_n,
    
    // 预测接口 (IF阶段)
    input  wire [31:0] pred_pc,        // 预测用PC
    input  wire        pred_valid,     // 预测请求有效
    output wire        pred_taken,     // 预测结果：是否跳转
    
    // 更新接口 (EX阶段)
    input  wire        update_en,      // 更新使能
    input  wire [31:0] update_pc,      // 更新用PC
    input  wire        actual_taken    // 实际分支结果
);

    //--------------------------------------------------------------------------
    // 分支历史表 (BHT)
    // 每个条目是2位饱和计数器
    // 状态: 00=SNT, 01=WNT, 10=WT, 11=ST
    //--------------------------------------------------------------------------
    reg [1:0] bht [0:BHT_SIZE-1];
    
    // 循环变量
    integer i;
    
    //--------------------------------------------------------------------------
    // 索引计算
    // 使用PC的低位作为BHT索引
    //--------------------------------------------------------------------------
    wire [INDEX_WIDTH-1:0] pred_index;
    wire [INDEX_WIDTH-1:0] update_index;
    
    assign pred_index   = pred_pc[INDEX_WIDTH+1:2];
    assign update_index = update_pc[INDEX_WIDTH+1:2];
    
    //--------------------------------------------------------------------------
    // 预测逻辑
    // 计数器高位为1时预测跳转
    //--------------------------------------------------------------------------
    wire [1:0] pred_state;
    assign pred_state = bht[pred_index];
    assign pred_taken = pred_valid && pred_state[1];  // 高位为1表示预测跳转

    //--------------------------------------------------------------------------
    // 更新逻辑
    // 两位饱和计数器状态转换:
    // - 实际跳转: 计数器+1（最大11）
    // - 实际不跳转: 计数器-1（最小00）
    //--------------------------------------------------------------------------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            // 复位：所有条目初始化为弱不跳转(WNT=01)
            for (i = 0; i < BHT_SIZE; i = i + 1) begin
                bht[i] <= `BHT_WNT;
            end
        end
        else if (update_en) begin
            case (bht[update_index])
                `BHT_SNT: begin  // 00: Strongly Not Taken
                    if (actual_taken)
                        bht[update_index] <= `BHT_WNT;  // 跳转了，转到WNT
                    // 不跳转则保持SNT
                end
                
                `BHT_WNT: begin  // 01: Weakly Not Taken
                    if (actual_taken)
                        bht[update_index] <= `BHT_WT;   // 跳转了，转到WT
                    else
                        bht[update_index] <= `BHT_SNT;  // 不跳转，转到SNT
                end
                
                `BHT_WT: begin   // 10: Weakly Taken
                    if (actual_taken)
                        bht[update_index] <= `BHT_ST;   // 跳转了，转到ST
                    else
                        bht[update_index] <= `BHT_WNT;  // 不跳转，转到WNT
                end
                
                `BHT_ST: begin   // 11: Strongly Taken
                    if (!actual_taken)
                        bht[update_index] <= `BHT_WT;   // 不跳转，转到WT
                    // 跳转则保持ST
                end
                
                default: begin
                    bht[update_index] <= `BHT_WNT;
                end
            endcase
        end
    end

endmodule
