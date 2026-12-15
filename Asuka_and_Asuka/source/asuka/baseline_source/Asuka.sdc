# ============================================================================
# BonzeAdventure.sdc - Timing constraints (skeleton)
# ============================================================================

# NOTE: there is deliberately NO create_clock on CLK_50M here.
#
# The top-level entity is sys_top (the MiSTer framework), not emu, so
# CLK_50M is an internal port of emu and NOT a top-level pin --
# `[get_ports {CLK_50M}]` therefore matches nothing. A create_clock whose
# collection is empty can abort SDC processing, and an SDC that fails to
# read leaves the design effectively unconstrained (Quartus then reports
# timing as met simply because nothing was analysed). meathax's Sega
# System 32 core documents hitting exactly this class of failure --
# constraints referencing objects that don't exist "silently disabled
# timing-driven synthesis".
#
# sys/ already constrains the real board clocks, and derive_pll_clocks
# picks up everything downstream of the PLL. Neither of the working
# reference cores checked (meathax/s32, meathax/mrdo) creates a clock
# here either.

derive_pll_clocks
derive_clock_uncertainty

# Cross-domain paths between the 8MHz/4MHz clock-enabled logic and clk_sys
# are handled via single clock-enables, not separate clocks, so no extra
# false-path/multicycle constraints are required for those. Add explicit
# set_false_path / set_multicycle_path constraints here once real CPU
# cores and the SDRAM controller are dropped in, based on their actual
# timing requirements.

# ---- FX68K recommended multicycle constraints (from rtl/fx68k/fx68k.txt) --
# Microcode/nanocode ROM access is one of FX68K's slowest paths but its
# output isn't needed the next cycle; wildcarded here since the exact
# hierarchical instance path depends on the synthesis tool's naming
# (emu > rbisland_top > cpu > fx68k_inst). Verify the resolved keeper
# names in Quartus's Timing Analyzer and tighten the wildcards if needed.
set_multicycle_path -start -setup -from [get_keepers {*fx68k_inst*Ir[*]}] -to [get_keepers {*fx68k_inst*microAddr[*]}] 2
set_multicycle_path -start -hold  -from [get_keepers {*fx68k_inst*Ir[*]}] -to [get_keepers {*fx68k_inst*microAddr[*]}] 1
set_multicycle_path -start -setup -from [get_keepers {*fx68k_inst*Ir[*]}] -to [get_keepers {*fx68k_inst*nanoAddr[*]}] 2
set_multicycle_path -start -hold  -from [get_keepers {*fx68k_inst*Ir[*]}] -to [get_keepers {*fx68k_inst*nanoAddr[*]}] 1

# ---- SDRAM external I/O timing ---------------------------------------------
# The SDRAM pin clock is clk_sys inverted by altddio_out. Model the memory's
# CL2 interface explicitly so pin-to-IOE capture and FPGA-to-memory output
# timing are visible to TimeQuest instead of appearing as unconstrained I/O.
# MT48LC16M16A2 -7-class conservative timing used by the Seta reference:
# tAC=6.0ns, tOH=2.7ns, tDS=1.5ns, tDH=0.8ns plus board allowance.
set sdram_tAC 6.0
set sdram_tOH 2.7
set sdram_tDS 1.5
set sdram_tDH 0.8
set sdram_board 0.5
set sdram_board_min 0.1

create_generated_clock -name sdram_clk_pin \
    -source [get_pins -compatibility_mode {emu|pll|pll_inst|altera_pll_i|general[0].gpll~PLL_OUTPUT_COUNTER|divclk}] \
    -invert [get_ports {SDRAM_CLK}]

set_input_delay -clock sdram_clk_pin -max [expr {$sdram_tAC + $sdram_board}] [get_ports {SDRAM_DQ[*]}]
set_input_delay -clock sdram_clk_pin -min [expr {$sdram_tOH + $sdram_board_min}] [get_ports {SDRAM_DQ[*]}]

# dq_in is the sole unconditional SDRAM pin capture register.
# Its two-edge capture is audited against the controller state machine.
set sdram_dq_regs [get_registers {*sdram:sdram|dq_in[*]}]
set_multicycle_path -setup 2 -from [get_clocks {sdram_clk_pin}] -to $sdram_dq_regs
set_multicycle_path -hold  1 -from [get_clocks {sdram_clk_pin}] -to $sdram_dq_regs

# The memory samples address/command/data on its SDRAM_CLK edge.
set sdram_outs [get_ports {SDRAM_A[*] SDRAM_BA[*] SDRAM_DQ[*] SDRAM_DQML SDRAM_DQMH SDRAM_nRAS SDRAM_nCAS SDRAM_nWE SDRAM_nCS SDRAM_CKE}]
set_output_delay -clock sdram_clk_pin -max [expr {$sdram_tDS + $sdram_board}] $sdram_outs
set_output_delay -clock sdram_clk_pin -min [expr {-$sdram_tDH + $sdram_board_min}] $sdram_outs
