# MIPS 五级流水线 CPU

> 基于 Verilog 实现的 MIPS 五级流水线处理器，支持 37 条指令，包含数据前推、Load-Use 冒险检测与分支预测。

## 架构概览

```
┌─────────┐   ┌─────────┐   ┌─────────┐   ┌─────────┐   ┌─────────┐
│   IF    │──▶│   ID    │──▶│   EX    │──▶│   MEM   │──▶│   WB    │
│ 取指令  │   │ 译码    │   │ 执行    │   │ 访存    │   │ 写回    │
└─────────┘   └─────────┘   └─────────┘   └─────────┘   └─────────┘
     │              │              │              │
     └──────────────┴──────────────┴──────────────┘
              Forwarding / Hazard Detection
```

### 设计特性

| 特性 | 说明 |
|------|------|
| **流水线** | 经典五级：IF → ID → EX → MEM → WB |
| **指令集** | 37 条 MIPS 指令（R/I/J 型） |
| **数据冒险** | 前推单元（Forwarding Unit）解决 RAW 冒险 |
| **Load-Use** | 冒险检测单元自动插入气泡 |
| **分支预测** | 静态 / 动态分支预测 |
| **乘除法** | 独立乘除法单元，支持 HI/LO 寄存器 |
| **FPGA** | 已在 Xilinx Artix-7 上综合验证 |

## 项目结构

```
.
├── rtl/                    # RTL 设计文件（22 个模块）
│   ├── mips_cpu_top.v          # CPU 顶层模块
│   ├── if_stage.v              # 取指阶段
│   ├── id_stage.v              # 译码阶段
│   ├── ex_stage.v              # 执行阶段
│   ├── mem_stage.v             # 访存阶段
│   ├── wb_stage.v              # 写回阶段
│   ├── alu.v                   # 算术逻辑单元
│   ├── alu_control.v           # ALU 控制器
│   ├── control_unit.v          # 主控制单元
│   ├── register_file.v         # 寄存器文件
│   ├── instruction_memory.v    # 指令存储器
│   ├── data_memory.v           # 数据存储器
│   ├── forwarding_unit.v       # 数据前推单元
│   ├── hazard_detection_unit.v # 冒险检测单元
│   ├── branch_predictor.v      # 分支预测器
│   ├── mult_div_unit.v         # 乘除法单元
│   ├── if_id_reg.v             # IF/ID 流水线寄存器
│   ├── id_ex_reg.v             # ID/EX 流水线寄存器
│   ├── ex_mem_reg.v            # EX/MEM 流水线寄存器
│   ├── mem_wb_reg.v            # MEM/WB 流水线寄存器
│   └── fpga_top.v              # FPGA 顶层封装
├── tb/                     # 测试文件（26 个测试）
│   ├── test_all_37_instructions.v   # 全指令测试
│   ├── test_forwarding_unit.v       # 前推测试
│   ├── test_load_use_hazard.v       # Load-Use 冒险测试
│   ├── test_branch_predictor.v      # 分支预测测试
│   ├── test_cpi_accurate.v          # CPI 精确测量
│   └── ...
├── docs/                   # 技术文档
│   ├── CPU_Architecture_Guide.md    # 架构详解
│   └── Datapath_Detailed.md         # 数据通路详解
├── cpu-datapath-visualizer/ # 数据通路交互可视化工具（Vue3 + TS）
└── tools/                  # 辅助工具
```

## 快速开始

### 环境要求

- [Icarus Verilog](http://iverilog.icarus.com/) (iverilog)
- [GTKWave](http://gtkwave.sourceforge.net/) (查看波形)

### 编译与仿真

```bash
# 编译全指令测试
iverilog -o test.vvp -I rtl/include rtl/*.v tb/test_all_37_instructions.v

# 运行仿真
vvp test.vvp

# 查看波形
gtkwave test_all_37_instructions.vcd
```

### 运行数据通路可视化工具

```bash
cd cpu-datapath-visualizer
npm install
npm run dev
```

## 测试覆盖

| 测试类别 | 数量 | 说明 |
|---------|------|------|
| 指令测试 | 37 条 | 覆盖全部 R/I/J 型指令 |
| 冒险测试 | 5 个 | 前推、Load-Use、分支冒险 |
| 模块测试 | 10 个 | ALU、寄存器、内存、流水线寄存器 |
| 性能测试 | 4 个 | CPI 测量与对比 |
| 端到端 | 1 个 | 完整程序执行验证 |

## 数据通路可视化

项目包含一个基于 **Vue 3 + TypeScript + Pinia + Vite** 的交互式数据通路可视化工具，支持：

- 器件布局与连线自动路由
- 流水线阶段交互展示
- 冒险信息联动显示
- 信号追踪与高亮

## 技术栈

- **HDL**: Verilog
- **仿真**: Icarus Verilog / GTKWave
- **综合**: Xilinx Vivado (Artix-7)
- **可视化**: Vue 3 + TypeScript + Vite + Pinia

## 作者

**莫仁鹰** — 合肥工业大学 计算机科学与技术

系统硬件综合设计课程项目（2025-2026）
