//==============================================================================
// Hazard Detection Unit - 冒险检测单元
// 功能: 检测数据冒险和控制冒险，生成停顿和冲刷信号
// 目标平台: Xilinx Artix-7 FPGA
//==============================================================================

`include "defines.vh"

module hazard_detection_unit (
    // IF/ID阶段信息
    input  wire [4:0]  if_id_rs,       // IF/ID阶段的rs
    input  wire [4:0]  if_id_rt,       // IF/ID阶段的rt
    
    // ID/EX阶段信息
    input  wire [4:0]  id_ex_rt,       // ID/EX阶段的rt（Load目标）
    input  wire [4:0]  id_ex_rd,       // ID/EX阶段的目标寄存器
    input  wire        id_ex_mem_read, // ID/EX阶段的存储器读信号
    input  wire        id_ex_reg_write,// ID/EX阶段的寄存器写信号
    
    // EX/MEM阶段信息
    input  wire [4:0]  ex_mem_rd,      // EX/MEM阶段的目标寄存器
    input  wire        ex_mem_reg_write,// EX/MEM阶段的寄存器写信号
    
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
    // 分支数据冒险检测 (新增)
    // 当分支指令在ID阶段需要读取的寄存器值还在流水线中时
    // 需要停顿等待数据就绪
    //--------------------------------------------------------------------------
    
    // 分支指令的目标寄存器（用于比较）
    // ID/EX阶段：如果是R-type用rd，I-type用rt（这里简化处理，用id_ex_rd）
    
    // 情况1: 分支操作数与ID/EX阶段的目标寄存器冲突
    // 需要停顿2个周期（等待EX完成+MEM完成）
    wire branch_id_ex_hazard_rs;
    wire branch_id_ex_hazard_rt;
    assign branch_id_ex_hazard_rs = branch && id_ex_reg_write && 
                                    (id_ex_rd != 5'd0) && (id_ex_rd == if_id_rs);
    assign branch_id_ex_hazard_rt = branch && id_ex_reg_write && 
                                    (id_ex_rd != 5'd0) && (id_ex_rd == if_id_rt);
    wire branch_id_ex_hazard;
    assign branch_id_ex_hazard = branch_id_ex_hazard_rs || branch_id_ex_hazard_rt;
    
    // 情况2: 分支操作数与EX/MEM阶段的目标寄存器冲突
    // 需要停顿1个周期（等待MEM完成）
    wire branch_ex_mem_hazard_rs;
    wire branch_ex_mem_hazard_rt;
    assign branch_ex_mem_hazard_rs = branch && ex_mem_reg_write && 
                                     (ex_mem_rd != 5'd0) && (ex_mem_rd == if_id_rs);
    assign branch_ex_mem_hazard_rt = branch && ex_mem_reg_write && 
                                     (ex_mem_rd != 5'd0) && (ex_mem_rd == if_id_rt);
    wire branch_ex_mem_hazard;
    assign branch_ex_mem_hazard = branch_ex_mem_hazard_rs || branch_ex_mem_hazard_rt;
    
    // 合并分支数据冒险
    wire branch_data_hazard;
    assign branch_data_hazard = branch_id_ex_hazard || branch_ex_mem_hazard;
    
    //--------------------------------------------------------------------------
    // 分支冒险检测
    // 当分支预测错误时，需要冲刷已取的错误指令
    // 当分支实际跳转时，也需要冲刷IF/ID中的指令
    // 注意：当存在分支数据冒险时，不应该冲刷，因为分支结果还不确定
    //--------------------------------------------------------------------------
    wire branch_hazard;
    assign branch_hazard = branch && pred_wrong && !branch_data_hazard;
    
    // 分支跳转冲刷：当分支实际跳转且不在停顿状态时，需要冲刷
    wire branch_taken_flush;
    assign branch_taken_flush = branch && branch_taken && !branch_data_hazard;
    
    //--------------------------------------------------------------------------
    // 跳转冒险检测
    // J/JAL/JR指令需要冲刷延迟槽中的指令（如果不使用延迟槽）
    //--------------------------------------------------------------------------
    wire jump_hazard;
    assign jump_hazard = jump || jump_reg;
    
    //--------------------------------------------------------------------------
    // 停顿信号生成
    //--------------------------------------------------------------------------
    // Load-Use冒险或分支数据冒险时停顿IF和ID阶段
    assign stall_if = load_use_hazard || branch_data_hazard;
    assign stall_id = load_use_hazard || branch_data_hazard;
    
    //--------------------------------------------------------------------------
    // 冲刷信号生成
    //--------------------------------------------------------------------------
    // 分支预测错误、分支实际跳转或跳转时冲刷IF/ID
    assign flush_if_id = branch_hazard || branch_taken_flush || jump_hazard;
    
    // Load-Use冒险、分支数据冒险或分支预测错误时冲刷ID/EX（插入气泡）
    assign flush_id_ex = load_use_hazard || branch_data_hazard || branch_hazard;

endmodule
