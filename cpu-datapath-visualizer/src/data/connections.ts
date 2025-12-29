// 连接定义 - CPU数据通路连线
// 学号: 2023212167 | 姓名: 莫仁鹰

import type { Connection } from '../types/cpu';

export const CONNECTIONS: Omit<Connection, 'path'>[] = [
  // ========== IF Stage 数据流 ==========
  { 
    id: 'pc-to-imem', 
    from: { componentId: 'pc', port: 'out' }, 
    to: { componentId: 'imem', port: 'addr' },
    type: 'data', 
    signalName: 'PC', 
    bitWidth: 32,
    description: '将当前PC值送入指令存储器作为取指地址，用于获取下一条要执行的指令'
  },
  { 
    id: 'pc-to-adder', 
    from: { componentId: 'pc', port: 'out' }, 
    to: { componentId: 'pc-adder', port: 'in' },
    type: 'data', 
    signalName: 'PC', 
    bitWidth: 32,
    description: '将当前PC值送入加法器，计算顺序执行时的下一条指令地址(PC+4)'
  },
  { 
    id: 'adder-to-mux', 
    from: { componentId: 'pc-adder', port: 'out' }, 
    to: { componentId: 'pc-mux', port: 'pc4' },
    type: 'data', 
    signalName: 'PC+4', 
    bitWidth: 32,
    description: 'PC+4作为顺序执行的下一PC候选值，送入PC选择器'
  },
  { 
    id: 'mux-to-pc', 
    from: { componentId: 'pc-mux', port: 'out' }, 
    to: { componentId: 'pc', port: 'in' },
    type: 'data', 
    signalName: 'NextPC', 
    bitWidth: 32,
    description: '选择后的下一PC值，可能是PC+4(顺序)、分支目标或跳转目标'
  },
  { 
    id: 'pc-to-predictor', 
    from: { componentId: 'pc', port: 'out' }, 
    to: { componentId: 'branch-predictor', port: 'pc' },
    type: 'data', 
    signalName: 'PC', 
    bitWidth: 32,
    description: '将PC送入分支预测器，用于查询BHT预测分支是否跳转'
  },
  { 
    id: 'imem-to-ifid', 
    from: { componentId: 'imem', port: 'out' }, 
    to: { componentId: 'if-id-reg', port: 'instr' },
    type: 'data', 
    signalName: 'Instruction', 
    bitWidth: 32,
    description: '从指令存储器取出的32位MIPS指令，送入IF/ID流水线寄存器'
  },
  { 
    id: 'adder-to-ifid', 
    from: { componentId: 'pc-adder', port: 'out' }, 
    to: { componentId: 'if-id-reg', port: 'pc4' },
    type: 'data', 
    signalName: 'PC+4', 
    bitWidth: 32,
    description: 'PC+4保存到IF/ID寄存器，用于后续分支地址计算和链接指令'
  },

  // ========== ID Stage 数据流 ==========
  { 
    id: 'ifid-to-control', 
    from: { componentId: 'if-id-reg', port: 'opcode' }, 
    to: { componentId: 'control-unit', port: 'opcode' },
    type: 'data', 
    signalName: 'Opcode', 
    bitWidth: 6,
    description: '指令的操作码字段[31:26]送入控制单元，用于生成各种控制信号'
  },
  { 
    id: 'ifid-to-regfile-rs', 
    from: { componentId: 'if-id-reg', port: 'rs' }, 
    to: { componentId: 'register-file', port: 'rs' },
    type: 'data', 
    signalName: 'rs', 
    bitWidth: 5,
    description: '源寄存器1地址[25:21]，用于读取第一个操作数'
  },
  { 
    id: 'ifid-to-regfile-rt', 
    from: { componentId: 'if-id-reg', port: 'rt' }, 
    to: { componentId: 'register-file', port: 'rt' },
    type: 'data', 
    signalName: 'rt', 
    bitWidth: 5,
    description: '源寄存器2地址[20:16]，用于读取第二个操作数或作为I型指令目标'
  },
  { 
    id: 'ifid-to-signext', 
    from: { componentId: 'if-id-reg', port: 'imm' }, 
    to: { componentId: 'sign-extend', port: 'in' },
    type: 'data', 
    signalName: 'imm16', 
    bitWidth: 16,
    description: '16位立即数[15:0]送入符号扩展单元，扩展为32位用于ALU运算'
  },
  { 
    id: 'regfile-to-comp1', 
    from: { componentId: 'register-file', port: 'data1' }, 
    to: { componentId: 'branch-comp', port: 'a' },
    type: 'data', 
    signalName: 'ReadData1', 
    bitWidth: 32,
    description: 'rs寄存器的值送入分支比较器，用于判断分支条件(如BEQ的相等比较)'
  },
  { 
    id: 'regfile-to-comp2', 
    from: { componentId: 'register-file', port: 'data2' }, 
    to: { componentId: 'branch-comp', port: 'b' },
    type: 'data', 
    signalName: 'ReadData2', 
    bitWidth: 32,
    description: 'rt寄存器的值送入分支比较器，与rs比较判断分支条件'
  },
  { 
    id: 'signext-to-branchadd', 
    from: { componentId: 'sign-extend', port: 'out' }, 
    to: { componentId: 'branch-adder', port: 'offset' },
    type: 'data', 
    signalName: 'SignExtImm', 
    bitWidth: 32,
    description: '符号扩展后的偏移量(左移2位后)用于计算分支目标地址'
  },
  { 
    id: 'ifid-pc4-to-branchadd', 
    from: { componentId: 'if-id-reg', port: 'pc4' }, 
    to: { componentId: 'branch-adder', port: 'pc4' },
    type: 'data', 
    signalName: 'PC+4', 
    bitWidth: 32,
    description: 'PC+4作为分支地址计算的基址，分支目标 = PC+4 + offset<<2'
  },
  { 
    id: 'branchadd-to-pcmux', 
    from: { componentId: 'branch-adder', port: 'out' }, 
    to: { componentId: 'pc-mux', port: 'branch' },
    type: 'data', 
    signalName: 'BranchTarget', 
    bitWidth: 32,
    description: '计算得到的分支目标地址，当分支条件成立时选择此地址'
  },
  { 
    id: 'regfile-to-idex1', 
    from: { componentId: 'register-file', port: 'data1' }, 
    to: { componentId: 'id-ex-reg', port: 'data1' },
    type: 'data', 
    signalName: 'ReadData1', 
    bitWidth: 32,
    description: 'rs寄存器值传递到ID/EX寄存器，供EX阶段ALU使用'
  },
  { 
    id: 'regfile-to-idex2', 
    from: { componentId: 'register-file', port: 'data2' }, 
    to: { componentId: 'id-ex-reg', port: 'data2' },
    type: 'data', 
    signalName: 'ReadData2', 
    bitWidth: 32,
    description: 'rt寄存器值传递到ID/EX寄存器，供EX阶段ALU或SW指令使用'
  },
  { 
    id: 'signext-to-idex', 
    from: { componentId: 'sign-extend', port: 'out' }, 
    to: { componentId: 'id-ex-reg', port: 'imm' },
    type: 'data', 
    signalName: 'SignExtImm', 
    bitWidth: 32,
    description: '符号扩展后的立即数传递到ID/EX寄存器，供I型指令使用'
  },

  // ========== EX Stage 数据流 ==========
  { 
    id: 'idex-to-fwdmuxa', 
    from: { componentId: 'id-ex-reg', port: 'data1' }, 
    to: { componentId: 'fwd-mux-a', port: 'reg' },
    type: 'data', 
    signalName: 'ReadData1', 
    bitWidth: 32,
    description: 'rs寄存器原始值作为前推MUX的默认输入(ForwardA=00时选择)'
  },
  { 
    id: 'idex-to-fwdmuxb', 
    from: { componentId: 'id-ex-reg', port: 'data2' }, 
    to: { componentId: 'fwd-mux-b', port: 'reg' },
    type: 'data', 
    signalName: 'ReadData2', 
    bitWidth: 32,
    description: 'rt寄存器原始值作为前推MUX的默认输入(ForwardB=00时选择)'
  },
  { 
    id: 'fwdmuxa-to-alu', 
    from: { componentId: 'fwd-mux-a', port: 'out' }, 
    to: { componentId: 'alu', port: 'a' },
    type: 'data', 
    signalName: 'ALU_A', 
    bitWidth: 32,
    description: '经过前推选择后的ALU第一操作数，可能来自寄存器或前推数据'
  },
  { 
    id: 'fwdmuxb-to-alusrc', 
    from: { componentId: 'fwd-mux-b', port: 'out' }, 
    to: { componentId: 'alu-src-mux', port: 'reg' },
    type: 'data', 
    signalName: 'FwdB', 
    bitWidth: 32,
    description: '经过前推选择后的数据，送入ALU源选择器作为寄存器值输入'
  },
  { 
    id: 'idex-imm-to-alusrc', 
    from: { componentId: 'id-ex-reg', port: 'imm' }, 
    to: { componentId: 'alu-src-mux', port: 'imm' },
    type: 'data', 
    signalName: 'SignExtImm', 
    bitWidth: 32,
    description: '符号扩展后的立即数作为ALU源选择器的另一输入(I型指令使用)'
  },
  { 
    id: 'alusrc-to-alu', 
    from: { componentId: 'alu-src-mux', port: 'out' }, 
    to: { componentId: 'alu', port: 'b' },
    type: 'data', 
    signalName: 'ALU_B', 
    bitWidth: 32,
    description: 'ALU第二操作数，R型指令选择寄存器值，I型指令选择立即数'
  },
  { 
    id: 'idex-rt-to-regdst', 
    from: { componentId: 'id-ex-reg', port: 'rt' }, 
    to: { componentId: 'reg-dst-mux', port: 'rt' },
    type: 'data', 
    signalName: 'rt', 
    bitWidth: 5,
    description: 'rt字段[20:16]作为I型指令的目标寄存器地址候选'
  },
  { 
    id: 'idex-rd-to-regdst', 
    from: { componentId: 'id-ex-reg', port: 'rd' }, 
    to: { componentId: 'reg-dst-mux', port: 'rd' },
    type: 'data', 
    signalName: 'rd', 
    bitWidth: 5,
    description: 'rd字段[15:11]作为R型指令的目标寄存器地址候选'
  },
  { 
    id: 'alu-to-exmem', 
    from: { componentId: 'alu', port: 'result' }, 
    to: { componentId: 'ex-mem-reg', port: 'alu' },
    type: 'data', 
    signalName: 'ALUResult', 
    bitWidth: 32,
    description: 'ALU运算结果传递到EX/MEM寄存器，用于写回或作为内存地址'
  },
  { 
    id: 'fwdmuxb-to-exmem', 
    from: { componentId: 'fwd-mux-b', port: 'out' }, 
    to: { componentId: 'ex-mem-reg', port: 'data' },
    type: 'data', 
    signalName: 'WriteData', 
    bitWidth: 32,
    description: 'SW指令要写入内存的数据(rt寄存器值)传递到EX/MEM寄存器'
  },
  { 
    id: 'regdst-to-exmem', 
    from: { componentId: 'reg-dst-mux', port: 'out' }, 
    to: { componentId: 'ex-mem-reg', port: 'rd' },
    type: 'data', 
    signalName: 'WriteReg', 
    bitWidth: 5,
    description: '选择后的目标寄存器地址传递到EX/MEM寄存器，用于WB阶段写回'
  },

  // ========== MEM Stage 数据流 ==========
  { 
    id: 'exmem-to-dmem-addr', 
    from: { componentId: 'ex-mem-reg', port: 'alu' }, 
    to: { componentId: 'dmem', port: 'addr' },
    type: 'data', 
    signalName: 'Address', 
    bitWidth: 32,
    description: 'ALU计算的地址(base+offset)作为数据存储器的访问地址'
  },
  { 
    id: 'exmem-to-dmem-data', 
    from: { componentId: 'ex-mem-reg', port: 'data' }, 
    to: { componentId: 'dmem', port: 'wdata' },
    type: 'data', 
    signalName: 'WriteData', 
    bitWidth: 32,
    description: 'SW指令要存储的数据写入数据存储器'
  },
  { 
    id: 'exmem-alu-to-memwb', 
    from: { componentId: 'ex-mem-reg', port: 'alu' }, 
    to: { componentId: 'mem-wb-reg', port: 'alu' },
    type: 'data', 
    signalName: 'ALUResult', 
    bitWidth: 32,
    description: 'ALU结果传递到MEM/WB寄存器，R型和I型算术指令的写回数据'
  },
  { 
    id: 'dmem-to-memwb', 
    from: { componentId: 'dmem', port: 'rdata' }, 
    to: { componentId: 'mem-wb-reg', port: 'mem' },
    type: 'data', 
    signalName: 'MemData', 
    bitWidth: 32,
    description: 'LW指令从数据存储器读取的数据传递到MEM/WB寄存器'
  },
  { 
    id: 'exmem-rd-to-memwb', 
    from: { componentId: 'ex-mem-reg', port: 'rd' }, 
    to: { componentId: 'mem-wb-reg', port: 'rd' },
    type: 'data', 
    signalName: 'WriteReg', 
    bitWidth: 5,
    description: '目标寄存器地址传递到MEM/WB寄存器，用于WB阶段写回'
  },

  // ========== WB Stage 数据流 ==========
  { 
    id: 'memwb-alu-to-wbmux', 
    from: { componentId: 'mem-wb-reg', port: 'alu' }, 
    to: { componentId: 'wb-mux', port: 'alu' },
    type: 'data', 
    signalName: 'ALUResult', 
    bitWidth: 32,
    description: 'ALU结果作为写回选择器的输入，R型和I型算术指令选择此值'
  },
  { 
    id: 'memwb-mem-to-wbmux', 
    from: { componentId: 'mem-wb-reg', port: 'mem' }, 
    to: { componentId: 'wb-mux', port: 'mem' },
    type: 'data', 
    signalName: 'MemData', 
    bitWidth: 32,
    description: '内存读取数据作为写回选择器的输入，LW指令选择此值'
  },
  { 
    id: 'wbmux-to-regfile', 
    from: { componentId: 'wb-mux', port: 'out' }, 
    to: { componentId: 'register-file', port: 'wdata' },
    type: 'writeback', 
    signalName: 'WriteData', 
    bitWidth: 32,
    description: '选择后的写回数据送入寄存器堆，完成指令的最终结果写入'
  },
  { 
    id: 'memwb-rd-to-regfile', 
    from: { componentId: 'mem-wb-reg', port: 'rd' }, 
    to: { componentId: 'register-file', port: 'rd' },
    type: 'writeback', 
    signalName: 'WriteReg', 
    bitWidth: 5,
    description: '目标寄存器地址送入寄存器堆，指定写入哪个寄存器'
  },

  // ========== 控制信号 ==========
  { 
    id: 'ctrl-regwrite', 
    from: { componentId: 'control-unit', port: 'regwrite' }, 
    to: { componentId: 'id-ex-reg', port: 'ctrl' },
    type: 'control', 
    signalName: 'RegWrite', 
    bitWidth: 1,
    description: '寄存器写使能信号，为1时允许在WB阶段写入目标寄存器'
  },
  { 
    id: 'ctrl-alusrc', 
    from: { componentId: 'control-unit', port: 'alusrc' }, 
    to: { componentId: 'alu-src-mux', port: 'sel' },
    type: 'control', 
    signalName: 'ALUSrc', 
    bitWidth: 1,
    description: 'ALU源选择：0选择寄存器值(R型)，1选择立即数(I型)'
  },
  { 
    id: 'ctrl-regdst', 
    from: { componentId: 'control-unit', port: 'regdst' }, 
    to: { componentId: 'reg-dst-mux', port: 'sel' },
    type: 'control', 
    signalName: 'RegDst', 
    bitWidth: 1,
    description: '目标寄存器选择：0选择rt(I型)，1选择rd(R型)'
  },
  { 
    id: 'ctrl-branch', 
    from: { componentId: 'control-unit', port: 'branch' }, 
    to: { componentId: 'pc-mux', port: 'brsel' },
    type: 'control', 
    signalName: 'Branch', 
    bitWidth: 1,
    description: '分支控制信号，与比较结果配合决定是否跳转到分支目标'
  },
  { 
    id: 'ctrl-memread', 
    from: { componentId: 'control-unit', port: 'memread' }, 
    to: { componentId: 'dmem', port: 'memread' },
    type: 'control', 
    signalName: 'MemRead', 
    bitWidth: 1,
    description: '内存读使能信号，LW指令时为1，允许从数据存储器读取'
  },
  { 
    id: 'ctrl-memwrite', 
    from: { componentId: 'control-unit', port: 'memwrite' }, 
    to: { componentId: 'dmem', port: 'memwrite' },
    type: 'control', 
    signalName: 'MemWrite', 
    bitWidth: 1,
    description: '内存写使能信号，SW指令时为1，允许向数据存储器写入'
  },
  { 
    id: 'ctrl-memtoreg', 
    from: { componentId: 'control-unit', port: 'memtoreg' }, 
    to: { componentId: 'wb-mux', port: 'sel' },
    type: 'control', 
    signalName: 'MemToReg', 
    bitWidth: 1,
    description: '写回数据选择：0选择ALU结果，1选择内存数据(LW指令)'
  },

  // ========== 前推路径 ==========
  { 
    id: 'fwd-exmem-to-muxa', 
    from: { componentId: 'ex-mem-reg', port: 'alu' }, 
    to: { componentId: 'fwd-mux-a', port: 'exmem' },
    type: 'forward', 
    signalName: 'EX/MEM Forward', 
    bitWidth: 32,
    description: 'EX/MEM阶段的ALU结果前推到EX阶段，解决RAW数据冒险(1周期前推)'
  },
  { 
    id: 'fwd-exmem-to-muxb', 
    from: { componentId: 'ex-mem-reg', port: 'alu' }, 
    to: { componentId: 'fwd-mux-b', port: 'exmem' },
    type: 'forward', 
    signalName: 'EX/MEM Forward', 
    bitWidth: 32,
    description: 'EX/MEM阶段的ALU结果前推到EX阶段操作数B，解决RAW数据冒险'
  },
  { 
    id: 'fwd-memwb-to-muxa', 
    from: { componentId: 'wb-mux', port: 'out' }, 
    to: { componentId: 'fwd-mux-a', port: 'memwb' },
    type: 'forward', 
    signalName: 'MEM/WB Forward', 
    bitWidth: 32,
    description: 'MEM/WB阶段的写回数据前推到EX阶段，解决RAW数据冒险(2周期前推)'
  },
  { 
    id: 'fwd-memwb-to-muxb', 
    from: { componentId: 'wb-mux', port: 'out' }, 
    to: { componentId: 'fwd-mux-b', port: 'memwb' },
    type: 'forward', 
    signalName: 'MEM/WB Forward', 
    bitWidth: 32,
    description: 'MEM/WB阶段的写回数据前推到EX阶段操作数B，解决RAW数据冒险'
  },
  { 
    id: 'fwdunit-to-muxa', 
    from: { componentId: 'forward-unit', port: 'fwda' }, 
    to: { componentId: 'fwd-mux-a', port: 'sel' },
    type: 'control', 
    signalName: 'ForwardA', 
    bitWidth: 2,
    description: '前推选择A：00=寄存器值，10=EX/MEM前推，01=MEM/WB前推'
  },
  { 
    id: 'fwdunit-to-muxb', 
    from: { componentId: 'forward-unit', port: 'fwdb' }, 
    to: { componentId: 'fwd-mux-b', port: 'sel' },
    type: 'control', 
    signalName: 'ForwardB', 
    bitWidth: 2,
    description: '前推选择B：00=寄存器值，10=EX/MEM前推，01=MEM/WB前推'
  },

  // ========== 冒险检测 ==========
  { 
    id: 'hazard-stall-pc', 
    from: { componentId: 'hazard-unit', port: 'stall' }, 
    to: { componentId: 'pc', port: 'stall' },
    type: 'control', 
    signalName: 'Stall', 
    bitWidth: 1,
    description: 'PC停顿信号，Load-Use冒险时为1，阻止PC更新以插入气泡'
  },
  { 
    id: 'hazard-stall-ifid', 
    from: { componentId: 'hazard-unit', port: 'stall' }, 
    to: { componentId: 'if-id-reg', port: 'stall' },
    type: 'control', 
    signalName: 'Stall', 
    bitWidth: 1,
    description: 'IF/ID停顿信号，Load-Use冒险时为1，保持IF/ID寄存器内容不变'
  },
  { 
    id: 'hazard-flush', 
    from: { componentId: 'hazard-unit', port: 'flush' }, 
    to: { componentId: 'id-ex-reg', port: 'flush' },
    type: 'control', 
    signalName: 'Flush', 
    bitWidth: 1,
    description: 'ID/EX冲刷信号，Load-Use冒险或分支预测错误时为1，插入NOP气泡'
  }
];
