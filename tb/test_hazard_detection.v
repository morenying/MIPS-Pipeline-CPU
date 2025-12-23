//==============================================================================
// Hazard Detection Unit Property Test - 冒险检测单元属性测试
// Property 5: Load-Use冒险检测
// Property 11: 控制冒险处理
// Validates: Requirements 4.1, 4.2, 4.3, 4.4, 4.5
//==============================================================================

`timescale 1ns / 1ps

`include "../rtl/include/defines.vh"

module test_hazard_detection;

    //--------------------------------------------------------------------------
    // 参数定义
    //--------------------------------------------------------------------------
    parameter NUM_TESTS = 100;  // 属性测试迭代次数
    
    //--------------------------------------------------------------------------
    // 信号声明
    //--------------------------------------------------------------------------
    // 输入信号
    reg  [4:0]  if_id_rs;
    reg  [4:0]  if_id_rt;
    reg  [4:0]  id_ex_rt;
    reg         id_ex_mem_read;
    reg         branch;
    reg         branch_taken;
    reg         jump;
    reg         jump_reg;
    reg         pred_taken;
    reg         pred_wrong;
    
    // 输出信号
    wire        stall_if;
    wire        stall_id;
    wire        flush_if_id;
    wire        flush_id_ex;
    
    // 测试统计
    integer     test_pass;
    integer     test_fail;
    integer     i;
    integer     seed;
    
    //--------------------------------------------------------------------------
    // DUT实例化
    //--------------------------------------------------------------------------
    hazard_detection_unit u_dut (
        .if_id_rs       (if_id_rs),
        .if_id_rt       (if_id_rt),
        .id_ex_rt       (id_ex_rt),
        .id_ex_mem_read (id_ex_mem_read),
        .branch         (branch),
        .branch_taken   (branch_taken),
        .jump           (jump),
        .jump_reg       (jump_reg),
        .pred_taken     (pred_taken),
        .pred_wrong     (pred_wrong),
        .stall_if       (stall_if),
        .stall_id       (stall_id),
        .flush_if_id    (flush_if_id),
        .flush_id_ex    (flush_id_ex)
    );
    
    //--------------------------------------------------------------------------
    // 属性验证函数
    //--------------------------------------------------------------------------
    
    // Property 5: Load-Use冒险检测
    // *For any* LW指令后紧跟使用加载数据的指令序列，冒险检测单元应当生成停顿信号
    function check_load_use_property;
        input [4:0]  rs, rt;
        input [4:0]  ex_rt;
        input        mem_read;
        input        stall_if_out, stall_id_out, flush_id_ex_out;
        reg          expected_hazard;
        begin
            check_load_use_property = 1;
            
            // 计算期望的Load-Use冒险
            expected_hazard = mem_read && 
                              ((ex_rt == rs) || (ex_rt == rt)) &&
                              (ex_rt != 5'd0);
            
            // 验证停顿信号
            if (expected_hazard) begin
                if (!stall_if_out || !stall_id_out) begin
                    $display("ERROR: Load-Use hazard should generate stall signals");
                    $display("  if_id_rs=%d, if_id_rt=%d, id_ex_rt=%d, mem_read=%b",
                             rs, rt, ex_rt, mem_read);
                    $display("  Expected: stall_if=1, stall_id=1");
                    $display("  Got: stall_if=%b, stall_id=%b", stall_if_out, stall_id_out);
                    check_load_use_property = 0;
                end
                if (!flush_id_ex_out) begin
                    $display("ERROR: Load-Use hazard should flush ID/EX (insert bubble)");
                    check_load_use_property = 0;
                end
            end
            else begin
                // 无Load-Use冒险时，不应因此产生停顿
                // 注意：其他冒险可能产生停顿，这里只检查Load-Use相关
            end
        end
    endfunction
    
    // Property 11: 控制冒险处理
    // *For any* 分支或跳转指令，当实际跳转发生时，应生成正确的冲刷信号
    function check_control_hazard_property;
        input        branch_in, pred_wrong_in;
        input        jump_in, jump_reg_in;
        input        flush_if_id_out, flush_id_ex_out;
        reg          expected_branch_flush;
        reg          expected_jump_flush;
        begin
            check_control_hazard_property = 1;
            
            // 分支预测错误时需要冲刷
            expected_branch_flush = branch_in && pred_wrong_in;
            
            // 跳转指令需要冲刷
            expected_jump_flush = jump_in || jump_reg_in;
            
            // 验证冲刷信号
            if (expected_branch_flush || expected_jump_flush) begin
                if (!flush_if_id_out) begin
                    $display("ERROR: Control hazard should flush IF/ID");
                    $display("  branch=%b, pred_wrong=%b, jump=%b, jump_reg=%b",
                             branch_in, pred_wrong_in, jump_in, jump_reg_in);
                    check_control_hazard_property = 0;
                end
            end
            
            if (expected_branch_flush) begin
                if (!flush_id_ex_out) begin
                    $display("ERROR: Branch misprediction should flush ID/EX");
                    check_control_hazard_property = 0;
                end
            end
        end
    endfunction

    //--------------------------------------------------------------------------
    // 主测试流程
    //--------------------------------------------------------------------------
    initial begin
        test_pass = 0;
        test_fail = 0;
        seed = 54321;
        
        $display("========================================");
        $display("Hazard Detection Unit Property Test");
        $display("Property 5: Load-Use冒险检测");
        $display("Property 11: 控制冒险处理");
        $display("Validates: Requirements 4.1, 4.2, 4.3, 4.4, 4.5");
        $display("========================================");
        
        //======================================================================
        // Property 5: Load-Use冒险检测测试
        //======================================================================
        $display("\n=== Property 5: Load-Use Hazard Detection ===");
        
        //----------------------------------------------------------------------
        // Property Test 5.1: 随机Load-Use冒险测试
        //----------------------------------------------------------------------
        $display("\n--- Property 5.1: Random Load-Use Hazard Tests ---");
        
        // 初始化非Load-Use相关信号
        branch = 1'b0;
        branch_taken = 1'b0;
        jump = 1'b0;
        jump_reg = 1'b0;
        pred_taken = 1'b0;
        pred_wrong = 1'b0;
        
        for (i = 0; i < NUM_TESTS; i = i + 1) begin
            // 生成随机输入
            if_id_rs = $random(seed) % 32;
            if_id_rt = $random(seed) % 32;
            id_ex_rt = $random(seed) % 32;
            id_ex_mem_read = $random(seed) % 2;
            
            #1; // 等待组合逻辑稳定
            
            // 验证属性
            if (check_load_use_property(if_id_rs, if_id_rt, id_ex_rt, id_ex_mem_read,
                                        stall_if, stall_id, flush_id_ex)) begin
                test_pass = test_pass + 1;
            end
            else begin
                test_fail = test_fail + 1;
                $display("FAIL at iteration %d", i);
            end
        end
        
        //----------------------------------------------------------------------
        // Property Test 5.2: 特定Load-Use场景
        //----------------------------------------------------------------------
        $display("\n--- Property 5.2: Specific Load-Use Scenarios ---");
        
        // 场景1: rs匹配Load目标
        if_id_rs = 5'd10;
        if_id_rt = 5'd11;
        id_ex_rt = 5'd10;  // 匹配rs
        id_ex_mem_read = 1'b1;
        
        #1;
        
        if (stall_if && stall_id && flush_id_ex) begin
            $display("PASS: Load-Use hazard detected (rs match)");
            test_pass = test_pass + 1;
        end
        else begin
            $display("FAIL: Load-Use hazard not detected (rs match)");
            test_fail = test_fail + 1;
        end
        
        // 场景2: rt匹配Load目标
        if_id_rs = 5'd12;
        if_id_rt = 5'd13;
        id_ex_rt = 5'd13;  // 匹配rt
        id_ex_mem_read = 1'b1;
        
        #1;
        
        if (stall_if && stall_id && flush_id_ex) begin
            $display("PASS: Load-Use hazard detected (rt match)");
            test_pass = test_pass + 1;
        end
        else begin
            $display("FAIL: Load-Use hazard not detected (rt match)");
            test_fail = test_fail + 1;
        end
        
        // 场景3: $0寄存器不应触发冒险
        if_id_rs = 5'd0;
        if_id_rt = 5'd0;
        id_ex_rt = 5'd0;
        id_ex_mem_read = 1'b1;
        
        #1;
        
        if (!stall_if && !stall_id) begin
            $display("PASS: No hazard for $0 register");
            test_pass = test_pass + 1;
        end
        else begin
            $display("FAIL: Should not stall for $0 register");
            test_fail = test_fail + 1;
        end
        
        // 场景4: 非Load指令不应触发冒险
        if_id_rs = 5'd15;
        if_id_rt = 5'd16;
        id_ex_rt = 5'd15;
        id_ex_mem_read = 1'b0;  // 非Load指令
        
        #1;
        
        if (!stall_if && !stall_id) begin
            $display("PASS: No hazard for non-Load instruction");
            test_pass = test_pass + 1;
        end
        else begin
            $display("FAIL: Should not stall for non-Load instruction");
            test_fail = test_fail + 1;
        end
        
        //======================================================================
        // Property 11: 控制冒险处理测试
        //======================================================================
        $display("\n=== Property 11: Control Hazard Handling ===");
        
        // 重置Load-Use相关信号
        id_ex_mem_read = 1'b0;
        
        //----------------------------------------------------------------------
        // Property Test 11.1: 随机控制冒险测试
        //----------------------------------------------------------------------
        $display("\n--- Property 11.1: Random Control Hazard Tests ---");
        
        for (i = 0; i < NUM_TESTS; i = i + 1) begin
            // 生成随机输入
            branch = $random(seed) % 2;
            pred_wrong = $random(seed) % 2;
            jump = $random(seed) % 2;
            jump_reg = $random(seed) % 2;
            
            #1;
            
            if (check_control_hazard_property(branch, pred_wrong, jump, jump_reg,
                                              flush_if_id, flush_id_ex)) begin
                test_pass = test_pass + 1;
            end
            else begin
                test_fail = test_fail + 1;
                $display("FAIL at iteration %d", i);
            end
        end
        
        //----------------------------------------------------------------------
        // Property Test 11.2: 分支预测错误场景
        //----------------------------------------------------------------------
        $display("\n--- Property 11.2: Branch Misprediction Scenarios ---");
        
        // 场景1: 分支预测错误
        branch = 1'b1;
        pred_wrong = 1'b1;
        jump = 1'b0;
        jump_reg = 1'b0;
        
        #1;
        
        if (flush_if_id && flush_id_ex) begin
            $display("PASS: Branch misprediction flushes pipeline");
            test_pass = test_pass + 1;
        end
        else begin
            $display("FAIL: Branch misprediction should flush IF/ID and ID/EX");
            test_fail = test_fail + 1;
        end
        
        // 场景2: 分支预测正确（不应冲刷）
        branch = 1'b1;
        pred_wrong = 1'b0;
        jump = 1'b0;
        jump_reg = 1'b0;
        
        #1;
        
        if (!flush_if_id) begin
            $display("PASS: Correct prediction does not flush");
            test_pass = test_pass + 1;
        end
        else begin
            $display("FAIL: Correct prediction should not flush");
            test_fail = test_fail + 1;
        end
        
        //----------------------------------------------------------------------
        // Property Test 11.3: 跳转指令场景
        //----------------------------------------------------------------------
        $display("\n--- Property 11.3: Jump Instruction Scenarios ---");
        
        // 场景1: J指令
        branch = 1'b0;
        pred_wrong = 1'b0;
        jump = 1'b1;
        jump_reg = 1'b0;
        
        #1;
        
        if (flush_if_id) begin
            $display("PASS: J instruction flushes IF/ID");
            test_pass = test_pass + 1;
        end
        else begin
            $display("FAIL: J instruction should flush IF/ID");
            test_fail = test_fail + 1;
        end
        
        // 场景2: JR指令
        branch = 1'b0;
        pred_wrong = 1'b0;
        jump = 1'b0;
        jump_reg = 1'b1;
        
        #1;
        
        if (flush_if_id) begin
            $display("PASS: JR instruction flushes IF/ID");
            test_pass = test_pass + 1;
        end
        else begin
            $display("FAIL: JR instruction should flush IF/ID");
            test_fail = test_fail + 1;
        end
        
        // 场景3: 无控制冒险
        branch = 1'b0;
        pred_wrong = 1'b0;
        jump = 1'b0;
        jump_reg = 1'b0;
        
        #1;
        
        if (!flush_if_id) begin
            $display("PASS: No control hazard, no flush");
            test_pass = test_pass + 1;
        end
        else begin
            $display("FAIL: Should not flush without control hazard");
            test_fail = test_fail + 1;
        end
        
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
        $dumpfile("test_hazard_detection.vcd");
        $dumpvars(0, test_hazard_detection);
    end

endmodule
