//==============================================================================
// Branch Predictor Property Test - 分支预测器属性测试
// Property 6: 分支预测器状态机正确性
// Validates: Requirements 5.2, 5.3, 5.4, 5.5
//==============================================================================

`timescale 1ns / 1ps

`include "defines.vh"

module test_branch_predictor;

    //--------------------------------------------------------------------------
    // 参数定义
    //--------------------------------------------------------------------------
    parameter CLK_PERIOD = 20;
    parameter NUM_TESTS = 100;
    parameter BHT_SIZE = `BHT_SIZE;
    parameter INDEX_WIDTH = `BHT_INDEX_WIDTH;
    
    //--------------------------------------------------------------------------
    // 信号声明
    //--------------------------------------------------------------------------
    reg         clk;
    reg         rst_n;
    
    // 预测接口
    reg  [31:0] pred_pc;
    reg         pred_valid;
    wire        pred_taken;
    
    // 更新接口
    reg         update_en;
    reg  [31:0] update_pc;
    reg         actual_taken;
    
    // 测试统计
    integer     test_pass;
    integer     test_fail;
    integer     i, j;
    integer     seed;
    
    // 状态跟踪
    reg  [1:0]  expected_state [0:BHT_SIZE-1];
    
    //--------------------------------------------------------------------------
    // DUT实例化
    //--------------------------------------------------------------------------
    branch_predictor #(
        .BHT_SIZE    (BHT_SIZE),
        .INDEX_WIDTH (INDEX_WIDTH)
    ) u_dut (
        .clk          (clk),
        .rst_n        (rst_n),
        .pred_pc      (pred_pc),
        .pred_valid   (pred_valid),
        .pred_taken   (pred_taken),
        .update_en    (update_en),
        .update_pc    (update_pc),
        .actual_taken (actual_taken)
    );
    
    //--------------------------------------------------------------------------
    // 时钟生成
    //--------------------------------------------------------------------------
    initial begin
        clk = 1'b0;
        forever #(CLK_PERIOD/2) clk = ~clk;
    end
    
    //--------------------------------------------------------------------------
    // 辅助函数
    //--------------------------------------------------------------------------
    
    // 计算BHT索引
    function [INDEX_WIDTH-1:0] get_index;
        input [31:0] pc;
        begin
            get_index = pc[INDEX_WIDTH+1:2];
        end
    endfunction
    
    // 计算期望的下一状态
    function [1:0] next_state;
        input [1:0] current;
        input       taken;
        begin
            case (current)
                `BHT_SNT: next_state = taken ? `BHT_WNT : `BHT_SNT;
                `BHT_WNT: next_state = taken ? `BHT_WT  : `BHT_SNT;
                `BHT_WT:  next_state = taken ? `BHT_ST  : `BHT_WNT;
                `BHT_ST:  next_state = taken ? `BHT_ST  : `BHT_WT;
                default:  next_state = `BHT_WNT;
            endcase
        end
    endfunction
    
    // 根据状态判断预测结果
    function predict_from_state;
        input [1:0] state;
        begin
            predict_from_state = state[1];  // 高位为1表示预测跳转
        end
    endfunction
    
    //--------------------------------------------------------------------------
    // 测试任务
    //--------------------------------------------------------------------------
    task reset_predictor;
        begin
            rst_n = 1'b0;
            pred_valid = 1'b0;
            update_en = 1'b0;
            #(CLK_PERIOD * 3);
            rst_n = 1'b1;
            #(CLK_PERIOD);
            
            // 初始化期望状态为WNT
            for (i = 0; i < BHT_SIZE; i = i + 1) begin
                expected_state[i] = `BHT_WNT;
            end
        end
    endtask
    
    task update_branch;
        input [31:0] pc;
        input        taken;
        reg [INDEX_WIDTH-1:0] idx;
        begin
            idx = get_index(pc);
            update_pc = pc;
            actual_taken = taken;
            update_en = 1'b1;
            @(posedge clk);
            update_en = 1'b0;
            
            // 更新期望状态
            expected_state[idx] = next_state(expected_state[idx], taken);
        end
    endtask
    
    task check_prediction;
        input [31:0] pc;
        input        expected_pred;
        begin
            pred_pc = pc;
            pred_valid = 1'b1;
            #1;  // 等待组合逻辑
            
            if (pred_taken == expected_pred) begin
                test_pass = test_pass + 1;
            end
            else begin
                $display("FAIL: PC=%h, expected pred=%b, got pred=%b",
                         pc, expected_pred, pred_taken);
                test_fail = test_fail + 1;
            end
            
            pred_valid = 1'b0;
        end
    endtask

    //--------------------------------------------------------------------------
    // 主测试流程
    //--------------------------------------------------------------------------
    initial begin
        test_pass = 0;
        test_fail = 0;
        seed = 98765;
        
        $display("========================================");
        $display("Branch Predictor Property Test");
        $display("Property 6: 分支预测器状态机正确性");
        $display("Validates: Requirements 5.2, 5.3, 5.4, 5.5");
        $display("========================================");
        
        //======================================================================
        // Property 6.1: 复位后初始状态
        // 所有条目应初始化为WNT (01)
        //======================================================================
        $display("\n--- Property 6.1: Initial State After Reset ---");
        
        reset_predictor();
        
        // 检查所有条目的初始预测（WNT应预测不跳转）
        for (i = 0; i < 16; i = i + 1) begin
            pred_pc = i << 2;  // 字对齐地址
            pred_valid = 1'b1;
            #1;
            
            if (pred_taken == 1'b0) begin
                test_pass = test_pass + 1;
            end
            else begin
                $display("FAIL: Initial state should predict not taken");
                test_fail = test_fail + 1;
            end
        end
        pred_valid = 1'b0;
        $display("Initial state check completed");
        
        //======================================================================
        // Property 6.2: 状态转换正确性
        // 两位饱和计数器状态转换规则
        //======================================================================
        $display("\n--- Property 6.2: State Transition Correctness ---");
        
        reset_predictor();
        
        // 测试单个条目的完整状态转换
        // WNT -> WT -> ST -> ST (连续taken)
        $display("Testing: WNT -> WT -> ST (consecutive taken)");
        
        // 初始状态是 WNT，预测不跳转
        check_prediction(32'h00000100, 1'b0);  // WNT预测不跳转
        
        update_branch(32'h00000100, 1'b1);  // WNT -> WT
        #1;
        check_prediction(32'h00000100, 1'b1);  // WT预测跳转
        
        update_branch(32'h00000100, 1'b1);  // WT -> ST
        #1;
        check_prediction(32'h00000100, 1'b1);  // ST预测跳转
        
        update_branch(32'h00000100, 1'b1);  // ST -> ST (饱和)
        #1;
        check_prediction(32'h00000100, 1'b1);  // ST预测跳转
        
        // ST -> WT -> WNT -> SNT (连续not taken)
        $display("Testing: ST -> WT -> WNT -> SNT (consecutive not taken)");
        
        update_branch(32'h00000100, 1'b0);  // ST -> WT
        #1;
        check_prediction(32'h00000100, 1'b1);  // WT预测跳转
        
        update_branch(32'h00000100, 1'b0);  // WT -> WNT
        #1;
        check_prediction(32'h00000100, 1'b0);  // WNT预测不跳转
        
        update_branch(32'h00000100, 1'b0);  // WNT -> SNT
        #1;
        check_prediction(32'h00000100, 1'b0);  // SNT预测不跳转
        
        update_branch(32'h00000100, 1'b0);  // SNT -> SNT (饱和)
        @(posedge clk);
        #1;
        check_prediction(32'h00000100, 1'b0);  // SNT预测不跳转
        
        //======================================================================
        // Property 6.3: 预测正确时强化
        // 预测正确时向当前预测方向强化
        //======================================================================
        $display("\n--- Property 6.3: Reinforcement on Correct Prediction ---");
        
        reset_predictor();
        
        // 从WNT开始，连续not taken应该强化到SNT
        check_prediction(32'h00000200, 1'b0);  // 初始WNT预测不跳转
        
        update_branch(32'h00000200, 1'b0);  // WNT -> SNT
        #1;
        
        // 验证状态为SNT
        check_prediction(32'h00000200, 1'b0);
        
        // 再次not taken，应保持SNT
        update_branch(32'h00000200, 1'b0);  // SNT -> SNT
        #1;
        check_prediction(32'h00000200, 1'b0);
        
        $display("Reinforcement test completed");
        
        //======================================================================
        // Property 6.4: 预测错误时转换
        // 预测错误时向相反方向转换一步
        //======================================================================
        $display("\n--- Property 6.4: Transition on Misprediction ---");
        
        reset_predictor();
        
        // 初始WNT预测不跳转
        check_prediction(32'h00000300, 1'b0);
        
        // 从WNT开始，taken应该转到WT
        update_branch(32'h00000300, 1'b1);  // WNT -> WT
        #1;
        check_prediction(32'h00000300, 1'b1);  // WT预测跳转
        
        // 从WT，not taken应该转到WNT
        update_branch(32'h00000300, 1'b0);  // WT -> WNT
        #1;
        check_prediction(32'h00000300, 1'b0);  // WNT预测不跳转
        
        $display("Misprediction transition test completed");
        
        //======================================================================
        // Property 6.5: 随机序列测试
        // *For any* 分支指令序列，状态机应正确更新
        //======================================================================
        $display("\n--- Property 6.5: Random Sequence Test ---");
        
        reset_predictor();
        
        for (i = 0; i < NUM_TESTS; i = i + 1) begin
            // 随机选择PC和分支结果
            update_pc = ($random(seed) % 256) << 2;  // 随机字对齐地址
            actual_taken = $random(seed) % 2;
            
            // 获取当前索引和期望状态
            j = get_index(update_pc);
            
            // 检查预测是否符合当前状态
            pred_pc = update_pc;
            pred_valid = 1'b1;
            #1;
            
            if (pred_taken == predict_from_state(expected_state[j])) begin
                test_pass = test_pass + 1;
            end
            else begin
                $display("FAIL: Prediction mismatch at iteration %d", i);
                $display("  PC=%h, state=%b, expected_pred=%b, got=%b",
                         update_pc, expected_state[j], 
                         predict_from_state(expected_state[j]), pred_taken);
                test_fail = test_fail + 1;
            end
            
            pred_valid = 1'b0;
            
            // 先更新期望状态
            expected_state[j] = next_state(expected_state[j], actual_taken);
            
            // 执行更新
            update_en = 1'b1;
            @(posedge clk);
            update_en = 1'b0;
            #1;
        end
        
        //======================================================================
        // Property 6.6: 不同条目独立性
        // 不同BHT条目应该独立更新
        //======================================================================
        $display("\n--- Property 6.6: Entry Independence ---");
        
        reset_predictor();
        
        // 更新条目0
        update_branch(32'h00000000, 1'b1);  // 条目0: WNT -> WT
        #1;
        
        // 更新条目1
        update_branch(32'h00000004, 1'b0);  // 条目1: WNT -> SNT
        #1;
        
        // 验证条目0仍然是WT
        check_prediction(32'h00000000, 1'b1);
        
        // 验证条目1是SNT
        check_prediction(32'h00000004, 1'b0);
        
        $display("Entry independence test completed");
        
        //----------------------------------------------------------------------
        // 测试结果汇总
        //----------------------------------------------------------------------
        $display("\n========================================");
        $display("Property Test Results Summary");
        $display("========================================");
        $display("PASSED: %0d", test_pass);
        $display("FAILED: %0d", test_fail);
        $display("Total:  %0d", test_pass + test_fail);
        $display("========================================");
        
        if (test_fail == 0)
            $display("ALL PROPERTY TESTS PASSED!");
        else
            $display("SOME PROPERTY TESTS FAILED!");
        
        #100;
        $finish;
    end
    
    //--------------------------------------------------------------------------
    // 波形输出
    //--------------------------------------------------------------------------
    initial begin
        $dumpfile("test_branch_predictor.vcd");
        $dumpvars(0, test_branch_predictor);
    end

endmodule
