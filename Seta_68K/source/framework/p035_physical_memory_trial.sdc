# P035 DDIO FORWARDED CLOCK PHYSICAL MEMORY TRIAL -- NOT PRODUCTION, NOT HARDWARE SIGNOFF
# Source ONLY after framework/apf/apf_constraints.sdc + core constraints
# (derived PLL clocks already exist), e.g. in TimeQuest trial Tcl.
# Intended target: 96.03 MHz internal sys and SDRAM PLL output +6700 ps and read capture +1116 ps (P038 six VCO phase steps).
# This SDC never writes PLL settings. Requires actual mapped/fitted phase
# within +/-0.25 ns of -3.716 ns and capture phase +1.116 ns +/-0.075 ns and checks period and endpoint counts.
#
# Primary references:
# https://www.analogue.co/developer/docs/openfpga/external-hardware
# Pocket SDRAM Alliance AS4C32M16MSA-6BIN, SRAM AS6C2016-55BIN.
# https://www.alliancememory.com/wp-content/uploads/20180115_AllianceMemory_512M_LPSDRAM_AS4C32M16MSA-6BINTR_rev1.0_Dec2017.pdf
# https://www.alliancememory.com/wp-content/uploads/AllianceMemory_2M_LPSRAM_AS6C201620May202021_v1.1_May2021.pdf
# SDRAM datasheet AC table p16: CL3 tAC=5.5ns max, tOH=2.5ns min,
# address/command/DQM/data setup=2ns and hold=1ns, all on rising CLK.
# SRAM AC table p6: tAA/tBA=55, tOE=30, tWP=45, tDW=25, tAW/tBW=50,
# tDH/tWR=0, tOHZ=20, tBHZ=25 ns.
#
# ASSUMED NOT MEASURED PCB envelope: 0..1 ns per memory PCB trace;
# 0..2 ns round trip and relative data-minus-clock skew bounded +/-1 ns.
# Include FPGA clock/output pad routing via forwarded-clock target; never
# invent a virtual phase independent of the actual PLL.
# This is a sensitivity trial, NOT a released board timing proof.

proc seta_phys_count {label col expected} {
    set got [get_collection_size $col]
    puts "SETA_PHYS_ENDPOINT $label $got expected $expected"
    if {$got != $expected} {error "SETA_PHYS_ENDPOINT $label mismatch"}
    return $col
}

proc seta_phys_clock_id {re label} {
    set ids {}
    foreach_in_collection c [get_clocks] {
        if {[regexp $re [get_clock_info -name $c]]} {
            lappend ids $c
        }
    }
    puts "SETA_PHYS_CLOCK_MATCH $label [llength $ids]"
    if {[llength $ids] != 1} {error "SETA_PHYS_CLOCK $label ambiguous/missing"}
    return [lindex $ids 0]
}

# Derive names from current mapped/fitted clock report: anchor to exactly
# the core PLL output-counter divclk (not audio PLL or a VCO clock).
set seta_phys_sysid [seta_phys_clock_id {(^|\|)clocks\|pll\|general\[0\]\.gpll~PLL_OUTPUT_COUNTER\|divclk$} sys96]
set seta_phys_dramid [seta_phys_clock_id {(^|\|)clocks\|pll\|general\[2\]\.gpll~PLL_OUTPUT_COUNTER\|divclk$} dram96]
set seta_phys_readid [seta_phys_clock_id {(^|\|)clocks\|pll\|general\[4\]\.gpll~PLL_OUTPUT_COUNTER\|divclk$} read96]
set seta_phys_sysperiod [get_clock_info -period $seta_phys_sysid]
set seta_phys_dramperiod [get_clock_info -period $seta_phys_dramid]
set seta_phys_syswave [get_clock_info -waveform $seta_phys_sysid]
set seta_phys_dramwave [get_clock_info -waveform $seta_phys_dramid]
set seta_phys_phase [expr {[lindex $seta_phys_dramwave 0] - [lindex $seta_phys_syswave 0]}]
# Normalize modulo a period in case TimeQuest reports positive wrap.
while {$seta_phys_phase > $seta_phys_sysperiod/2.0} {
    set seta_phys_phase [expr {$seta_phys_phase - $seta_phys_sysperiod}]
}
while {$seta_phys_phase < -$seta_phys_sysperiod/2.0} {
    set seta_phys_phase [expr {$seta_phys_phase + $seta_phys_sysperiod}]
}
puts "SETA_PHYS_PLL sys=$seta_phys_sysperiod dram=$seta_phys_dramperiod relative_rising_phase=$seta_phys_phase"
if {abs($seta_phys_sysperiod-10.413)>0.05 || abs($seta_phys_dramperiod-$seta_phys_sysperiod)>0.01 || abs($seta_phys_phase+3.716)>0.25} {
    error "SETA_PHYS_PLL expected 96MHz and phase near -3.716ns; do not fake phase"
}

set seta_phys_readperiod [get_clock_info -period $seta_phys_readid]
set seta_phys_readwave [get_clock_info -waveform $seta_phys_readid]
set seta_phys_readphase [expr {[lindex $seta_phys_readwave 0] - [lindex $seta_phys_syswave 0]}]
while {$seta_phys_readphase > $seta_phys_sysperiod/2.0} {set seta_phys_readphase [expr {$seta_phys_readphase - $seta_phys_sysperiod}]}
while {$seta_phys_readphase < -$seta_phys_sysperiod/2.0} {set seta_phys_readphase [expr {$seta_phys_readphase + $seta_phys_sysperiod}]}
puts "SETA_READ_PLL period=$seta_phys_readperiod phase=$seta_phys_readphase"
if {abs($seta_phys_readperiod-$seta_phys_sysperiod)>0.01 || abs($seta_phys_readphase-1.116)>0.075} {
    error "SETA_READ_PLL expected related +1.116ns phase; do not fake phase"
}

# Exact top-level memory port names from apf_top.v, validated widths.
set seta_phys_dram_clk [seta_phys_count dram_clk [get_ports -nowarn {dram_clk}] 1]
set seta_phys_dram_dq  [seta_phys_count dram_dq  [get_ports -nowarn {dram_dq[*]}] 16]
set seta_phys_dram_out [seta_phys_count dram_write [get_ports -nowarn {dram_a[*] dram_ba[*] dram_dqm[*] dram_dq[*] dram_cke dram_ras_n dram_cas_n dram_we_n}] 37]
set seta_phys_sram_dq  [seta_phys_count sram_dq  [get_ports -nowarn {sram_dq[*]}] 16]
set seta_phys_sram_out [seta_phys_count sram_write [get_ports -nowarn {sram_a[*] sram_dq[*] sram_oe_n sram_we_n sram_ub_n sram_lb_n}] 37]
set seta_phys_dramsrc [seta_phys_count pll_sdr_source [get_clock_info -targets $seta_phys_dramid] 1]

# Ensure the actual memory nets, not blanket ports, terminate in intended
# first-stage capture registers. Fail closed if synthesis names differ.
proc seta_phys_regs {scope re} {
    set out [get_registers -nowarn {__SETA_PHYS_NO_MATCH__}]
    foreach_in_collection r [get_registers -nowarn $scope] {
        set rn [get_register_info -name $r]
        if {[regexp $re $rn]} {
            puts "SETA_PHYS_REGISTER $rn"
            set out [add_to_collection $out [get_registers -nowarn $rn]]
        }
    }
    return $out
}
# Locate by module instance suffix and captured word. If a physical device
# transformation renames these 16 regs, audit the names and update exact
# selectors, rather than weakening to do-not-care/unconstrained matching.
set seta_phys_dram_r [seta_phys_count dram_dq_in [seta_phys_regs {*|sdram:*|*} {\|dq_in\[[0-9]+\]$}] 16]
set seta_phys_sram_r [seta_phys_count sram_rdata [seta_phys_regs {*|seta_pocket_sram:physical|*} {\|rdata\[[0-9]+\]$}] 16]
set seta_phys_sram_regs [get_registers -nowarn {*|seta_pocket_sram:physical|*}]
if {[get_collection_size $seta_phys_sram_regs] < 16} {
    error "SETA_PHYS SRAM physical register scope missing"
}
puts "SETA_PHYS SRAM physical register scope [get_collection_size $seta_phys_sram_regs]"

# Create forwarded clock only once; fail on accidental double source.
if {[get_collection_size [get_clocks -nowarn {seta_phys_dram_pin}]] != 0} {
    error "SETA_PHYS duplicate forwarded clock; source trial once"
}
# Actual DDR clock propagates through muxsel -> dataout atom, not a virtual
# clock or an invented insertion delay. 17.0 create_generated_clock uses
# the clock network of its actual target to determine source latency.
proc p035_clock_parent {node expect} {
    set parents {}
    foreach e [get_node_info -clock_edges $node] {
        set x [get_edge_info -src $e]
        if {[lsearch -exact $parents $x]<0} {lappend parents $x}
    }
    if {[llength $parents]!=1} {error "P035 physical clock parent count [get_node_info -name $node] $parents"}
    set p [lindex $parents 0]
    set pn [get_node_info -name $p]
    if {![regexp $expect $pn]} {error "P035 wrong clock parent $pn expected $expect"}
    puts "P035_CLOCK_EDGE $pn -> [get_node_info -name $node]"
    return $p
}
# Fitter may materialize the dedicated global clock buffer for this specific output.
# Accept exactly two graph shapes: mapped c2 directly, or physical c2 -> its own
# outclk_wire[2]~CLKENA0 input/output -> DDIO.  P033 full routed timing report
# has those exact names; require live unique clock-parent edges in P035, never
# assume a generic CLKCTRL or an unrelated PLL.  Other shapes fail closed.
proc p035_c2_parent {node seta_phys_dramid} {
    # Explicit actual PLL ID; read_sdc may invoke this file in a local Tcl frame.
    set expected [get_clock_info -name $seta_phys_dramid]
    if {![regexp {^(.*\|clocks\|pll)\|general\[2\]\.gpll~PLL_OUTPUT_COUNTER\|divclk$} $expected -> root]} {
        error "P035 unexpected c2 driver name $expected"
    }
    set direct_or_buffer {(\|clocks\|pll\|general\[2\]\.gpll~PLL_OUTPUT_COUNTER\|divclk|\|clocks\|pll\|outclk_wire\[2\]~CLKENA0\|outclk)$}
    set p [p035_clock_parent $node $direct_or_buffer]
    set pn [get_node_info -name $p]
    if {$pn eq $expected} {
        puts "P035_C2_CLOCK_TOPOLOGY direct expected=$expected"
        return $p
    }
    set bufout [format {%s|outclk_wire[2]~CLKENA0|outclk} $root]
    set bufin [format {%s|outclk_wire[2]~CLKENA0|inclk} $root]
    if {$pn ne $bufout} {error "P035 wrong physical c2 clock buffer $pn expected $bufout"}
    set i [p035_clock_parent $p {\|clocks\|pll\|outclk_wire\[2\]~CLKENA0\|inclk$}]
    if {[get_node_info -name $i] ne $bufin} {error "P035 wrong physical c2 clock buffer input"}
    set c [p035_clock_parent $i {\|clocks\|pll\|general\[2\]\.gpll~PLL_OUTPUT_COUNTER\|divclk$}]
    if {[get_node_info -name $c] ne $expected} {error "P035 clock buffer not driven by actual c2"}
    puts "P035_C2_CLOCK_TOPOLOGY dedicated_CLKENA0 driver=$expected input=$bufin output=$bufout"
    return $c
}
foreach_in_collection pin $seta_phys_dram_clk {
    set o [p035_clock_parent $pin {dram_clk~output\|o$}]
    set i [p035_clock_parent $o {dram_clk~output\|i$}]
    set q [p035_clock_parent $i {\|sdclock_forward\|ddr\|auto_generated\|ddio_outa\[0\]\|dataout$}]
    set mux [p035_clock_parent $q {\|sdclock_forward\|ddr\|auto_generated\|ddio_outa\[0\]\|muxsel$}]
    set c [p035_c2_parent $mux $seta_phys_dramid]
    if {[get_node_info -name $c] ne [get_clock_info -name $seta_phys_dramid]} {error "P035 wrong PLL driver"}
}
set ddr_regs [seta_phys_count ddio_regs [get_registers -nowarn {*sdclock_forward*}] 2]
foreach_in_collection ddrr $ddr_regs {
    set n [get_node_info -name $ddrr]
    if {[regexp {~DFFHI0$} $n]} {set clkpin [p035_clock_parent $ddrr {\|clkhi$}]} elseif {[regexp {~DFFLO$} $n]} {set clkpin [p035_clock_parent $ddrr {\|clklo$}]} else {error "P035 unexpected DDIO register $n"}
    set c [p035_c2_parent $clkpin $seta_phys_dramid]
    if {[get_node_info -name $c] ne [get_clock_info -name $seta_phys_dramid]} {error "P035 wrong DDR clock driver"}
}
create_generated_clock -name seta_phys_dram_pin -master_clock [get_clock_info -name $seta_phys_dramid] \
    -source $seta_phys_dramsrc -divide_by 1 $seta_phys_dram_clk
set seta_phys_ext [seta_phys_count forwarded_dram_clk [get_clocks -nowarn {seta_phys_dram_pin}] 1]

# Relative to FPGA SDRAM clock output pin. Input = external clock PCB delay
# + DRAM tAC/tOH + returning data PCB delay. Output = external setup/negative
# hold + data PCB delay minus clock PCB delay. Do not double-count pad routes.
set_input_delay -clock $seta_phys_ext -max 7.5 $seta_phys_dram_dq
set_input_delay -clock $seta_phys_ext -min 2.5 $seta_phys_dram_dq
set_output_delay -clock $seta_phys_ext -max 3.0 $seta_phys_dram_out
set_output_delay -clock $seta_phys_ext -min -2.0 $seta_phys_dram_out

# Board interface edge association: READ command registered on S0; external
# E0 receives it after S0 (clock insertion). First CL3 beat launched E2,
# captured on S4+read phase, consumed in S5. E3 must not corrupt E2's data
# before S4 capture. Consecutive independent beats each clock: scope setup
# pair to previous physical launch and preserve *tightened* hold pair.
# Do NOT apply customary hold1, which would restore old permissive hold.
# Require postfit exact setup relation ~15.432ns and hold ~5.016ns in audit.
# Board-envelope timing and BFM evidence are provisional, not final closure.
set_multicycle_path -setup -end -from $seta_phys_dram_dq -to $seta_phys_dram_r 2


# Asynchronous SRAM protocol is *not* a periodic external clock. Do not
# create fictitious SRAM clock, input/output delay, or an 11-cycle exception
# to make report_ucp green. These endpoint-specific max-delay bounds are
# preliminary internal pin propagation placement targets, not an external
# setup/hold signoff, and leave hold/min and turnaround for explicit audit.
# Intel Quartus 17.1 set_max_delay docs show register->output TCO and
# input->register TSU examples; avoid clock->port mixed endpoint collections.
# https://resources.altera.com/quartushelp/17.1/tafs/tafs/tcl_pkg_sdc_ver_1.5_cmd_set_max_delay.htm
# P025 routed four-corner audit: worst effective pin arrival 8.905ns,
# address read setup +46.127ns, WE low pulse +11.539ns, BE-only turnaround
# +9.678ns and read OE hold +12.867ns (P025 extra-cycle OE hold RTL).
# This 10ns endpoint placement target includes clock insertion, not raw TCO.
# P029 alone does not contain that P025 change; merged revision must re-audit.
set_max_delay -from $seta_phys_sram_regs -to $seta_phys_sram_out 10.0
set_max_delay -from $seta_phys_sram_dq -to $seta_phys_sram_r 10.0
# Nominal read capture 11 cycles (~114.5ns); 10ns output budget includes clock latency.
# Protocol margin must be recomputed from actual all-corner pin arrivals and hold checks.
# Write pulse nominal 6 cycles (62.48ns): even 5ns pin delay spread +1ns
# relative trace skew leaves >45ns tWP. Address/data validity spans 9 cycles
# (~93.7ns) before WE deassert, >50/25ns required. Hold/turn each ~31.2ns,
# but tBHZ25 + 5ns delay spread +1ns trace skew leaves very little margin;
# use actual routed values and consider one more turnaround cycle if needed.
# OE deassert coincides with read capture; tOHZ lacks a guaranteed min.
# A robust next RTL candidate can keep OE asserted one extra clock after
# read capture then deassert within HOLD, preserving generous TURN margin.
# That is a recommendation, not a change made by this file.
# No asynchronous SRAM hold/multicycle/false-path exceptions are set.

# Re-run uncertainty derivation after adding the forwarded clock. Existing
# base/core SDC must not contain independent user-overridden uncertainties.
derive_clock_uncertainty
puts "SETA_PHYS_TRIAL loaded; SDRAM edges constrained, SRAM routing budgets only; run endpoint/path reports and examine actual hold/turnaround."

# Static verification: mocked Tcl8.6 collection harness passed nominal
# phase/endpoint flow; deliberately wrong -3ns phase and missing DQ bit
# rejected. Real TimeQuest object matching/path constraints NOT run here.

