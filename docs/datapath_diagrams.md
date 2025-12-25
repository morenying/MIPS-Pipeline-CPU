# MIPS 5级流水线数据通路图

本文档使用 Mermaid 图表描述 MIPS CPU 的数据通路和控制流程。

---

## 1. 流水线阶段概览 (Timeline)

```mermaid
timeline
    title MIPS 5级流水线数据通路

    section IF (取指阶段)
        PC寄存器 : 保存当前指令地址
        指令存储器 : 根据PC读取32位指令
        PC+4计算 : 准备下一条顺序指令地址
        分支预测器 : 2-bit饱和计数器预测分支方向

    section ID (译码阶段)
        指令译码 : 解析opcode/rs/rt/rd/shamt/funct
        寄存器堆读取 : 同时读取rs和rt两个寄存器
        立即数扩展 : 符号扩展或零扩展16位立即数
        控制单元 : 生成ALU/MEM/WB控制信号
        分支比较 : 判断BEQ/BNE条件(存在数据冒险)

    section EX (执行阶段)
        ALU运算 : 算术/逻辑/移位/比较运算
        前推单元 : 从EX/MEM和MEM/WB前推数据
        乘除法单元 : 处理MULT/DIV/MFHI/MFLO
        目标寄存器选择 : R-type用rd, I-type用rt

    section MEM (访存阶段)
        数据存储器 : LW读取/SW写入
        地址来自ALU结果 : 基址+偏移量

    section WB (写回阶段)
        数据选择 : ALU结果/内存数据/PC+4
        寄存器写入 : 写回目标寄存器
```

---

## 2. 数据通路框图 (Flowchart)

```mermaid
flowchart TB
    subgraph IF["IF 取指阶段"]
        PC[("PC<br>程序计数器")]
        IMEM["指令存储器<br>IMEM"]
        ADD4["PC+4<br>加法器"]
        BP["分支预测器<br>2-bit"]
        
        PC --> IMEM
        PC --> ADD4
        PC --> BP
    end
    
    subgraph IFID["IF/ID 流水线寄存器"]
        IFID_PC["PC"]
        IFID_PC4["PC+4"]
        IFID_INST["指令"]
    end
    
    subgraph ID["ID 译码阶段"]
        DECODE["指令译码器"]
        RF["寄存器堆<br>32x32bit"]
        SIGNEXT["符号扩展"]
        ZEROEXT["零扩展"]
        CTRL["控制单元"]
        BRANCH_CMP["分支比较器<br>⚠️存在数据冒险"]
        BRANCH_ADD["分支地址<br>计算"]
        JUMP_CALC["跳转地址<br>计算"]
    end
    
    subgraph IDEX["ID/EX 流水线寄存器"]
        IDEX_DATA["操作数"]
        IDEX_IMM["立即数"]
        IDEX_CTRL["控制信号"]
    end
    
    subgraph EX["EX 执行阶段"]
        FWD_MUX_A["前推MUX A"]
        FWD_MUX_B["前推MUX B"]
        ALU_SRC_MUX["ALU源MUX"]
        ALU["ALU<br>算术逻辑单元"]
        ALU_CTRL["ALU控制"]
        MULDIV["乘除法单元"]
        REG_DST_MUX["目标寄存器MUX"]
    end
    
    subgraph EXMEM["EX/MEM 流水线寄存器"]
        EXMEM_RESULT["ALU结果"]
        EXMEM_DATA["写数据"]
        EXMEM_CTRL["控制信号"]
    end
    
    subgraph MEM["MEM 访存阶段"]
        DMEM["数据存储器<br>DMEM"]
    end
    
    subgraph MEMWB["MEM/WB 流水线寄存器"]
        MEMWB_ALU["ALU结果"]
        MEMWB_MEM["内存数据"]
        MEMWB_CTRL["控制信号"]
    end
    
    subgraph WB["WB 写回阶段"]
        WB_MUX["写回数据MUX"]
    end
    
    %% IF阶段连接
    IMEM --> IFID_INST
    ADD4 --> IFID_PC4
    PC --> IFID_PC
    
    %% ID阶段连接
    IFID_INST --> DECODE
    IFID_INST --> RF
    IFID_INST --> SIGNEXT
    IFID_INST --> ZEROEXT
    DECODE --> CTRL
    RF --> BRANCH_CMP
    IFID_PC4 --> BRANCH_ADD
    SIGNEXT --> BRANCH_ADD
    
    %% EX阶段连接
    FWD_MUX_A --> ALU
    ALU_SRC_MUX --> ALU
    ALU_CTRL --> ALU
    ALU --> EXMEM_RESULT
    
    %% MEM阶段连接
    EXMEM_RESULT --> DMEM
    EXMEM_DATA --> DMEM
    DMEM --> MEMWB_MEM
    EXMEM_RESULT --> MEMWB_ALU
    
    %% WB阶段连接
    MEMWB_ALU --> WB_MUX
    MEMWB_MEM --> WB_MUX
    WB_MUX --> RF
    
    %% 前推路径 (虚线)
    EXMEM_RESULT -.->|"前推"| FWD_MUX_A
    EXMEM_RESULT -.->|"前推"| FWD_MUX_B
    WB_MUX -.->|"前推"| FWD_MUX_A
    WB_MUX -.->|"前推"| FWD_MUX_B
    
    %% 分支/跳转路径
    BRANCH_CMP -.->|"分支结果"| PC
    BRANCH_ADD -.->|"分支目标"| PC
    JUMP_CALC -.->|"跳转目标"| PC
```

---

## 3. 数据冒险与前推 (Sequence Diagram)

```mermaid
sequenceDiagram
    participant IF as IF阶段
    participant ID as ID阶段
    participant EX as EX阶段
    participant MEM as MEM阶段
    participant WB as WB阶段
    participant FWD as 前推单元

    Note over IF,WB: 场景: ADD $3,$1,$2 后跟 SUB $4,$3,$5 (RAW冒险)
    
    rect rgb(200, 230, 200)
        Note over IF: Cycle 1
        IF->>ID: ADD $3,$1,$2
    end
    
    rect rgb(200, 230, 200)
        Note over IF: Cycle 2
        IF->>ID: SUB $4,$3,$5
        ID->>EX: ADD进入EX
    end
    
    rect rgb(255, 200, 200)
        Note over IF: Cycle 3 - 冒险检测
        ID->>FWD: SUB需要$3
        EX->>FWD: ADD正在计算$3
        FWD-->>EX: 前推信号: forward_a=10
        EX->>MEM: ADD结果→EX/MEM
        Note over EX: SUB从EX/MEM获取$3
    end
    
    rect rgb(200, 230, 200)
        Note over IF: Cycle 4
        MEM->>WB: ADD结果写回
        EX->>MEM: SUB完成
    end
```

---

## 4. Load-Use冒险处理 (Sequence Diagram)

```mermaid
sequenceDiagram
    participant IF as IF阶段
    participant ID as ID阶段
    participant EX as EX阶段
    participant MEM as MEM阶段
    participant WB as WB阶段
    participant HDU as 冒险检测单元

    Note over IF,WB: 场景: LW $2,0($1) 后跟 ADD $3,$2,$4 (Load-Use冒险)
    
    rect rgb(200, 230, 200)
        Note over IF: Cycle 1
        IF->>ID: LW $2,0($1)
    end
    
    rect rgb(200, 230, 200)
        Note over IF: Cycle 2
        IF->>ID: ADD $3,$2,$4
        ID->>EX: LW进入EX
    end
    
    rect rgb(255, 200, 200)
        Note over IF: Cycle 3 - 冒险检测
        ID->>HDU: ADD需要$2
        EX->>HDU: LW目标是$2, mem_read=1
        HDU-->>IF: stall_if=1 (PC保持)
        HDU-->>ID: stall_id=1 (IF/ID保持)
        HDU-->>EX: flush_id_ex=1 (插入气泡)
        EX->>MEM: LW访问内存
    end
    
    rect rgb(200, 200, 255)
        Note over IF: Cycle 4 - 气泡
        Note over EX: NOP (气泡)
        MEM->>WB: LW数据写回$2
    end
    
    rect rgb(200, 230, 200)
        Note over IF: Cycle 5 - 恢复
        ID->>EX: ADD进入EX
        Note over EX: 从MEM/WB前推$2
    end
```

---

## 5. 分支预测与恢复 (Sequence Diagram)

```mermaid
sequenceDiagram
    participant IF as IF阶段
    participant ID as ID阶段
    participant BP as 分支预测器
    participant HDU as 冒险检测

    Note over IF,HDU: 场景: BEQ预测错误

    rect rgb(200, 230, 200)
        Note over IF: Cycle 1
        IF->>BP: 查询PC=0x100
        BP-->>IF: 预测: 不跳转
        IF->>ID: BEQ $1,$2,target
        Note over IF: PC←0x104
    end
    
    rect rgb(200, 230, 200)
        Note over IF: Cycle 2
        IF->>ID: 指令@0x104 (预测路径)
        ID->>ID: 比较$1==$2
    end
    
    rect rgb(255, 200, 200)
        Note over IF: Cycle 3 - 预测错误!
        ID->>HDU: 实际: 应该跳转!
        HDU-->>IF: flush_if_id=1
        HDU-->>IF: correct_pc=target
        Note over IF: PC←target
        ID->>BP: 更新预测器
    end
    
    rect rgb(200, 200, 255)
        Note over IF: Cycle 4 - 恢复
        IF->>ID: 指令@target (正确路径)
        Note over ID: 气泡 (被冲刷的指令)
    end
```

---

## 6. 控制信号流 (Flowchart)

```mermaid
flowchart LR
    subgraph 指令类型
        RTYPE["R-type<br>add,sub,and,or,slt"]
        ITYPE_ALU["I-type ALU<br>addi,andi,ori,slti"]
        LOAD["Load<br>lw"]
        STORE["Store<br>sw"]
        BRANCH["Branch<br>beq,bne"]
        JUMP["Jump<br>j,jal,jr"]
    end
    
    subgraph 控制信号
        REG_DST["RegDst"]
        ALU_SRC["ALUSrc"]
        MEM_TO_REG["MemToReg"]
        REG_WRITE["RegWrite"]
        MEM_READ["MemRead"]
        MEM_WRITE["MemWrite"]
        BRANCH_SIG["Branch"]
        JUMP_SIG["Jump"]
    end
    
    RTYPE -->|"1"| REG_DST
    RTYPE -->|"0"| ALU_SRC
    RTYPE -->|"0"| MEM_TO_REG
    RTYPE -->|"1"| REG_WRITE
    
    ITYPE_ALU -->|"0"| REG_DST
    ITYPE_ALU -->|"1"| ALU_SRC
    ITYPE_ALU -->|"0"| MEM_TO_REG
    ITYPE_ALU -->|"1"| REG_WRITE
    
    LOAD -->|"0"| REG_DST
    LOAD -->|"1"| ALU_SRC
    LOAD -->|"1"| MEM_TO_REG
    LOAD -->|"1"| REG_WRITE
    LOAD -->|"1"| MEM_READ
    
    STORE -->|"1"| ALU_SRC
    STORE -->|"1"| MEM_WRITE
    
    BRANCH -->|"1"| BRANCH_SIG
    
    JUMP -->|"1"| JUMP_SIG
```

---

## 7. 前推单元逻辑 (Flowchart)

```mermaid
flowchart TD
    START["检测数据冒险"]
    
    START --> CHECK_EX{"EX/MEM.RegWrite=1<br>且 EX/MEM.Rd≠0<br>且 EX/MEM.Rd=ID/EX.Rs?"}
    
    CHECK_EX -->|"是"| FWD_A_MEM["ForwardA = 10<br>(从EX/MEM前推)"]
    CHECK_EX -->|"否"| CHECK_MEM_A{"MEM/WB.RegWrite=1<br>且 MEM/WB.Rd≠0<br>且 MEM/WB.Rd=ID/EX.Rs?"}
    
    CHECK_MEM_A -->|"是"| FWD_A_WB["ForwardA = 01<br>(从MEM/WB前推)"]
    CHECK_MEM_A -->|"否"| FWD_A_NONE["ForwardA = 00<br>(无前推)"]
    
    START --> CHECK_EX_B{"EX/MEM.RegWrite=1<br>且 EX/MEM.Rd≠0<br>且 EX/MEM.Rd=ID/EX.Rt?"}
    
    CHECK_EX_B -->|"是"| FWD_B_MEM["ForwardB = 10<br>(从EX/MEM前推)"]
    CHECK_EX_B -->|"否"| CHECK_MEM_B{"MEM/WB.RegWrite=1<br>且 MEM/WB.Rd≠0<br>且 MEM/WB.Rd=ID/EX.Rt?"}
    
    CHECK_MEM_B -->|"是"| FWD_B_WB["ForwardB = 01<br>(从MEM/WB前推)"]
    CHECK_MEM_B -->|"否"| FWD_B_NONE["ForwardB = 00<br>(无前推)"]
```

---

## 8. CPU复位与启动时序 (Timeline)

```mermaid
timeline
    title CPU复位与启动时序

    section 复位有效期间 (rst_n = 0)
        CPU状态强制清零 : PC寄存器清零为0x00000000
                        : 所有流水线寄存器清零
                        : 控制信号全部无效
                        : CPU不执行任何操作

    section 复位撤销时刻 (rst_n 0→1)
        PC更新准备 : 在下一个时钟上升沿
                   : PC保持复位值0x00000000
                   : 流水线开始工作

    section 复位后第1个周期
        取指开始 : IF阶段读取PC=0x00的指令
                 : 指令存储器输出第一条指令
                 : PC+4计算得到0x00000004

    section 复位后第2个周期
        流水线填充 : 第1条指令进入ID阶段
                   : IF阶段取第2条指令
                   : 开始指令译码

    section 复位后第5个周期
        流水线满载 : 5条指令同时在流水线中
                   : 第1条指令完成写回
                   : CPU进入稳态运行
```

---

## 9. 模块层次结构

```mermaid
flowchart TB
    TOP["mips_cpu_top<br>顶层模块"]
    
    TOP --> IF_STAGE["if_stage<br>取指阶段"]
    TOP --> IFID["if_id_reg<br>IF/ID寄存器"]
    TOP --> ID_STAGE["id_stage<br>译码阶段"]
    TOP --> IDEX["id_ex_reg<br>ID/EX寄存器"]
    TOP --> EX_STAGE["ex_stage<br>执行阶段"]
    TOP --> EXMEM["ex_mem_reg<br>EX/MEM寄存器"]
    TOP --> MEM_STAGE["mem_stage<br>访存阶段"]
    TOP --> MEMWB["mem_wb_reg<br>MEM/WB寄存器"]
    TOP --> WB_STAGE["wb_stage<br>写回阶段"]
    TOP --> FWD["forwarding_unit<br>前推单元"]
    TOP --> HDU["hazard_detection_unit<br>冒险检测单元"]
    TOP --> BP["branch_predictor<br>分支预测器"]
    
    IF_STAGE --> IMEM["instruction_memory<br>指令存储器"]
    
    ID_STAGE --> RF["register_file<br>寄存器堆"]
    ID_STAGE --> CTRL["control_unit<br>控制单元"]
    
    EX_STAGE --> ALU["alu<br>算术逻辑单元"]
    EX_STAGE --> ALU_CTRL["alu_control<br>ALU控制"]
    EX_STAGE --> MULDIV["mult_div_unit<br>乘除法单元"]
    
    MEM_STAGE --> DMEM["data_memory<br>数据存储器"]
```

---

## 10. 已知问题

### ⚠️ 分支数据冒险 (高优先级)

```mermaid
flowchart LR
    subgraph 问题描述
        A["ADD $1, $2, $3"] --> B["BEQ $1, $4, target"]
        B -.->|"$1数据未就绪!"| C["分支比较错误"]
    end
    
    subgraph 当前解决方案
        D["插入3个NOP"] --> E["等待数据写回"]
    end
    
    subgraph 正确解决方案
        F["方案1: 分支操作数前推"]
        G["方案2: 分支冒险检测+停顿"]
    end
```

详见 [TODO.md](TODO.md) 中的问题记录。

---

## 查看方式

1. **VS Code**: 安装 "Markdown Preview Mermaid Support" 扩展
2. **GitHub**: 直接在仓库中查看，GitHub原生支持Mermaid
3. **在线工具**: https://mermaid.live/

