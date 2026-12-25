derive_pll_clocks
derive_clock_uncertainty
set_clock_groups -asynchronous \
 -group [get_clocks bridge_spiclk] -group [get_clocks clk_74a] -group [get_clocks clk_74b] \
 -group [get_clocks {*sys_pll|*divclk}] \
 -group [get_clocks {*aud_pll|*divclk}]
set_false_path -to [get_ports {dram_clk}]
