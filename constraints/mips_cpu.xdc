##==============================================================================
## MIPS CPU XDC Constraints
## 目标平台: Xilinx Artix-7 FPGA (xc7a35tcsg324-1)
## 开发板: Digilent Basys3 或类似开发板
##==============================================================================

##------------------------------------------------------------------------------
## 时钟约束
##------------------------------------------------------------------------------
## 100MHz 板载时钟 (Basys3)
set_property -dict { PACKAGE_PIN W5   IOSTANDARD LVCMOS33 } [get_ports clk]
create_clock -add -name sys_clk_pin -period 10.00 -waveform {0 5} [get_ports clk]

## 如果使用50MHz时钟
# create_clock -add -name sys_clk_pin -period 20.00 -waveform {0 10} [get_ports clk]

##------------------------------------------------------------------------------
## 复位信号 (使用按钮)
##------------------------------------------------------------------------------
## 中心按钮作为复位 (低有效)
set_property -dict { PACKAGE_PIN U18  IOSTANDARD LVCMOS33 } [get_ports rst_n]

##------------------------------------------------------------------------------
## 调试LED输出
##------------------------------------------------------------------------------
## LED[0-3] 显示PC低4位
set_property -dict { PACKAGE_PIN U16  IOSTANDARD LVCMOS33 } [get_ports {debug_pc[0]}]
set_property -dict { PACKAGE_PIN E19  IOSTANDARD LVCMOS33 } [get_ports {debug_pc[1]}]
set_property -dict { PACKAGE_PIN U19  IOSTANDARD LVCMOS33 } [get_ports {debug_pc[2]}]
set_property -dict { PACKAGE_PIN V19  IOSTANDARD LVCMOS33 } [get_ports {debug_pc[3]}]

## LED[4-7] 显示指令低4位
set_property -dict { PACKAGE_PIN W18  IOSTANDARD LVCMOS33 } [get_ports {debug_inst[0]}]
set_property -dict { PACKAGE_PIN U15  IOSTANDARD LVCMOS33 } [get_ports {debug_inst[1]}]
set_property -dict { PACKAGE_PIN U14  IOSTANDARD LVCMOS33 } [get_ports {debug_inst[2]}]
set_property -dict { PACKAGE_PIN V14  IOSTANDARD LVCMOS33 } [get_ports {debug_inst[3]}]

##------------------------------------------------------------------------------
## 七段数码管 (可选，用于显示寄存器值)
##------------------------------------------------------------------------------
## 段选信号
# set_property -dict { PACKAGE_PIN W7   IOSTANDARD LVCMOS33 } [get_ports {seg[0]}]
# set_property -dict { PACKAGE_PIN W6   IOSTANDARD LVCMOS33 } [get_ports {seg[1]}]
# set_property -dict { PACKAGE_PIN U8   IOSTANDARD LVCMOS33 } [get_ports {seg[2]}]
# set_property -dict { PACKAGE_PIN V8   IOSTANDARD LVCMOS33 } [get_ports {seg[3]}]
# set_property -dict { PACKAGE_PIN U5   IOSTANDARD LVCMOS33 } [get_ports {seg[4]}]
# set_property -dict { PACKAGE_PIN V5   IOSTANDARD LVCMOS33 } [get_ports {seg[5]}]
# set_property -dict { PACKAGE_PIN U7   IOSTANDARD LVCMOS33 } [get_ports {seg[6]}]

## 位选信号
# set_property -dict { PACKAGE_PIN U2   IOSTANDARD LVCMOS33 } [get_ports {an[0]}]
# set_property -dict { PACKAGE_PIN U4   IOSTANDARD LVCMOS33 } [get_ports {an[1]}]
# set_property -dict { PACKAGE_PIN V4   IOSTANDARD LVCMOS33 } [get_ports {an[2]}]
# set_property -dict { PACKAGE_PIN W4   IOSTANDARD LVCMOS33 } [get_ports {an[3]}]


##------------------------------------------------------------------------------
## 时序约束
##------------------------------------------------------------------------------
## 设置输入延迟
set_input_delay -clock [get_clocks sys_clk_pin] -min 0.5 [get_ports rst_n]
set_input_delay -clock [get_clocks sys_clk_pin] -max 2.0 [get_ports rst_n]

## 设置输出延迟
set_output_delay -clock [get_clocks sys_clk_pin] -min 0.5 [get_ports debug_pc[*]]
set_output_delay -clock [get_clocks sys_clk_pin] -max 2.0 [get_ports debug_pc[*]]
set_output_delay -clock [get_clocks sys_clk_pin] -min 0.5 [get_ports debug_inst[*]]
set_output_delay -clock [get_clocks sys_clk_pin] -max 2.0 [get_ports debug_inst[*]]

##------------------------------------------------------------------------------
## 配置约束
##------------------------------------------------------------------------------
set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]

##------------------------------------------------------------------------------
## Bitstream配置
##------------------------------------------------------------------------------
set_property BITSTREAM.GENERAL.COMPRESS TRUE [current_design]
set_property BITSTREAM.CONFIG.CONFIGRATE 33 [current_design]

##------------------------------------------------------------------------------
## 综合策略
##------------------------------------------------------------------------------
## 使用Block RAM实现存储器
set_property RAM_STYLE BLOCK [get_cells -hierarchical -filter {NAME =~ *u_imem/mem*}]
set_property RAM_STYLE BLOCK [get_cells -hierarchical -filter {NAME =~ *u_dmem/mem*}]

##------------------------------------------------------------------------------
## 时序例外 (如果需要)
##------------------------------------------------------------------------------
## 异步复位路径
set_false_path -from [get_ports rst_n]

## 调试输出路径 (非关键路径)
# set_false_path -to [get_ports debug_*]
