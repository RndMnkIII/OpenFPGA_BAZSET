derive_pll_clocks
derive_clock_uncertainty

# SDRAM I/O (AS4C32M16 class: tAC 6.0, tOH 2.5, tIS 1.5, tIH 0.8 ns; 0.5 ns board). Without these the pins are unchecked.
create_generated_clock -name dram_clk_pin -source [get_pins -compatibility_mode {*sys_pll|general[3]*|divclk}] [get_ports {dram_clk}]
set_input_delay  -clock dram_clk_pin -max 6.5 [get_ports {dram_dq[*]}]
set_input_delay  -clock dram_clk_pin -min 2.5 [get_ports {dram_dq[*]}]
set sdram_out [get_ports {dram_a[*] dram_ba[*] dram_dq[*] dram_dqm[*] dram_ras_n dram_cas_n dram_we_n}]
set_output_delay -clock dram_clk_pin -max 2.0 $sdram_out
set_output_delay -clock dram_clk_pin -min -0.8 $sdram_out
# SDRAM clock is +90 deg: read data is captured by the next clk_sys edge (default analysis, no multicycle)
set_clock_groups -asynchronous \
 -group [get_clocks bridge_spiclk] -group [get_clocks clk_74a] -group [get_clocks clk_74b] \
 -group [get_clocks {*sys_pll|*divclk dram_clk_pin}] \
 -group [get_clocks {*aud_pll|*divclk}]

# game_var: written only by the ROM loader while the board is held in reset (static config)
set_false_path -from [get_registers {*core_top:ic|game_var[*]}]

# game config bytes: ROM loader only, board held in reset (static)
set_false_path -from [get_registers {*core_top:ic|game_cfg[*][*] *core_top:ic|game_flags[*] *core_top:ic|game_flags2[*] *core_top:ic|core_byte[*]}]
