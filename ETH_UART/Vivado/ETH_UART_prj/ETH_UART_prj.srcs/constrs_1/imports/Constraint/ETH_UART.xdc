# 1. Khai bao tan so clock 50 MHz
# create_clock -period 20.000 -name sys_clk [get_ports CLK_50M]

set_property PACKAGE_PIN J19 [get_ports CLK_50M]
set_property IOSTANDARD LVCMOS33 [get_ports CLK_50M]

set_property PACKAGE_PIN L18 [get_ports SYS_RESET_N]
set_property IOSTANDARD LVCMOS33 [get_ports SYS_RESET_N]

#Mach tao gia
#set_property PACKAGE_PIN B15 [get_ports LED_CORE]
#set_property IOSTANDARD LVCMOS33 [get_ports LED_CORE]

#Mach artix7
set_property PACKAGE_PIN M18 [get_ports LED_CORE] 
set_property IOSTANDARD LVCMOS33 [get_ports LED_CORE]

######### ETHERNET(RGMII)
set_property PACKAGE_PIN K18 [get_ports RTL1_RGMII_RXC]
set_property IOSTANDARD LVCMOS33 [get_ports RTL1_RGMII_RXC]

set_property PACKAGE_PIN L14 [get_ports RTL1_RGMII_RXD[0]]
set_property IOSTANDARD LVCMOS33 [get_ports RTL1_RGMII_RXD[0]]

set_property PACKAGE_PIN M15 [get_ports RTL1_RGMII_RXD[1]]
set_property IOSTANDARD LVCMOS33 [get_ports RTL1_RGMII_RXD[1]]

set_property PACKAGE_PIN L16 [get_ports RTL1_RGMII_RXD[2]]
set_property IOSTANDARD LVCMOS33 [get_ports RTL1_RGMII_RXD[2]]

set_property PACKAGE_PIN M16 [get_ports RTL1_RGMII_RXD[3]]
set_property IOSTANDARD LVCMOS33 [get_ports RTL1_RGMII_RXD[3]]

set_property PACKAGE_PIN K19 [get_ports RTL1_RGMII_RXCTL]
set_property IOSTANDARD LVCMOS33 [get_ports RTL1_RGMII_RXCTL]


set_property PACKAGE_PIN K17 [get_ports RTL1_RGMII_TXC]
set_property IOSTANDARD LVCMOS33 [get_ports RTL1_RGMII_TXC]

set_property PACKAGE_PIN K16 [get_ports RTL1_RGMII_TXD[0]]
set_property IOSTANDARD LVCMOS33 [get_ports RTL1_RGMII_TXD[0]]

set_property PACKAGE_PIN L15 [get_ports RTL1_RGMII_TXD[1]]
set_property IOSTANDARD LVCMOS33 [get_ports RTL1_RGMII_TXD[1]]

set_property PACKAGE_PIN L13 [get_ports RTL1_RGMII_TXD[2]]
set_property IOSTANDARD LVCMOS33 [get_ports RTL1_RGMII_TXD[2]]

set_property PACKAGE_PIN M13 [get_ports RTL1_RGMII_TXD[3]]
set_property IOSTANDARD LVCMOS33 [get_ports RTL1_RGMII_TXD[3]]

set_property PACKAGE_PIN N20 [get_ports RTL1_RGMII_TXCTL]
set_property IOSTANDARD LVCMOS33 [get_ports RTL1_RGMII_TXCTL]

set_property PACKAGE_PIN N22 [get_ports RTL1_RGMII_RESETN]
set_property IOSTANDARD LVCMOS33 [get_ports RTL1_RGMII_RESETN]


#set_property PACKAGE_PIN C17 [get_ports RX_RS422]
set_property PACKAGE_PIN U2 [get_ports RX_RS422]
set_property IOSTANDARD LVCMOS33 [get_ports RX_RS422]

#set_property PACKAGE_PIN B13 [get_ports TX_RS422]
set_property PACKAGE_PIN V2 [get_ports TX_RS422]
set_property IOSTANDARD LVCMOS33 [get_ports TX_RS422]
