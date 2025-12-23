//==============================================================================
// Forwarding Unit - 前推单元
// 功能: 检测数据依赖并生成前推选择信号
// 优先级: EX/MEM > MEM/WB (最近的结果优先)
// 目标平台: Xilinx Artix-7 FPGA
//==============================================================================

`include "include/defines.vh"

module forwarding_unit (
    // ID/EX阶段的源寄存器
    input  wire [4:0]  id_ex_rs,       // EX阶段指令的rs
    input  wire [4:0]  id_ex_rt,       // EX阶段指令的rt
    
    // EX/MEM阶段的写回信息
    input  wire [4:0]  ex_mem_rd,      // MEM阶段的目标寄存器
    input  wire        ex_mem_reg_write, // MEM阶段的寄存器写使能
    
    // MEM/WB阶段的写回信息
    input  wire [4:0]  mem_wb_rd,      // WB阶段的目标寄存器
    input  wire        mem_wb_reg_write, // WB阶段的寄存器写使能
    
    // 前推选择信号
    output reg  [1:0]  forward_a,      // 操作数A的前推选择
    output reg  [1:0]  forward_b       // 操作数B的前推选择
);

    //--------------------------------------------------------------------------
    // 前推选择信号编码:
    // 2'b00 - 不前推，使用ID/EX寄存器中的值
    // 2'b01 - 从MEM/WB前推
    // 2'b10 - 从EX/MEM前推
    //--------------------------------------------------------------------------
    
    //--------------------------------------------------------------------------
    // Forward A 逻辑 (操作数A，来自rs)
    //--------------------------------------------------------------------------
    always @(*) begin
        // 默认不前推
        forward_a = `FWD_NONE;
        
        // EX/MEM前推优先级最高（最近的结果）
        if (ex_mem_reg_write && 
            (ex_mem_rd != 5'd0) && 
            (ex_mem_rd == id_ex_rs)) begin
            forward_a = `FWD_MEM;  // 从EX/MEM前推
        end
        // MEM/WB前推（次优先级）
        else if (mem_wb_reg_write && 
                 (mem_wb_rd != 5'd0) && 
                 (mem_wb_rd == id_ex_rs)) begin
            forward_a = `FWD_WB;   // 从MEM/WB前推
        end
    end
    
    //--------------------------------------------------------------------------
    // Forward B 逻辑 (操作数B，来自rt)
    //--------------------------------------------------------------------------
    always @(*) begin
        // 默认不前推
        forward_b = `FWD_NONE;
        
        // EX/MEM前推优先级最高
        if (ex_mem_reg_write && 
            (ex_mem_rd != 5'd0) && 
            (ex_mem_rd == id_ex_rt)) begin
            forward_b = `FWD_MEM;
        end
        // MEM/WB前推
        else if (mem_wb_reg_write && 
                 (mem_wb_rd != 5'd0) && 
                 (mem_wb_rd == id_ex_rt)) begin
            forward_b = `FWD_WB;
        end
    end

endmodule
