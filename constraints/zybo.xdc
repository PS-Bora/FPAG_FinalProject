set_property IOSTANDARD LVCMOS33 [get_ports reset_poweron]
set_property PACKAGE_PIN Y16 [get_ports reset_poweron]
set_property IOSTANDARD LVCMOS33 [get_ports clk_board]
set_property PACKAGE_PIN K17 [get_ports clk_board]
set_property IOSTANDARD LVCMOS33 [get_ports {key_io[*]}]
set_property PACKAGE_PIN V12 	[get_ports {key_io[0]}]
set_property PACKAGE_PIN W16 	[get_ports {key_io[1]}]
set_property PACKAGE_PIN J15	[get_ports {key_io[2]}]
set_property PACKAGE_PIN H15 	[get_ports {key_io[3]}]
set_property PACKAGE_PIN V13    [get_ports {key_io[4]}]
set_property PACKAGE_PIN U17	[get_ports {key_io[5]}]
set_property PACKAGE_PIN T17 	[get_ports {key_io[6]}]
set_property PACKAGE_PIN Y17	[get_ports {key_io[7]}]
set_property IOSTANDARD LVCMOS33 [get_ports {red[*]}]
set_property IOSTANDARD LVCMOS33 [get_ports {green[*]}]
set_property IOSTANDARD LVCMOS33 [get_ports {blue[*]}]
set_property IOSTANDARD LVCMOS33 [get_ports {hsync}]
set_property IOSTANDARD LVCMOS33 [get_ports {vsync}]
set_property -dict {PACKAGE_PIN V8 IOSTANDARD LVCMOS33} [get_ports {red[0]}];
set_property -dict {PACKAGE_PIN W8 IOSTANDARD LVCMOS33} [get_ports {red[1]}]; 
set_property -dict {PACKAGE_PIN U7 IOSTANDARD LVCMOS33} [get_ports {red[2]}]; 
set_property -dict {PACKAGE_PIN V7 IOSTANDARD LVCMOS33} [get_ports {red[3]}];
set_property -dict {PACKAGE_PIN Y7 IOSTANDARD LVCMOS33} [get_ports {blue[0]}]; 
set_property -dict {PACKAGE_PIN Y6 IOSTANDARD LVCMOS33} [get_ports {blue[1]}];
set_property -dict {PACKAGE_PIN V6 IOSTANDARD LVCMOS33} [get_ports {blue[2]}]; 
set_property -dict {PACKAGE_PIN W6 IOSTANDARD LVCMOS33} [get_ports {blue[3]}];
set_property -dict {PACKAGE_PIN V15 IOSTANDARD LVCMOS33} [get_ports {green[0]}]; 
set_property -dict {PACKAGE_PIN W15 IOSTANDARD LVCMOS33} [get_ports {green[1]}];
set_property -dict {PACKAGE_PIN T11 IOSTANDARD LVCMOS33} [get_ports {green[2]}]; 
set_property -dict {PACKAGE_PIN T10 IOSTANDARD LVCMOS33} [get_ports {green[3]}];
set_property -dict {PACKAGE_PIN W14 IOSTANDARD LVCMOS33} [get_ports {hsync}];
set_property -dict {PACKAGE_PIN Y14 IOSTANDARD LVCMOS33} [get_ports {vsync}];
create_clock -period 8.000 -name board_clk [get_ports clk_board]
# Keypad input pullups (from uploaded XDC)
set_property PULLUP true [get_ports {key_io[4]}]
set_property PULLUP true [get_ports {key_io[5]}]
set_property PULLUP true [get_ports {key_io[6]}]
set_property PULLUP true [get_ports {key_io[7]}]
# SSD: JD, connector signal order preserved (a,b,c,d,e,f,g,cat)
set_property -dict {PACKAGE_PIN T14 IOSTANDARD LVCMOS33} [get_ports {ssd[6]}]
set_property -dict {PACKAGE_PIN T15 IOSTANDARD LVCMOS33} [get_ports {ssd[5]}]
set_property -dict {PACKAGE_PIN P14 IOSTANDARD LVCMOS33} [get_ports {ssd[4]}]
set_property -dict {PACKAGE_PIN R14 IOSTANDARD LVCMOS33} [get_ports {ssd[3]}]
set_property -dict {PACKAGE_PIN U14 IOSTANDARD LVCMOS33} [get_ports {ssd[2]}]
set_property -dict {PACKAGE_PIN U15 IOSTANDARD LVCMOS33} [get_ports {ssd[1]}]
set_property -dict {PACKAGE_PIN V17 IOSTANDARD LVCMOS33} [get_ports {ssd[0]}]
set_property -dict {PACKAGE_PIN V18 IOSTANDARD LVCMOS33} [get_ports ssdcat]
set_property -dict {PACKAGE_PIN M14 IOSTANDARD LVCMOS33} [get_ports {led[0]}]
set_property -dict {PACKAGE_PIN M15 IOSTANDARD LVCMOS33} [get_ports {led[1]}]
set_property -dict {PACKAGE_PIN G14 IOSTANDARD LVCMOS33} [get_ports {led[2]}]
set_property -dict {PACKAGE_PIN D18 IOSTANDARD LVCMOS33} [get_ports {led[3]}]
