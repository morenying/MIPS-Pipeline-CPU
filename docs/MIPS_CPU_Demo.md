# MIPS 5级流水线CPU 精简演示文档

**学号: 2023212167**

---

## 一、指令格式 (32位)

### 1. R-Type 指令格式
```
┌────────┬───────┬───────┬───────┬───────┬────────┐
│ opcode │   rs  │   rt  │   rd  │ shamt │ funct  │
├────────┼───────┼───────┼───────┼───────┼────────┤
│ 31-26  │ 25-21 │ 20-16 │ 15-11 │ 10-6  │  5-0   │
│ 6 bits │ 5bits │ 5bits │ 5bits │ 5bits │ 6 bits │
│ 000000 │  源1  │  源2  │  目标 │ 移位量│ 功能码 │
└────────┴───────┴───────┴───────┴───────┴────────┘

示例: add $t2, $t0, $t1  (机器码: 0x01095020)
      000000 01000 01001 01010 00000 100000
      opcode  $t0   $t1   $t2  shamt  ADD
```

### 2. I-Type 指令格式
```
┌────────┬───────┬───────┬──────────────────────┐
│ opcode │   rs  │   rt  │     immediate        │
├────────┼───────┼───────┼──────────────────────┤
│ 31-26  │ 25-21 │ 20-16 │        15-0          │
│ 6 bits │ 5bits │ 5bits │       16 bits        │
│ 操作码 │  源   │  目标 │       立即数         │
└────────┴───────┴───────┴──────────────────────┘

示例: addi $s0, $0, 2  (机器码: 0x20100002)
      001000 00000 10000 0000000000000010
      ADDI    $0    $s0        2
```

### 3. J-Type 指令格式
```
┌────────┬────────────────────────────────────┐
│ opcode │            address                 │
├────────┼────────────────────────────────────┤
│ 31-26  │              25-0                  │
│ 6 bits │            26 bits                 │
│ 操作码 │           跳转地址                 │
└────────┴────────────────────────────────────┘

示例: j 0x00400008  (机器码: 0x08100002)
      000010 00000100000000000000000010
        J           target
```

---

## 二、控制信号说明

### 主控制信号 (Control Unit 生成)

| 信号名 | 位宽 | 功能说明 |
|--------|------|----------|
| `reg_write` | 1 | 寄存器写使能 (1=写入) |
| `reg_dst` | 1 | 目标寄存器选择 (0=rt, 1=rd) |
| `alu_src` | 1 | ALU源选择 (0=寄存器, 1=立即数) |
| `alu_op` | 2 | ALU操作类型 (00=加, 01=减, 10=R-type, 11=逻辑) |
| `mem_read` | 1 | 内存读使能 (LW指令) |
| `mem_write` | 1 | 内存写使能 (SW指令) |
| `mem_to_reg` | 1 | 写回数据选择 (0=ALU结果, 1=内存数据) |
| `branch` | 1 | 分支指令标志 |
| `branch_ne` | 1 | BNE指令标志 (1=BNE, 0=BEQ) |
| `jump` | 1 | J/JAL跳转标志 |
| `jump_reg` | 1 | JR跳转标志 |
| `link` | 1 | JAL链接标志 (保存返回地址) |

### 冒险控制信号 (Hazard Detection Unit 生成)

| 信号名 | 位宽 | 功能说明 |
|--------|------|----------|
| `stall_if` | 1 | IF阶段停顿 (PC保持不变) |
| `stall_id` | 1 | ID阶段停顿 (IF/ID寄存器保持) |
| `flush_if_id` | 1 | 冲刷IF/ID寄存器 (插入NOP) |
| `flush_id_ex` | 1 | 冲刷ID/EX寄存器 (插入气泡) |

### 前推控制信号 (Forwarding Unit 生成)

| 信号名 | 位宽 | 值 | 含义 |
|--------|------|-----|------|
| `forward_a` | 2 | 00 | 不前推，使用寄存器值 |
| | | 01 | 从MEM/WB阶段前推 |
| | | 10 | 从EX/MEM阶段前推 |
| `forward_b` | 2 | 同上 | ALU第二操作数前推选择 |

---

## 三、学号验证测试 (2023212167)

### 测试说明
使用10条ADDI指令，将学号每一位数字写入寄存器 $s0-$t9

### 指令序列
```asm
addi $s0, $0, 2    # $s0 = 2  (机器码: 20100002)
addi $s1, $0, 0    # $s1 = 0  (机器码: 20110000)
addi $s2, $0, 2    # $s2 = 2  (机器码: 20120002)
addi $s3, $0, 3    # $s3 = 3  (机器码: 20130003)
addi $s4, $0, 2    # $s4 = 2  (机器码: 20140002)
addi $s5, $0, 1    # $s5 = 1  (机器码: 20150001)
addi $s6, $0, 2    # $s6 = 2  (机器码: 20160002)
addi $s7, $0, 1    # $s7 = 1  (机器码: 20170001)
addi $t8, $0, 6    # $t8 = 6  (机器码: 20180006)
addi $t9, $0, 7    # $t9 = 7  (机器码: 20190007)
```

### 运行命令
```cmd
iverilog -o test_student_id.vvp -I rtl/include -g2012 rtl/*.v tb/test_student_id_simple.v
vvp test_student_id.vvp
gtkwave student_id.vcd
```

### GTKWave 关键信号
| 信号 | 说明 |
|------|------|
| `wb_reg_addr[4:0]` | 写入寄存器号 (16→25) |
| `wb_reg_data[31:0]` | 写入数据 (2,0,2,3,2,1,2,1,6,7) |
| `digit_0` ~ `digit_9` | 学号各位数字 |

### 波形分析
```
时间轴:  100ns    120ns    140ns    160ns    180ns    200ns ...
         ↓        ↓        ↓        ↓        ↓        ↓
wb_addr: 16       17       18       19       20       21  ...
wb_data:  2        0        2        3        2        1  ...
         ↓        ↓        ↓        ↓        ↓        ↓
学号:     2        0        2        3        2        1   2   1   6   7
```

---

## 四、数据前推测试 (Forwarding)

### 测试说明
3条连续依赖指令，展示前推机制消除数据冒险

### 指令序列
```asm
addi $t0, $0, 5     # $t0 = 5
add  $t1, $t0, $t0  # $t1 = 10 (需要从EX/MEM前推$t0)
add  $t2, $t1, $t1  # $t2 = 20 (需要从EX/MEM前推$t1)
```

### 运行命令
```cmd
iverilog -o test_fwd.vvp -I rtl/include -g2012 rtl/*.v tb/test_forwarding_simple.v
vvp test_fwd.vvp
gtkwave forwarding.vcd
```

### GTKWave 关键信号
| 信号 | 说明 |
|------|------|
| `forward_a[1:0]` | ALU操作数A前推选择 |
| `forward_b[1:0]` | ALU操作数B前推选择 |
| `stall_if`, `stall_id` | 应保持为0 (无停顿) |
| `reg_t0`, `reg_t1`, `reg_t2` | 寄存器最终值 |

### 波形分析
```
周期:     1     2     3     4     5     6     7
         ↓     ↓     ↓     ↓     ↓     ↓     ↓
指令:   ADDI  ADD1  ADD2   -     -     -     -
forward_a: 00   10    10   00    00    00    00
           ↑     ↑     ↑
          无   EX/MEM EX/MEM
          前推  前推   前推

结果: $t0=5, $t1=10, $t2=20 (无停顿，前推成功)
```

---

## 五、Load-Use冒险测试

### 测试说明
LW后立即使用加载数据，必须停顿1周期 (前推无法解决)

### 指令序列
```asm
lw   $t0, 0($0)     # $t0 = Mem[0] = 100
add  $t1, $t0, $t0  # $t1 = 200 (必须停顿1周期!)
```

### 运行命令
```cmd
iverilog -o test_lu.vvp -I rtl/include -g2012 rtl/*.v tb/test_loaduse_simple.v
vvp test_lu.vvp
gtkwave loaduse.vcd
```

### GTKWave 关键信号
| 信号 | 说明 |
|------|------|
| `stall_if` | 停顿信号 (变高1周期) |
| `stall_id` | 停顿信号 (变高1周期) |
| `mem_read` | LW指令内存读信号 |
| `reg_t0`, `reg_t1` | 寄存器最终值 |

### 波形分析
```
周期:     1     2     3     4     5     6     7     8
         ↓     ↓     ↓     ↓     ↓     ↓     ↓     ↓
指令:    LW   ADD   ADD   ADD    -     -     -     -
                    (停顿) (执行)
stall:    0     1     0     0     0     0     0     0
               ↑
            停顿1周期!

原因: LW在MEM阶段才读出数据，ADD在EX阶段就需要数据
      前推只能从EX/MEM或MEM/WB前推，无法从MEM阶段前推到EX阶段
      必须停顿1周期，等LW完成MEM阶段后再前推
```

---

## 六、分支预测测试

### 测试说明
BEQ分支跳转，展示分支预测和流水线冲刷

### 指令序列
```asm
addi $t0, $0, 5     # $t0 = 5
addi $t1, $0, 5     # $t1 = 5
beq  $t0, $t1, +1   # 相等，跳转 (跳过下一条)
addi $t2, $0, 99    # 被跳过 (冲刷)
addi $t3, $0, 7     # $t3 = 7 (跳转目标)
```

### 运行命令
```cmd
iverilog -o test_br.vvp -I rtl/include -g2012 rtl/*.v tb/test_branch_simple.v
vvp test_br.vvp
gtkwave branch.vcd
```

### GTKWave 关键信号
| 信号 | 说明 |
|------|------|
| `branch` | 分支指令标志 |
| `branch_taken` | 实际分支结果 (1=跳转) |
| `pred_taken` | 预测结果 |
| `pred_wrong` | 预测错误标志 |
| `flush_if_id` | 冲刷IF/ID寄存器 |
| `reg_t2` | 应为0 (指令被冲刷) |
| `reg_t3` | 应为7 (跳转目标执行) |

### 波形分析
```
周期:     1     2     3     4     5     6     7
         ↓     ↓     ↓     ↓     ↓     ↓     ↓
PC:      0     4     8     C    10     -     -
指令:  ADDI1 ADDI2  BEQ  ADDI3 ADDI4   -     -
                          (冲刷) (执行)
branch:   0     0     1     0     0     0     0
taken:    0     0     1     0     0     0     0
flush:    0     0     1     0     0     0     0
                     ↑
               冲刷错误路径!

结果: $t2=0 (被冲刷), $t3=7 (正确执行)
```

---

## 七、支持的37条指令

### R-Type (23条)
| 指令 | Funct | 功能 |
|------|-------|------|
| ADD | 100000 | 加法 |
| ADDU | 100001 | 无符号加法 |
| SUB | 100010 | 减法 |
| SUBU | 100011 | 无符号减法 |
| AND | 100100 | 按位与 |
| OR | 100101 | 按位或 |
| XOR | 100110 | 按位异或 |
| NOR | 100111 | 按位或非 |
| SLT | 101010 | 小于置位 |
| SLTU | 101011 | 无符号小于置位 |
| SLL | 000000 | 逻辑左移 |
| SRL | 000010 | 逻辑右移 |
| SRA | 000011 | 算术右移 |
| SLLV | 000100 | 变量逻辑左移 |
| SRLV | 000110 | 变量逻辑右移 |
| SRAV | 000111 | 变量算术右移 |
| JR | 001000 | 寄存器跳转 |
| MULT | 011000 | 有符号乘法 |
| MULTU | 011001 | 无符号乘法 |
| DIV | 011010 | 有符号除法 |
| DIVU | 011011 | 无符号除法 |
| MFHI | 010000 | 读HI寄存器 |
| MFLO | 010010 | 读LO寄存器 |

### I-Type (12条)
| 指令 | Opcode | 功能 |
|------|--------|------|
| ADDI | 001000 | 立即数加法 |
| ADDIU | 001001 | 无符号立即数加法 |
| SLTI | 001010 | 立即数小于置位 |
| SLTIU | 001011 | 无符号立即数小于置位 |
| ANDI | 001100 | 立即数按位与 |
| ORI | 001101 | 立即数按位或 |
| XORI | 001110 | 立即数按位异或 |
| LUI | 001111 | 加载高位立即数 |
| LW | 100011 | 加载字 |
| SW | 101011 | 存储字 |
| BEQ | 000100 | 相等分支 |
| BNE | 000101 | 不等分支 |

### J-Type (2条)
| 指令 | Opcode | 功能 |
|------|--------|------|
| J | 000010 | 无条件跳转 |
| JAL | 000011 | 跳转并链接 |

---

## 八、测试命令汇总

```cmd
:: 学号验证测试
iverilog -o test_student_id.vvp -I rtl/include -g2012 rtl/*.v tb/test_student_id_simple.v
vvp test_student_id.vvp
gtkwave student_id.vcd

:: 数据前推测试
iverilog -o test_fwd.vvp -I rtl/include -g2012 rtl/*.v tb/test_forwarding_simple.v
vvp test_fwd.vvp
gtkwave forwarding.vcd

:: Load-Use冒险测试
iverilog -o test_lu.vvp -I rtl/include -g2012 rtl/*.v tb/test_loaduse_simple.v
vvp test_lu.vvp
gtkwave loaduse.vcd

:: 分支预测测试
iverilog -o test_br.vvp -I rtl/include -g2012 rtl/*.v tb/test_branch_simple.v
vvp test_br.vvp
gtkwave branch.vcd

:: 37条指令完整测试
iverilog -o test_all.vvp -I rtl/include -g2012 rtl/*.v tb/test_all_37_instructions.v
vvp test_all.vvp
```

---

**学号: 2023212167**
