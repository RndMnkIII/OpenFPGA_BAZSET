derive_pll_clocks
derive_clock_uncertainty
set_clock_groups -asynchronous \
 -group [get_clocks bridge_spiclk] -group [get_clocks clk_74a] -group [get_clocks clk_74b] \
 -group [get_clocks {*sys_pll|*divclk}] \
 -group [get_clocks {*aud_pll|*divclk}]
set_false_path -to [get_ports {dram_clk}]
# SDRAM pins (clock forwarded inverted): without these the interface is not analysed at all
create_generated_clock -name dram_ext -invert -source [get_pins {ic|sys_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk}] [get_ports {dram_clk}]
set_output_delay -clock dram_ext -max  1.5 [get_ports {dram_a[*] dram_ba[*] dram_dqm[*] dram_ras_n dram_cas_n dram_we_n dram_dq[*]}]
set_output_delay -clock dram_ext -min -0.8 [get_ports {dram_a[*] dram_ba[*] dram_dqm[*] dram_ras_n dram_cas_n dram_we_n dram_dq[*]}]
set_input_delay  -clock dram_ext -max  6.0 [get_ports {dram_dq[*]}]
set_input_delay  -clock dram_ext -min  2.5 [get_ports {dram_dq[*]}]

# game config comes from the ROM header: it only changes while the board is held in reset
set_false_path -from [get_registers {*core_top:ic|game_var[*] *core_top:ic|core_byte[*] *core_top:ic|game_flags[*] *core_top:ic|game_flags2[*]}]

set t80 [remove_from_collection [get_registers {*t80sv_core:u0|*}] [get_registers {*t80sv_core:u0|*NMI* *t80sv_core:u0|*RST75* *t80sv_core:u0|*TRAP*}]]
set_multicycle_path -setup -end -from $t80 -to $t80 2
set_multicycle_path -hold -end -from $t80 -to $t80 1
