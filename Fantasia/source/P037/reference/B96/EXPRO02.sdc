derive_pll_clocks
derive_clock_uncertainty

# core specific constraints
# OSD timing registers are written in clk_sys and sampled by the scaler's
# HDMI clock domain. The scaler owns the receiving configuration registers;
# these control CDC paths are not pixel data paths and are handled by its
# internal configuration transfer.

# ---- External SDRAM I/O timing --------------------------------------------
# B8 forwards PLL output 1 (48 MHz, 180 degrees) directly to SDRAM_CLK and
# samples DQ with related PLL output 2 (+5.208 ns), then re-registers it into
# clk_sys. Model the SDRAM device explicitly; do not hide this with false paths.
# Conservative -6-class values plus small board allowance.
set sdram_tAC 6.0
set sdram_tOH 2.5
set sdram_tDS 1.5
set sdram_tDH 0.8
set sdram_board 0.5
set sdram_board_min 0.1

create_generated_clock -name sdram_clk_pin \
    -source [get_nodes {emu|pll|pll_inst|altera_pll_i|general[1].gpll~PLL_OUTPUT_COUNTER|divclk}] \
    [get_ports {SDRAM_CLK}]

set_input_delay -clock sdram_clk_pin -max [expr {$sdram_tAC + $sdram_board}] [get_ports {SDRAM_DQ[*]}]
set_input_delay -clock sdram_clk_pin -min [expr {$sdram_tOH + $sdram_board_min}] [get_ports {SDRAM_DQ[*]}]

set sdram_outs [get_ports {SDRAM_A[*] SDRAM_BA[*] SDRAM_DQ[*] SDRAM_DQML SDRAM_DQMH SDRAM_nRAS SDRAM_nCAS SDRAM_nWE SDRAM_nCS SDRAM_CKE}]
set_output_delay -clock sdram_clk_pin -max [expr {$sdram_tDS + $sdram_board}] $sdram_outs
set_output_delay -clock sdram_clk_pin -min [expr {-$sdram_tDH + $sdram_board_min}] $sdram_outs

# Keep the real relationship among sdram_clk_pin, the +5.208 ns dq_cap clock,
# and clk_sys visible to TimeQuest. B8 is accepted only with positive setup and
# hold on the physical DQ capture path; no false- or multicycle-path waiver is
# used to manufacture timing closure.
