# P012: APF clocks declared by apf/apf_constraints.sdc.
# Related game PLL 48/96/capture clocks remain timed. CDCs are scoped.
set_clock_groups -asynchronous -group [get_clocks bridge_spiclk] -group [get_clocks clk_74a] -group [get_clocks clk_74b]

proc gp2_bundle {src_pattern dst_pattern width budget {exclude_pattern ""}} {
 set src [get_registers -nowarn $src_pattern]
 set dst [get_registers -nowarn $dst_pattern]
 if {$exclude_pattern ne ""} {set dst [remove_from_collection $dst [get_registers -nowarn $exclude_pattern]]}
 puts "GP2 CDC bundle $src_pattern to $dst_pattern src=[get_collection_size $src] dst=[get_collection_size $dst]"
 if {[get_collection_size $src]!=$width || [get_collection_size $dst]!=$width} {error "GP2 CDC bundle mismatch"}
 set_max_delay -from $src -to $dst $budget
 set_min_delay -from $src -to $dst 0.0
}
gp2_bundle {*|gp2_pocket_apf_loader:loader|wg*} {*|gp2_pocket_apf_loader:loader|w1*} 11 12.0
gp2_bundle {*|gp2_pocket_apf_loader:loader|rg*} {*|gp2_pocket_apf_loader:loader|r1*} 11 18.0
# Rally2 consumes P1 bits 0..9 and P2 bits 0..8, so 10,20,21
# have no destination stage register. Validate exact logical bit sets.
proc rally2_pad_bit_set {label coll prefix expected} {
 set actual {}
 foreach_in_collection r $coll {
  set leaf [lindex [split [get_register_info -name $r] |] end]
  if {![regexp [format {^%s\[([0-9]+)\]$} $prefix] $leaf ignored b]} {
   error "Rally2 unexpected $label register $leaf"
  }
  if {$b in $actual} {error "Rally2 duplicate $label register bit $b"}
  lappend actual $b
 }
 set actual [lsort -integer $actual]
 puts "Rally2 pad CDC $label actual=$actual expected=$expected"
 if {$actual ne $expected} {error "Rally2 pad CDC exact bit set mismatch"}
}
set r2_pad_src [get_registers -nowarn {*|gp2_pocket_mailbox_p012:pads|held*}]
set r2_pad_dst [remove_from_collection [get_registers -nowarn {*|gp2_pocket_mailbox_p012:pads|stage*}] [get_registers -nowarn {*|gp2_pocket_mailbox_p012:pads|stage_pending}]]
rally2_pad_bit_set src $r2_pad_src held {0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21}
rally2_pad_bit_set dst $r2_pad_dst stage {0 1 2 3 4 5 6 7 8 9 11 12 13 14 15 16 17 18 19}
set_max_delay -from $r2_pad_src -to $r2_pad_dst 20.0
set_min_delay -from $r2_pad_src -to $r2_pad_dst 0.0
gp2_bundle {*|gp2_pocket_mailbox_p012:audio|held*} {*|gp2_pocket_mailbox_p012:audio|stage*} 16 35.0 {*|gp2_pocket_mailbox_p012:audio|stage_pending}
# Scalar first-stage only, preserve interstage timing.
proc gp2_first {pattern leaf} {
 set matched 0
 foreach_in_collection d [get_registers -nowarn $pattern] {
  set n [lindex [split [get_register_info -name $d] |] end]
  if {$n eq $leaf} {set_false_path -to $d; incr matched}
 }
 puts "GP2 CDC scalar $pattern $leaf count=$matched"
 if {$matched!=1} {error "GP2 CDC first-stage mismatch"}
}
foreach x {admit_s fin_s err_s fail_h drain_h} {
 gp2_first [format {*|gp2_pocket_apf_loader:loader|%s*} $x] [format {%s[0]} $x]
}
foreach n {boot_h play_h run_s error_s} {
 gp2_first [format {*core_top:ic|%s*} $n] [format {%s[0]} $n]
}
foreach m {pads audio} {
 foreach n {req_meta ack_meta} {
  gp2_first [format {*|gp2_pocket_mailbox_p012:%s|%s*} $m $n] $n
 }
}
# External device receives inverted 96MHz from dedicated ALTDDIO output.
# Exact PLL period ratio 96/74.25 = 128/99; verify actual PLL / clock
# propagation and board margins in the first authorized STA.
# Isolated proposal: derive external clock from actual fitted PLL output 2.
# The source is the 96 MHz 0 ps PLL counter, not its 74.25 MHz reference.
# The phase-inverted DDR output still requires proof of a real clock path.
set gp2_fast_src [get_pins -nowarn -compatibility_mode {*|clocks|game_pll|general?2?.gpll~PLL_OUTPUT_COUNTER|divclk}]
set gp2_dram_target [get_ports dram_clk]
if {[get_collection_size $gp2_fast_src] != 1 || [get_collection_size $gp2_dram_target] != 1} {
 error "GP2 SDRAM clock source/target mismatch"
}
foreach_in_collection gp2_pin $gp2_fast_src {
 set gp2_pin_name [get_pin_info -name $gp2_pin]
 if {![regexp {(^|\|)ic\|clocks\|game_pll\|general\[2\]\.gpll~PLL_OUTPUT_COUNTER\|divclk$} $gp2_pin_name]} {
  error "GP2 SDRAM clock source is not fitted PLL output 2: $gp2_pin_name"
 }
 puts "GP2 SDRAM clock source $gp2_pin_name"
}
create_generated_clock -name gp2_dram_ext -source $gp2_fast_src -divide_by 1 -invert $gp2_dram_target
set sdram_out [get_ports {dram_a[*] dram_ba[*] dram_dqm[*] dram_cke dram_ras_n dram_cas_n dram_we_n dram_dq[*]}]
set sdram_in [get_ports {dram_dq[*]}]
set gp2_dram_clock [get_clocks gp2_dram_ext]
if {[get_collection_size $sdram_out] != 37 || [get_collection_size $sdram_in] != 16 || [get_collection_size $gp2_dram_clock] != 1} {
 error "GP2 SDRAM I/O collection mismatch"
}
puts "GP2 SDRAM timed outputs=[get_collection_size $sdram_out] inputs=[get_collection_size $sdram_in] clocks=[get_collection_size $gp2_dram_clock]"
set_output_delay -clock [get_clocks gp2_dram_ext] -max 2.5 $sdram_out
set_output_delay -clock [get_clocks gp2_dram_ext] -min -1.5 $sdram_out
set_input_delay -clock [get_clocks gp2_dram_ext] -max 6.0 $sdram_in
set_input_delay -clock [get_clocks gp2_dram_ext] -min 2.0 $sdram_in
# SDRAM returns a new word each 96 MHz cycle. Propagated clock + tAC + FPGA
# input flight require the second nominal capture edge, NOT a slower word rate.
# Hold 0 checks the next word against that same edge (NOT hold 1, which omits
# the adjacent word). Actual R05 slow +0.490/+0.483, fast +6.874/-2.913;
# R06 I/O packing must close both edges before acceptance.
set gp2_dram_capture [get_registers -nowarn {*gp2_pocket_sdram_phy_p012:phy|dq_raw*}]
if {[get_collection_size $gp2_dram_capture] != 16} {error "GP2 SDRAM capture collection mismatch"}
set_multicycle_path -setup -from $sdram_in -to $gp2_dram_capture 2
set_multicycle_path -hold -from $sdram_in -to $gp2_dram_capture 0


# Derive only after every clock, including the forwarded clock, exists.
derive_clock_uncertainty

# Selected source-only conditional SRAM timing budget; actual TimeQuest
# selector/path closure and physical board allowances are UNVERIFIED.
# BW POCKET AS6C2016-55BIN, source-derived conditional electrical budget.
# PROPOSED ONLY -- append to core/core_constraints.sdc after explicit board
# and implementation review. No Quartus/TimeQuest was run to verify names.
# Do not assign SRAM a fabricated external clock; these are absolute
# TCO/TSU path limits, not an exception on the game's related clocks.
proc bw_round2_exact {label collection n} {
  set found [get_collection_size $collection]
  puts "BW R2 SRAM $label selected=$found expected=$n"
  if {$found != $n} {error "BW R2 SRAM collection mismatch: $label"}
  return $collection
}
# TimeQuest 17 register collection elements are opaque handles, not valid
# arguments to add_to_collection. Match the intended leaf families directly,
# then fail closed on unexpected count or names (no constraint relaxation).
# Logical identity and every physical copy are checked separately. Quartus
# may insert registered I/O copies during packing without changing RTL.
# Preserve exact logical bit coverage, constrain *all* physical launch copies.
proc bw_round2_reg {label patterns leafrx n} {
  set selected [get_registers -nowarn $patterns]
  set physical [get_collection_size $selected]
  set logical {}
  set owners {}
  set names {}
  foreach_in_collection r $selected {
    set leaf [lindex [split [get_register_info -name $r] |] end]
    if {$leaf in $names} {error "BW R6 duplicate physical register $label $leaf"}
    lappend names $leaf
    set base $leaf
    set iscopy [regsub {~_Duplicate_([1-9]|1[0-6])$} $leaf {} base]
    if {![regexp $leafrx $base]} {error "BW R6 unexpected register $label $leaf"}
    if {[regexp {^sram_(oe|we|ub|lb)_n\[0\]$} $base]} {
      set base [string range $base 0 end-3]
    }
    if {$base ni $logical} {lappend logical $base}
    if {!$iscopy} {
      if {$base in $owners} {error "BW R6 duplicate logical original $label $base"}
      lappend owners $base
    }
    puts "BW R6 SRAM $label register=$leaf owner=$base copy=$iscopy"
  }
  puts "BW R6 SRAM $label physical=$physical logical=[llength $logical] expected=$n originals=[llength $owners]"
  if {[llength $logical] != $n || [llength $owners] != $n} {
    error "BW R6 logical collection mismatch: $label"
  }
  foreach base $logical {
    if {$base ni $owners} {error "BW R6 missing logical original $label $base"}
  }
  return $selected
}
set bw_sram_a_all [bw_round2_exact address_ports [get_ports {sram_a[*]}] 17]
# Rally2 consumes the whole 17-bit SRAM address bus. A16 participates in timing.
set bw_sram_a $bw_sram_a_all
set bw_sram_dq [bw_round2_exact bidirectional_dq [get_ports {sram_dq[*]}] 16]
set bw_sram_ctrl [bw_round2_exact ctl_ports [get_ports {sram_oe_n sram_we_n sram_ub_n sram_lb_n}] 4]
set bw_addr_ff [bw_round2_reg address_ff {*rally2_pocket_cpu_sram:cpu_wram|sram_a*} {^sram_a\[([0-9]|1[0-6])\]$} 17]
set bw_data_ff [bw_round2_reg write_data_ff {*rally2_pocket_cpu_sram:cpu_wram|held_data*} {^held_data\[([0-9]|1[0-5])\]$} 16]
# Quartus 17 physical I/O packing creates drive~_Duplicate_1..16.
# Actual R04 FIT report proves unique OE associations to all 16 DQ pins.
# Include every selected launch register; use the separately verified 9 ns/0 ns budgets.
proc bw_round5_oe {} {
  set regs [get_registers -nowarn {*rally2_pocket_cpu_sram:cpu_wram|drive*}]
  set n [get_collection_size $regs]
  puts "BW R5 SRAM data_oe_ff selected=$n"
  if {$n ni {1 16 17}} {error "BW R5 unexpected OE count $n"}
  set seen {}
  foreach_in_collection r $regs {
    set leaf [lindex [split [get_register_info -name $r] |] end]
    if {![regexp {^drive(\[0\]|~_Duplicate_([1-9]|1[0-6]))?$} $leaf]} {error "BW R5 unexpected OE register $leaf"}
    if {$leaf eq {drive[0]}} {set leaf drive}
    if {$leaf in $seen} {error "BW R5 duplicate OE name $leaf"}
    lappend seen $leaf
    puts "BW R5 SRAM data_oe_ff register=$leaf"
  }
  if {"drive" ni $seen} {error "BW R5 missing original OE"}
  for {set i 1} {$i < $n} {incr i} {
    if {"drive~_Duplicate_$i" ni $seen} {error "BW R5 missing OE replicate $i"}
  }
  return $regs
}
set bw_drive_ff [bw_round5_oe]
set bw_ctrl_ff [bw_round2_reg control_ff {*rally2_pocket_cpu_sram:cpu_wram|sram_oe_n* *rally2_pocket_cpu_sram:cpu_wram|sram_we_n* *rally2_pocket_cpu_sram:cpu_wram|sram_ub_n* *rally2_pocket_cpu_sram:cpu_wram|sram_lb_n*} {^sram_(oe|we|ub|lb)_n(\[0\])?$} 4]
set bw_q_ff [bw_round2_reg read_capture_ff {*rally2_pocket_cpu_sram:cpu_wram|q*} {^q\[([0-9]|1[0-5])\]$} 16]
# Bound each actual launch class; do not mix unrelated output endpoint sets.
# 9 ns FPGA TCO (R06 four 9ns skew profiles passed), from register to package pin (include OE turn on/off paths).
# 10 ns FPGA TSU, package pin to q FF (include setup and actual clock skew).
# <=2 ns total board flight/skew is an ASSUMPTION, not PCB measurement.
foreach {from to} [list $bw_addr_ff $bw_sram_a $bw_data_ff $bw_sram_dq $bw_drive_ff $bw_sram_dq $bw_ctrl_ff $bw_sram_ctrl] {
  set_max_delay -from $from -to $to 9.0
  set_min_delay -from $from -to $to 0.0
}
set_max_delay -from $bw_sram_dq -to $bw_q_ff 10.0
# SRAM RHOLD leaves address/OE/byte enables stable for one full 48MHz cycle.
# Four 9ns-out/0ns-return skew profiles verify 18ns post-capture stability.
# Allow only 0.5ns abstract input hold margin; retain 10ns max and output hold 0.
set_min_delay -from $bw_sram_dq -to $bw_q_ff -0.5
# Explicit review at first permitted STA:
# * report_timing -setup/-hold for each class above, read/write data and OE.
# * If OE is a separate IO-cell control endpoint, inspect its true TCO
#   paths and constrain/verify separately; an empty path report is NOT PASS.
# * Validate each real dynamic bit/path (not only matching collection counts),
#   input/output rise/fall, actual package pad delay, uncertainties, slow/fast
#   corners, board trace load/delay and high-Z/low-Z behavior; see README.
# * Confirm no inherited clock group or false path suppresses these paths.
# * No exception is added to PLL reset interstage or local release recovery.
