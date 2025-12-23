//==============================================================================
// Hazard Detection Unit - 冒险检测单元
// 功能: 检测数据冒险和控制冒险，生成停顿和冲刷信号
// 目标平台: Xilinx Artix-7 FPGA
//==============================================================================

`include "include/defines.vh"

module hazard_detection_unit (
    // IF/ID阶段信息
    input  wire [4:0]  if_id_rs,       // IF/ID阶段的rs
    input  wire [4:0]  if_id_rt,       // IF/ID阶段的rt
    
    // ID/EX阶段信息
    input  wire [4:0]  id_ex_rt,       // ID/EX阶段的rt（Load目标）
    input  wire        id_ex_mem_read, // ID/EX阶段的存储器读信号
    
    // 分支和跳转信息
    input  wire        branch,         // 分支指令标志
    input  wire        branch_taken,   // 分支实际跳转
    input  wire        jump,           // 跳转指令标志
    input  wire        jump_reg,       // JR指令标志
    
    // 分支预测信息
    input  wire        pred_taken,     // 预测跳转
    input  wire        pred_wrong,     // 预测错误
    
    // 输出控制信号
    output wire        stall_if,       // IF阶段停顿
    output wire        stall_id,       // ID阶段停顿
    output wire        flush_if_id,    // 冲刷IF/ID寄存器
    output wire        flush_id_ex     // 冲刷ID/EX寄存器
);

    //--------------------------------------------------------------------------
    // Load-Use 冒险检测
    // 当EX阶段是Load指令，且ID阶段的指令需要使用Load的结果时
    // 需要停顿一个周期
    //--------------------------------------------------------------------------
    wire load_use_hazard;
    assign load_use_hazard = id_ex_mem_read && 
                             ((id_ex_rt == if_id_rs) || (id_ex_rt == if_id_rt)) &&
                             (id_ex_rt != 5'd0);
    
    //--------------------------------------------------------------------------
    // 分支冒险检测
    // 当分支预测错误时，需要冲刷已取的错误指令
    //--------------------------------------------------------------------------
    wire branch_hazard;
    assign branch_hazard = branch && pred_wrong;
    
    //--------------------------------------------------------------------------
    // 跳转冒险检测
    // J/JAL/JR指令需要冲刷延迟槽中的指令（如果不使用延迟槽）
    //--------------------------------------------------------------------------
    wire jump_hazard;
    assign jump_hazard = jump || jump_reg;
    
    //--------------------------------------------------------------------------
    // 停顿信号生成
    //--------------------------------------------------------------------------
    // Load-Use冒险时停顿IF和ID阶段
    assign stall_if = load_use_hazard;
    assign stall_id = load_use_hazard;
    
    //--------------------------------------------------------------------------
    // 冲刷信号生成
    //--------------------------------------------------------------------------
    // 分支预测错误或跳转时冲刷IF/ID
    assign flush_if_id = branch_hazard || jump_hazard;
    
    // Load-Use冒险时冲刷ID/EX（插入气泡）
    assign flush_id_ex = load_use_hazard || branch_hazard;

endmodule
