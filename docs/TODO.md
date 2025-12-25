# MIPS CPU 待完成功能

## 已完成的功能

### 1. 分支数据冒险处理 ✅

**问题描述：**
当分支指令(BEQ/BNE)在ID阶段需要读取的寄存器值还在流水线中(EX/MEM阶段)时，CPU无法自动处理这种数据冒险。

**状态：** ✅ 已完成

**实现方案：** 分支数据冒险检测（停顿）
- 在 `hazard_detection_unit.v` 中添加了分支数据冒险检测逻辑
- 检测分支指令的rs/rt是否与ID/EX阶段的目标寄存器冲突
- 检测分支指令的rs/rt是否与EX/MEM阶段的目标寄存器冲突
- 冲突时停顿IF/ID阶段，等待数据写回
- 分支跳转时冲刷IF/ID寄存器
- 修复：当存在分支数据冒险时，不触发预测错误冲刷（等待数据就绪后再判断）

**测试结果：**
- `test_branch_data_hazard.v`: 12/12 通过 ✓
- `test_load_use_hazard.v`: 4/4 通过 ✓
- `test_branch.v`: 18/18 通过 ✓
- `test_end_to_end.v`: 30/30 通过 ✓

**涉及文件：**
- `rtl/hazard_detection_unit.v` - 添加了分支数据冒险检测
- `rtl/mips_cpu_top.v` - 连接了新增的冒险检测信号
- `tb/test_branch.v` - 修复了测试的复位时序
- `tb/test_branch_data_hazard.v` - 修复了分支偏移量

---

## 已完成的修复

### 2024-12-25
1. **寄存器堆写后读旁路** (`rtl/register_file.v`)
   - 解决WB阶段写入和ID阶段读取同一寄存器的冲突

2. **BEQ/BNE分支逻辑修复** (`rtl/mips_cpu_top.v`)
   - 修复 `branch_taken` 判断条件，原来BNE在相等时也会错误跳转

3. **分支数据冒险检测** (`rtl/hazard_detection_unit.v`)
   - 添加分支数据冒险检测逻辑
   - 检测ID/EX和EX/MEM阶段的数据冲突
   - 自动停顿等待数据就绪
   - 分支跳转时冲刷错误路径指令
   - 修复：分支数据冒险时不触发预测错误冲刷

4. **测试文件修复**
   - `tb/test_branch.v`: 修复复位时序，先加载指令再释放复位
   - `tb/test_branch_data_hazard.v`: 修复分支偏移量（+2改为+1）
