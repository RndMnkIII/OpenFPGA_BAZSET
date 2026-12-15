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
gp2_bundle {*|gp2_pocket_apf_loader:loader|size_code*} {*|gp2_pocket_apf_loader:loader|size_s1*} 2 12.0
gp2_bundle {*|gp2_pocket_mailbox_p012:pads|held*} {*|gp2_pocket_mailbox_p012:pads|stage*} 22 20.0 {*|gp2_pocket_mailbox_p012:pads|stage_pending}
gp2_bundle {*|gp2_pocket_mailbox_p012:audio|held*} {*|gp2_pocket_mailbox_p012:audio|stage*} 32 35.0 {*|gp2_pocket_mailbox_p012:audio|stage_pending}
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

# P026 capture experiment only: full-rate DQ stream returned one additional
# cycle after nominal phase-crossing edge; preserve next-launch hold check.
# Match the physical bit paths individually; never broaden to clock domains.
proc gp2_capture_sample_mcp {} {
 set ports [get_ports -nowarn {dram_dq[*]}]
 set regs [get_registers -nowarn {*|gp2_pocket_sdram_phy_p012:phy|dq_raw*}]
 if {[get_collection_size $ports] != 16 || [get_collection_size $regs] != 16} {
  error "GP2 capture MCP requires exactly 16 DQ ports and 16 raw input registers"
 }
 array set p {}
 array set r {}
 foreach_in_collection pp $ports {
  set pn [get_port_info -name $pp]
  if {![regexp {^dram_dq\[([0-9]+)\]$} $pn -> i] || $i < 0 || $i > 15} {
   error "GP2 capture MCP unexpected port: $pn"
  }
  if {[info exists p($i)] || ![get_port_info -is_inout_port $pp]} {error "GP2 capture MCP duplicate/non-bidir port: $pn"}
  set p($i) $pp
 }
 foreach_in_collection rr $regs {
  set rn [get_register_info -name $rr]
  if {![regexp {^core_top:ic\|gp2_pocket_sdram_phy_p012:phy\|dq_raw\[([0-9]+)\]$} $rn -> i] || $i < 0 || $i > 15} {
   error "GP2 capture MCP unexpected register: $rn"
  }
  if {[info exists r($i)]} {error "GP2 capture MCP duplicate register: $rn"}
  set r($i) $rr
 }
 # Validate all indices before the first timing exception.
 for {set i 0} {$i<16} {incr i} {
  if {![info exists p($i)] || ![info exists r($i)]} {error "GP2 capture MCP missing DQ bit $i"}
 }
 for {set i 0} {$i<16} {incr i} {
  # Setup relationship becomes 13.608ns (instead of 3.192ns).
  # TimeQuest automatically moves hold to +3.192ns, checking next beat;
  # DO NOT set -hold 1 (would incorrectly relax this safety check).
  set_multicycle_path -from $p($i) -to $r($i) -setup -end 2
  puts "GP2 capture MCP bit=$i port=[get_port_info -name $p($i)] reg=[get_register_info -name $r($i)] setup=2 hold=auto"
 }
}
gp2_capture_sample_mcp


# Derive only after every clock, including the forwarded clock, exists.
derive_clock_uncertainty


# P029 passive host-request / SYS-held diagnostic mailbox. Exact endpoints only.
# held -> host_payload is sampled after two host-clock ack stages and stable
# across the handshake. No false path on held payload, no broad domain cuts.
gp2_bundle {*|gp2_diag_capture_p029:diag_capture|held*} {*|gp2_diag_capture_p029:diag_capture|host_payload*} 192 20.0
foreach n {pll_h pll_s ack_h req_s} {
 gp2_first [format {*|gp2_diag_capture_p029:diag_capture|%s*} $n] [format {%s[0]} $n]
}

gp2_first {*core_top:ic|diag_audio_sync*} {diag_audio_sync[0]}
