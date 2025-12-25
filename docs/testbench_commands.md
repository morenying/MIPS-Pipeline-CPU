# MIPS CPU Testbench 运行命令指南

本文档包含所有 testbench 文件的编译、运行、波形查看命令和预期结果。

**环境要求：**
- Icarus Verilog 12.0
- GTKWave 3.3.108
- 工作目录：`E:\Vivado\01\`

**使用方法：**
1. 打开 CMD，进入项目目录：`cd /d E:\Vivado\01`
2. 复制下面的命令直接粘贴运行

---

## 1. ALU 测试

**文件：** `tb/test_alu.v`
**功能：** ALU 属性测试，每种运算 100+ 次随机测试

**编译运行：**
```cmd
iverilog -o test_alu.vvp -I rtl/include tb/test_alu.v rtl/alu.v
vvp test_alu.vvp
```

**预期结果：** PASSED: 1200+, FAILED: 0, 显示 `ALL ALU PROPERTY TESTS PASSED!`

---

## 2. 寄存器文件测试

**文件：** `tb/test_register_file.v`
**功能：** 寄存器文件读写一致性测试

**编译运行：**
```cmd
iverilog -o test_register_file.vvp -I rtl/include tb/test_register_file.v rtl/register_file.v
vvp test_register_file.vvp
```

**查看波形：**
```cmd
gtkwave test_register_file.vcd
```

**预期结果：** PASSED: 175+, FAILED: 0, 显示 `ALL REGISTER FILE PROPERTY TESTS PASSED!`

---

## 3. 存储器测试

**文件：** `tb/test_memory.v`
**功能：** 数据存储器往返测试

**编译运行：**
```cmd
iverilog -o test_memory.vvp -I rtl/include tb/test_memory.v rtl/data_memory.v
vvp test_memory.vvp
```

**查看波形：**
```cmd
gtkwave test_memory.vcd
```

**预期结果：** PASSED: 128+, FAILED: 0, 显示 `ALL MEMORY PROPERTY TESTS PASSED!`

---

## 4. 前推单元测试

**文件：** `tb/test_forwarding_unit.v`
**功能：** 前推单元优先级和正确性测试

**编译运行：**
```cmd
iverilog -o test_forwarding_unit.vvp -I rtl/include tb/test_forwarding_unit.v rtl/forwarding_unit.v
vvp test_forwarding_unit.vvp
```

**查看波形：**
```cmd
gtkwave test_forwarding_unit.vcd
```

**预期结果：** PASSED: 105, FAILED: 0, 显示 `ALL PROPERTY TESTS PASSED!`

---

## 5. 冒险检测测试

**文件：** `tb/test_hazard_detection.v`
**功能：** Load-Use 和控制冒险检测测试

**编译运行：**
```cmd
iverilog -o test_hazard_detection.vvp -I rtl/include tb/test_hazard_detection.v rtl/hazard_detection_unit.v
vvp test_hazard_detection.vvp
```

**查看波形：**
```cmd
gtkwave test_hazard_detection.vcd
```

**预期结果：** PASSED: 210+, FAILED: 0, 显示 `ALL PROPERTY TESTS PASSED!`

---

## 6. 分支预测器测试

**文件：** `tb/test_branch_predictor.v`
**功能：** 2-bit 饱和计数器状态机测试

**编译运行：**
```cmd
iverilog -o test_branch_predictor.vvp -I rtl/include tb/test_branch_predictor.v rtl/branch_predictor.v
vvp test_branch_predictor.vvp
```

**查看波形：**
```cmd
gtkwave test_branch_predictor.vcd
```

**预期结果：** PASSED: 130+, FAILED: 0, 显示 `ALL PROPERTY TESTS PASSED!`

---

## 7. 乘除法测试

**文件：** `tb/test_mult_div.v`
**功能：** 测试 MULT、MULTU、DIV、DIVU 指令

**编译运行：**
```cmd
iverilog -o test_mult_div.vvp -I rtl/include tb/test_mult_div.v rtl/mult_div_unit.v
vvp test_mult_div.vvp
```

**查看波形：**
```cmd
gtkwave test_mult_div.vcd
```

**预期结果：** PASSED: 110+, FAILED: 0, 显示 `ALL MULT/DIV PROPERTY TESTS PASSED!`

---

## 8. 基本指令测试

**文件：** `tb/test_basic_instructions.v`
**功能：** 测试全部 28 条 MIPS 指令

**编译运行：**
```cmd
iverilog -o test_basic_instructions.vvp -I rtl/include tb/test_basic_instructions.v rtl/mips_cpu_top.v rtl/if_stage.v rtl/id_stage.v rtl/ex_stage.v rtl/mem_stage.v rtl/wb_stage.v rtl/if_id_reg.v rtl/id_ex_reg.v rtl/ex_mem_reg.v rtl/mem_wb_reg.v rtl/instruction_memory.v rtl/register_file.v rtl/control_unit.v rtl/alu_control.v rtl/alu.v rtl/data_memory.v rtl/forwarding_unit.v rtl/hazard_detection_unit.v rtl/branch_predictor.v rtl/mult_div_unit.v
vvp test_basic_instructions.vvp
```

**查看波形：**
```cmd
gtkwave test_basic_instructions.vcd
```

**预期结果：** PASSED: 16, FAILED: 0, 显示 `ALL TESTS PASSED!`

---

## 9. 分支指令测试

**文件：** `tb/test_branch.v`
**功能：** 测试 BEQ、BNE、J、JAL 等分支跳转指令

**编译运行：**
```cmd
iverilog -o test_branch.vvp -I rtl/include tb/test_branch.v rtl/mips_cpu_top.v rtl/if_stage.v rtl/id_stage.v rtl/ex_stage.v rtl/mem_stage.v rtl/wb_stage.v rtl/if_id_reg.v rtl/id_ex_reg.v rtl/ex_mem_reg.v rtl/mem_wb_reg.v rtl/instruction_memory.v rtl/register_file.v rtl/control_unit.v rtl/alu_control.v rtl/alu.v rtl/data_memory.v rtl/forwarding_unit.v rtl/hazard_detection_unit.v rtl/branch_predictor.v rtl/mult_div_unit.v
vvp test_branch.vvp
```

**查看波形：**
```cmd
gtkwave test_branch.vcd
```

**预期结果：** PASSED: 18, FAILED: 0, 显示 `ALL TESTS PASSED!`

---

## 10. 数据冒险测试

**文件：** `tb/test_data_hazards.v`
**功能：** 测试 EX-to-EX、MEM-to-EX 前推、Load-Use 冒险

**编译运行：**
```cmd
iverilog -o test_data_hazards.vvp -I rtl/include tb/test_data_hazards.v rtl/mips_cpu_top.v rtl/if_stage.v rtl/id_stage.v rtl/ex_stage.v rtl/mem_stage.v rtl/wb_stage.v rtl/if_id_reg.v rtl/id_ex_reg.v rtl/ex_mem_reg.v rtl/mem_wb_reg.v rtl/instruction_memory.v rtl/register_file.v rtl/control_unit.v rtl/alu_control.v rtl/alu.v rtl/data_memory.v rtl/forwarding_unit.v rtl/hazard_detection_unit.v rtl/branch_predictor.v rtl/mult_div_unit.v
vvp test_data_hazards.vvp
```

**查看波形：**
```cmd
gtkwave test_data_hazards.vcd
```

**预期结果：** PASSED: 10, FAILED: 0, 显示 `ALL TESTS PASSED!`

---

## 11. 复位行为测试

**文件：** `tb/test_reset_behavior.v`
**功能：** 复位行为属性测试

**编译运行：**
```cmd
iverilog -o test_reset_behavior.vvp -I rtl/include tb/test_reset_behavior.v rtl/mips_cpu_top.v rtl/if_stage.v rtl/id_stage.v rtl/ex_stage.v rtl/mem_stage.v rtl/wb_stage.v rtl/if_id_reg.v rtl/id_ex_reg.v rtl/ex_mem_reg.v rtl/mem_wb_reg.v rtl/instruction_memory.v rtl/register_file.v rtl/control_unit.v rtl/alu_control.v rtl/alu.v rtl/data_memory.v rtl/forwarding_unit.v rtl/hazard_detection_unit.v rtl/branch_predictor.v rtl/mult_div_unit.v
vvp test_reset_behavior.vvp
```

**查看波形：**
```cmd
gtkwave test_reset_behavior.vcd
```

**预期结果：** PASSED: 15, FAILED: 0, 显示 `ALL PROPERTY TESTS PASSED!`

---

## 12. 端到端测试

**文件：** `tb/test_end_to_end.v`
**功能：** 端到端指令执行属性测试

**编译运行：**
```cmd
iverilog -o test_end_to_end.vvp -I rtl/include tb/test_end_to_end.v rtl/mips_cpu_top.v rtl/if_stage.v rtl/id_stage.v rtl/ex_stage.v rtl/mem_stage.v rtl/wb_stage.v rtl/if_id_reg.v rtl/id_ex_reg.v rtl/ex_mem_reg.v rtl/mem_wb_reg.v rtl/instruction_memory.v rtl/register_file.v rtl/control_unit.v rtl/alu_control.v rtl/alu.v rtl/data_memory.v rtl/forwarding_unit.v rtl/hazard_detection_unit.v rtl/branch_predictor.v rtl/mult_div_unit.v
vvp test_end_to_end.vvp
```

**查看波形：**
```cmd
gtkwave test_end_to_end.vcd
```

**预期结果：** PASSED: 30+, FAILED: 0, 显示 `ALL PROPERTY TESTS PASSED!`

---

## 13. 流水线寄存器测试

**文件：** `tb/test_pipeline_regs.v`
**功能：** 流水线寄存器数据传递属性测试（IF/ID, ID/EX, EX/MEM, MEM/WB）

**编译运行：**
```cmd
iverilog -o test_pipeline_regs.vvp -I rtl/include tb/test_pipeline_regs.v rtl/if_id_reg.v rtl/id_ex_reg.v rtl/ex_mem_reg.v rtl/mem_wb_reg.v
vvp test_pipeline_regs.vvp
```

**查看波形：**
```cmd
gtkwave test_pipeline_regs.vcd
```

**预期结果：** PASSED: 407, FAILED: 0, 显示 `ALL PROPERTY TESTS PASSED!`

---

## 14. Load-Use冒险对比测试

**文件：** `tb/test_load_use_hazard.v`
**功能：** Load-Use冒险对比测试，验证停顿机制和前推机制
**学号：** 2023212167 (结果: $3=0x00202321, $4=0x00002167)

**编译运行：**
```cmd
iverilog -o test_load_use_hazard.vvp -I rtl/include tb/test_load_use_hazard.v rtl/mips_cpu_top.v rtl/if_stage.v rtl/id_stage.v rtl/ex_stage.v rtl/mem_stage.v rtl/wb_stage.v rtl/if_id_reg.v rtl/id_ex_reg.v rtl/ex_mem_reg.v rtl/mem_wb_reg.v rtl/instruction_memory.v rtl/register_file.v rtl/control_unit.v rtl/alu_control.v rtl/alu.v rtl/data_memory.v rtl/forwarding_unit.v rtl/hazard_detection_unit.v rtl/branch_predictor.v rtl/mult_div_unit.v
vvp test_load_use_hazard.vvp
```

**查看波形：**
```cmd
gtkwave test_load_use_hazard.vcd
```

**预期结果：** 
- PASSED: 4, FAILED: 0
- $3 = 0x00202321 (202321)
- $4 = 0x00002167 (2167)
- 拼接 = 2023212167 (学号)

**波形观察要点：**
- Test1: `stall_if`, `stall_id` 在 LW→ADD 时触发
- Test2: 无停顿，`forward_a` 或 `forward_b` 触发

---

## 15. 分支数据冒险测试

**文件：** `tb/test_branch_data_hazard.v`
**功能：** 分支数据冒险测试，验证无需手动插入NOP
**学号：** 2023212167 (结果: $3=0x00202321, $4=0x00002167)

**编译运行：**
```cmd
iverilog -o test_branch_data_hazard.vvp -I rtl/include tb/test_branch_data_hazard.v rtl/mips_cpu_top.v rtl/if_stage.v rtl/id_stage.v rtl/ex_stage.v rtl/mem_stage.v rtl/wb_stage.v rtl/if_id_reg.v rtl/id_ex_reg.v rtl/ex_mem_reg.v rtl/mem_wb_reg.v rtl/instruction_memory.v rtl/register_file.v rtl/control_unit.v rtl/alu_control.v rtl/alu.v rtl/data_memory.v rtl/forwarding_unit.v rtl/hazard_detection_unit.v rtl/branch_predictor.v rtl/mult_div_unit.v
vvp test_branch_data_hazard.vvp
```

**查看波形：**
```cmd
gtkwave test_branch_data_hazard.vcd
```

**预期结果：** 
- PASSED: 12, FAILED: 0
- 分支数据冒险自动停顿，无需手动插入NOP
- $3 = 0x00202321 (202321)
- $4 = 0x00002167 (2167)
- 拼接 = 2023212167 (学号)

---

## 16. 主测试平台

**文件：** `tb/mips_cpu_tb.v`
**功能：** CPU 主测试平台，提供时钟、复位，加载测试程序

**编译运行：**
```cmd
iverilog -o mips_cpu_tb.vvp -I rtl/include tb/mips_cpu_tb.v rtl/mips_cpu_top.v rtl/if_stage.v rtl/id_stage.v rtl/ex_stage.v rtl/mem_stage.v rtl/wb_stage.v rtl/if_id_reg.v rtl/id_ex_reg.v rtl/ex_mem_reg.v rtl/mem_wb_reg.v rtl/instruction_memory.v rtl/register_file.v rtl/control_unit.v rtl/alu_control.v rtl/alu.v rtl/data_memory.v rtl/forwarding_unit.v rtl/hazard_detection_unit.v rtl/branch_predictor.v rtl/mult_div_unit.v
vvp mips_cpu_tb.vvp
```

**查看波形：**
```cmd
gtkwave mips_cpu_tb.vcd
```

**预期结果：** 显示每个时钟周期的 PC、指令、寄存器信息，最后显示 `Simulation finished at time 10000`

---

## 测试结果汇总表

| 测试文件 | 测试数量 | 预期结果 |
|---------|---------|---------|
| test_alu | 1200+ | ALL PASSED |
| test_register_file | 175+ | ALL PASSED |
| test_memory | 128+ | ALL PASSED |
| test_forwarding_unit | 105 | ALL PASSED |
| test_hazard_detection | 210+ | ALL PASSED |
| test_branch_predictor | 130+ | ALL PASSED |
| test_mult_div | 110+ | ALL PASSED |
| test_basic_instructions | 16 | ALL PASSED |
| test_branch | 18 | ALL PASSED |
| test_data_hazards | 10 | ALL PASSED |
| test_reset_behavior | 15 | ALL PASSED |
| test_end_to_end | 30+ | ALL PASSED |
| test_pipeline_regs | 407 | ALL PASSED |
| test_load_use_hazard | 4 | ALL PASSED (学号: 2023212167) |
| test_branch_data_hazard | 12 | ALL PASSED (学号: 2023212167) |
| **test_all_37_instructions** | **38** | **ALL PASSED (学号: 2023212167)** |

---

## 17. 37条指令完整测试 (学号验证版)

**文件：** `tb/test_all_37_instructions.v`
**功能：** 测试全部37条MIPS指令，通过计算在寄存器中产生学号
**学号：** 2023212167

**编译运行：**
```cmd
iverilog -o test_all_37_instructions.vvp -I rtl/include -g2012 rtl/*.v tb/test_all_37_instructions.v
vvp test_all_37_instructions.vvp
```

**查看波形：**
```cmd
gtkwave test_all_37_instructions.vcd
```

**预期结果：** 
- PASSED: 38, FAILED: 0
- 学号验证表格：
  ```
  │ $s0 │ $s1 │ $s2 │ $s3 │ $s4 │ $s5 │ $s6 │ $s7 │ $t8 │ $t9 │
  │  2  │  0  │  2  │  3  │  2  │  1  │  2  │  1  │  6  │  7  │
  ```
- 显示 `★★★ STUDENT ID: 2023212167 ★★★ VERIFIED SUCCESS!`
- 显示 `✓ ALL 37 INSTRUCTIONS PASSED! ✓`

**测试的37条指令：**

| 类型 | 指令 |
|------|------|
| R-Type算术 | ADD, ADDU, SUB, SUBU |
| R-Type逻辑 | AND, OR, XOR, NOR |
| R-Type比较 | SLT, SLTU |
| R-Type移位 | SLL, SRL, SRA, SLLV, SRLV, SRAV |
| R-Type跳转 | JR |
| R-Type乘除 | MULT, MULTU, DIV, DIVU, MFHI, MFLO |
| I-Type算术 | ADDI, ADDIU, SLTI, SLTIU |
| I-Type逻辑 | ANDI, ORI, XORI, LUI |
| I-Type访存 | LW, SW |
| I-Type分支 | BEQ, BNE |
| J-Type | J, JAL |

**学号计算方式：**
- $s0 = ADD(1+1) = 2
- $s1 = AND(1&0) = 0
- $s2 = SLL(1<<1) = 2
- $s3 = OR(1|2) = 3
- $s4 = ADDU(1+1) = 2
- $s5 = SRL(2>>1) = 1
- $s6 = SUB(3-1) = 2
- $s7 = SLT(1<2) = 1
- $t8 = XOR(5^3) = 6
- $t9 = SUBU(7-0) = 7

**详细文档：** 参见 `docs/instruction_test_guide.md`

---

## 常见问题

**Q1: 编译时找不到 include 文件**
确保使用 `-I rtl/include` 参数。

**Q2: 波形文件没有生成**
检查 testbench 中是否有 `$dumpfile` 和 `$dumpvars` 语句。

**Q3: GTKWave 打开慢**
可以转换为 FST 格式：`vcd2fst input.vcd output.fst`

**Q4: 测试失败怎么办**
1. 查看控制台输出的 FAIL 信息
2. 使用 GTKWave 查看波形分析问题
3. 检查对应的 RTL 模块实现

---

*文档生成时间：2024年12月*
