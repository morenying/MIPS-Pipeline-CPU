## EGO1 E-Elements Artix-7 约束文件
## 芯片: xc7a35tcsg324-1
## 根据开发板丝印标注

## 时钟 100MHz (标注: 100MHZ(P17))
set_property PACKAGE_PIN P17 [get_ports sys_clk]
set_property IOSTANDARD LVCMOS33 [get_ports sys_clk]
create_clock -period 10.000 -name sys_clk -waveform {0.000 5.000} [get_ports sys_clk]

## 复位按键 (S6/RESET 旁边)
set_property PACKAGE_PIN P15 [get_ports sys_rst_n]
set_property IOSTANDARD LVCMOS33 [get_ports sys_rst_n]

## 按键 S0-S4 (右下角竖排，根据丝印)
set_property PACKAGE_PIN R11 [get_ports {btn[0]}]
set_property PACKAGE_PIN V1 [get_ports {btn[1]}]
set_property PACKAGE_PIN U4 [get_ports {btn[2]}]
set_property PACKAGE_PIN R17 [get_ports {btn[3]}]
set_property IOSTANDARD LVCMOS33 [get_ports {btn[*]}]

## 拨码开关 SW8 (底部中间，根据丝印标注)
## SW0-P5, SW1-P4, SW2-P3, SW3-P2, SW4-R2, SW5-M4, SW6-N4, SW7-R1
set_property PACKAGE_PIN P5 [get_ports {sw[0]}]
set_property PACKAGE_PIN P4 [get_ports {sw[1]}]
set_property PACKAGE_PIN P3 [get_ports {sw[2]}]
set_property PACKAGE_PIN P2 [get_ports {sw[3]}]
set_property PACKAGE_PIN R2 [get_ports {sw[4]}]
set_property PACKAGE_PIN M4 [get_ports {sw[5]}]
set_property PACKAGE_PIN N4 [get_ports {sw[6]}]
set_property PACKAGE_PIN R1 [get_ports {sw[7]}]
set_property IOSTANDARD LVCMOS33 [get_ports {sw[*]}]

## LED D10-D16 (右下角那一排，根据丝印)
## D10-D16 引脚: 根据丝印 (K1)(H6)(H5)(J5)(K6)(L1)(M1)(K3)
set_property PACKAGE_PIN K1 [get_ports {led[0]}]
set_property PACKAGE_PIN H6 [get_ports {led[1]}]
set_property PACKAGE_PIN H5 [get_ports {led[2]}]
set_property PACKAGE_PIN J5 [get_ports {led[3]}]
set_property PACKAGE_PIN K6 [get_ports {led[4]}]
set_property PACKAGE_PIN L1 [get_ports {led[5]}]
set_property PACKAGE_PIN M1 [get_ports {led[6]}]
set_property PACKAGE_PIN K3 [get_ports {led[7]}]
set_property IOSTANDARD LVCMOS33 [get_ports {led[*]}]

## 七段数码管 (8位，顶部)
## 段选信号 (共阳极)
## 根据丝印: DK1-DK8 上方标注 (A1)(B1)(D6)(A3)(B2)(H1)等
set_property PACKAGE_PIN B4 [get_ports {seg[0]}]
set_property PACKAGE_PIN A4 [get_ports {seg[1]}]
set_property PACKAGE_PIN A3 [get_ports {seg[2]}]
set_property PACKAGE_PIN B1 [get_ports {seg[3]}]
set_property PACKAGE_PIN A1 [get_ports {seg[4]}]
set_property PACKAGE_PIN B3 [get_ports {seg[5]}]
set_property PACKAGE_PIN B2 [get_ports {seg[6]}]
set_property PACKAGE_PIN D5 [get_ports {seg[7]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg[*]}]

## 数码管位选 (8位数码管需要8个位选)
set_property PACKAGE_PIN G2 [get_ports {an[0]}]
set_property PACKAGE_PIN C2 [get_ports {an[1]}]
set_property PACKAGE_PIN C1 [get_ports {an[2]}]
set_property PACKAGE_PIN H1 [get_ports {an[3]}]
set_property PACKAGE_PIN G1 [get_ports {an[4]}]
set_property PACKAGE_PIN F1 [get_ports {an[5]}]
set_property PACKAGE_PIN E1 [get_ports {an[6]}]
set_property PACKAGE_PIN G6 [get_ports {an[7]}]
set_property IOSTANDARD LVCMOS33 [get_ports {an[*]}]

## 配置选项
set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]
set_property BITSTREAM.CONFIG.SPI_BUSWIDTH 4 [current_design]
