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

## 拨码开关 (右下角白色DIP开关，根据丝印标注)
## SW7=U3, SW6=U2, SW5=V2, SW4=V5, SW3=V4, SW2=R3, SW1=T3, SW0=T5
set_property PACKAGE_PIN T5 [get_ports {sw[0]}]
set_property PACKAGE_PIN T3 [get_ports {sw[1]}]
set_property PACKAGE_PIN R3 [get_ports {sw[2]}]
set_property PACKAGE_PIN V4 [get_ports {sw[3]}]
set_property PACKAGE_PIN V5 [get_ports {sw[4]}]
set_property PACKAGE_PIN V2 [get_ports {sw[5]}]
set_property PACKAGE_PIN U2 [get_ports {sw[6]}]
set_property PACKAGE_PIN U3 [get_ports {sw[7]}]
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

## 七段数码管段选 (分两组，根据丝印)
## 左边4位段选 seg0: CA0(B4), CB0(A4), CC0(A3), CD0(B1), CE0(A1), CF0(B3), CG0(B2), DP0(D5)
set_property PACKAGE_PIN B4 [get_ports {seg0[0]}]
set_property PACKAGE_PIN A4 [get_ports {seg0[1]}]
set_property PACKAGE_PIN A3 [get_ports {seg0[2]}]
set_property PACKAGE_PIN B1 [get_ports {seg0[3]}]
set_property PACKAGE_PIN A1 [get_ports {seg0[4]}]
set_property PACKAGE_PIN B3 [get_ports {seg0[5]}]
set_property PACKAGE_PIN B2 [get_ports {seg0[6]}]
set_property PACKAGE_PIN D5 [get_ports {seg0[7]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg0[*]}]

## 右边4位段选 seg1: CA1(D4), CB1(E3), CC1(D3), CD1(F4), CE1(F3), CF1(E2), CG1(D2), DP1(H2)
set_property PACKAGE_PIN D4 [get_ports {seg1[0]}]
set_property PACKAGE_PIN E3 [get_ports {seg1[1]}]
set_property PACKAGE_PIN D3 [get_ports {seg1[2]}]
set_property PACKAGE_PIN F4 [get_ports {seg1[3]}]
set_property PACKAGE_PIN F3 [get_ports {seg1[4]}]
set_property PACKAGE_PIN E2 [get_ports {seg1[5]}]
set_property PACKAGE_PIN D2 [get_ports {seg1[6]}]
set_property PACKAGE_PIN H2 [get_ports {seg1[7]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg1[*]}]

## 数码管位选 (8位数码管，根据丝印 BIT1-BIT8 / DK1-DK8)
## 左边4个: BIT1(G2), BIT2(C2), BIT3(C1), BIT4(H1)
## 右边4个: BIT5(G1), BIT6(F1), BIT7(E1), BIT8(G6)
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
