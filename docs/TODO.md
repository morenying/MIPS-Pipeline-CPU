# MIPS CPU 待完成功能

## 1. 分支数据冒险处理

**问题描述：**
当分支指令(BEQ/BNE)在ID阶段需要读取的寄存器值还在流水线中(EX/MEM阶段)时，CPU无法自动处理这种数据冒险。

**当前状态：**
- 需要程序员手动在分支指令前插入NOP
- 测试代码中使用NOP来避免冒险（取巧方案）
- `test_end_to_end.v` 中 BEQ 测试需要 3 个 NOP 才能正确工作
- `test_branch.v` 中只用 1 个 NOP 能通过是因为它是第一个测试，没有状态污染

**根本原因：**
分支比较在 ID 阶段进行，直接使用 `id_read_data1` 和 `id_read_data2`：
```verilog
// mips_cpu_top.v
assign branch_equal = (id_read_data1 == id_read_data2);
```
这些值来自寄存器堆的异步读取，没有前推机制。当前面的 ADDI 指令还在流水线中时，寄存器堆中的值是旧的。

**示例：**
```asm
addi $t0, $zero, 5    # 写 $t0
addi $t1, $zero, 10   # 写 $t1
beq  $t0, $t1, skip   # 读 $t0, $t1 - 此时$t0/$t1可能还没写回！
```

**解决方案（二选一）：**

### 方案A：分支数据冒险检测（停顿）
在 `hazard_detection_unit.v` 中添加检测逻辑：
- 检测分支指令的rs/rt是否与ID/EX阶段的目标寄存器冲突
- 检测分支指令的rs/rt是否与EX/MEM阶段的目标寄存器冲突
- 冲突时停顿IF/ID阶段，等待数据写回

### 方案B：分支操作数前推
在 `mips_cpu_top.v` 中添加前推逻辑：
- 从EX/MEM阶段前推数据到ID阶段的分支比较器
- 从MEM/WB阶段前推数据到ID阶段的分支比较器
- 修改 `id_read_data1` 和 `id_read_data2` 的来源

**涉及文件：**
- `rtl/hazard_detection_unit.v`
- `rtl/mips_cpu_top.v`

**优先级：** 高（影响程序正确性）

**测试验证：**
修复后应能通过以下测试（无需额外NOP）：
```asm
addi $t0, $zero, 5
addi $t1, $zero, 5
beq  $t0, $t1, target  # 应该能正确跳转
```

---

## 已完成的修复

### 2024-12-25
1. **寄存器堆写后读旁路** (`rtl/register_file.v`)
   - 解决WB阶段写入和ID阶段读取同一寄存器的冲突

2. **BEQ/BNE分支逻辑修复** (`rtl/mips_cpu_top.v`)
   - 修复 `branch_taken` 判断条件，原来BNE在相等时也会错误跳转
