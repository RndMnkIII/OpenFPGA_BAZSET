# P012: APF clocks declared by apf/apf_constraints.sdc.
# Related game PLL 48/96/capture clocks remain timed. CDCs are scoped.
set_clock_groups -asynchronous -group [get_clocks bridge_spiclk] -group [get_clocks clk_74a] -group [get_clocks clk_74b]
derive_clock_uncertainty

proc gp2_bundle {src_pattern dst_pattern width budget {exclude_pattern ""}} {
 set src [get_registers -nowarn $src_pattern]
 set dst [get_registers -nowarn $dst_pattern]
 if {$exclude_pattern ne ""} {set dst [remove_from_collection $dst [get_registers -nowarn $exclude_pattern]]}
 puts "GP2 CDC bundle $src_pattern to $dst_pattern src=[get_collection_size $src] dst=[get_collection_size $dst]"
 if {[get_collection_size $src]!=$width || [get_collection_size $dst]!=$width} {error "GP2 CDC bundle mismatch"}
 set_max_delay -from $src -to $dst $budget
 set_min_delay -from $src -to $dst 0.0
}
gp2_bundle {*|gp2_pocket_apf_loader:loader|wg*} {*|gp2_pocket_apf_loader:loader|w1*} 9 12.0
gp2_bundle {*|gp2_pocket_apf_loader:loader|rg*} {*|gp2_pocket_apf_loader:loader|r1*} 9 18.0
gp2_bundle {*|gp2_pocket_mailbox_p012:pads|held*} {*|gp2_pocket_mailbox_p012:pads|stage*} 30 20.0 {*|gp2_pocket_mailbox_p012:pads|stage_pending}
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
set fast_pin [get_pins -nowarn {ic|clocks|game_pll|general[2].gpll~PLL_OUTPUT_COUNTER|divclk}]
if {[get_collection_size $fast_pin] != 1} {error "SDRAM PLL source did not match exactly one pin"}
create_generated_clock -name gp2_dram_ext -source $fast_pin -divide_by 1 -invert [get_ports dram_clk]
set sdram_out [get_ports {dram_a[*] dram_ba[*] dram_dqm[*] dram_cke dram_ras_n dram_cas_n dram_we_n dram_dq[*]}]
set_output_delay -clock [get_clocks gp2_dram_ext] -max 2.5 $sdram_out
set_output_delay -clock [get_clocks gp2_dram_ext] -min -1.5 $sdram_out
set_input_delay -clock [get_clocks gp2_dram_ext] -max 6.0 [get_ports {dram_dq[*]}]
set_input_delay -clock [get_clocks gp2_dram_ext] -min 2.0 [get_ports {dram_dq[*]}]

# AS6C2016-55BIN external asynchronous WRAM. 48MHz controller holds
# address/byte/data before and after 3-clock (~62.5ns) WE/OE pulses.
# Each FPGA register-to-pin and pin-to-capture path gets 10ns;
# 83.333ns address-to-capture - 55ns tAA - 20ns FPGA = 8.333ns board margin.
# Report real I/O delays, including tri-state enable, in first fitted STA.
set sram_out [get_ports {sram_a[*] sram_dq[*] sram_we_n sram_oe_n sram_lb_n sram_ub_n}]
set sram_rd [get_ports {sram_dq[*]}]
set sram_regs [get_registers -nowarn {*|brap_pocket_wram:external_wram|*}]
if {[get_collection_size $sram_regs]==0} {error "SRAM register match empty"}
set_max_delay -from $sram_regs -to $sram_out 10.0
set_min_delay -from $sram_regs -to $sram_out 0.0
set_max_delay -from $sram_rd -to $sram_regs 10.0

# Coherent World DIP bridge: exact boot settings before host gameplay enable.
gp2_bundle {*|brap_pocket_dip_candidate:dip_settings|held*} {*|brap_pocket_dip_candidate:dip_settings|stage*} 6 20.0 {*|brap_pocket_dip_candidate:dip_settings|stage_pending}
foreach n {ack_meta req_meta ready_meta} {
 gp2_first [format {*|brap_pocket_dip_candidate:dip_settings|%s*} $n] $n
}

# DQ is captured one sample later than the nearest nominal external edge.
# Keep the automatically shifted hold edge (NO compensating hold exception).
# Continuous burst data must satisfy both the next-sample setup and hold.
set read_ports [get_ports {dram_dq[*]}]
set read_regs [get_registers -nowarn {*|gp2_pocket_sdram_phy_p012:phy|dq_capture[*]}]
if {[get_collection_size $read_ports] != 16 || [get_collection_size $read_regs] != 16} {error "SDRAM DQ read capture match failed"}
set_multicycle_path -setup -end 2 -from $read_ports -to $read_regs

