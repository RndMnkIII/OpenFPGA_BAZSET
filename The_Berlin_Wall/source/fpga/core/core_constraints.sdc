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
gp2_bundle {*|gp2_pocket_mailbox_p012:pads_cross|held*} {*|gp2_pocket_mailbox_p012:pads_cross|stage*} 20 20.0 {*|gp2_pocket_mailbox_p012:pads_cross|stage_pending}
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
foreach m {pads_cross audio} {
 foreach n {req_meta ack_meta} {
  gp2_first [format {*|gp2_pocket_mailbox_p012:%s|%s*} $m $n] $n
 }
}
# P003: external clock uses the ACTUAL 180-degree phase-shifted PLL output.
# Do not recalculate the ratio from clk_74a, which causes a mismatched period.
set dram_clock_source [get_pins -nowarn {ic|clocks|game_pll|general[3].gpll~PLL_OUTPUT_COUNTER|divclk}]
if {[get_collection_size $dram_clock_source]!=1} {error "SDRAM forwarded clock source mismatch"}
create_generated_clock -name gp2_dram_ext -source $dram_clock_source -divide_by 1 [get_ports dram_clk]
puts "P003 SDRAM forwarded clock source count=[get_collection_size $dram_clock_source]"
set sdram_out [get_ports {dram_a[*] dram_ba[*] dram_dqm[*] dram_cke dram_ras_n dram_cas_n dram_we_n dram_dq[*]}]
set_output_delay -clock [get_clocks gp2_dram_ext] -max 2.5 $sdram_out
set_output_delay -clock [get_clocks gp2_dram_ext] -min -1.5 $sdram_out
set_input_delay -clock [get_clocks gp2_dram_ext] -max 6.0 [get_ports {dram_dq[*]}]
set_input_delay -clock [get_clocks gp2_dram_ext] -min 2.0 [get_ports {dram_dq[*]}]
# P004: the forwarded clock path plus pin input latency exceeds one nominal
# logical edge interval. The receiver samples the preceding word at 13.965ns
# after its logical launch, not the following word 3.808ns after launch.
# Advance setup capture edge one period, and DO NOT relax the implied hold:
# next physical launch must be checked against that same receiver edge.
set p004_dq [get_ports {dram_dq[*]}]
set p004_rx [get_registers -nowarn {*|berlinwall_mister_rom0_sdram:u_hps_to_actual_sdram_rom0|dq_sample*}]
if {[get_collection_size $p004_rx]!=16} {error "P004 read receiver endpoint mismatch"}
set_multicycle_path -setup -end 2 -from $p004_dq -to $p004_rx
puts "P004 physical DQ word association: endpoints=[get_collection_size $p004_rx]; setup 2, hold unrelaxed"


# P001 CANDIDATE: CDC selector and external timing must be source/STA verified before a hardware package.

# Pocket asynchronous SRAM (AS6C2016-55). Registered five-cycle write and dual settled read samples.
# Keep <=10ns each FPGA I/O leg; readback must match before CPU ACK.
set sram_out [get_ports {sram_a[*] sram_dq[*] sram_we_n sram_oe_n sram_lb_n sram_ub_n}]
set sram_rd [get_ports {sram_dq[*]}]
set sram_regs [get_registers -nowarn {*|bw_pocket_wram:u_cpu_work_ram|*}]
if {[get_collection_size $sram_regs]==0} {error "SRAM endpoint match empty"}
set_max_delay -from $sram_regs -to $sram_out 10.0
set_min_delay -from $sram_regs -to $sram_out 0.0
set_max_delay -from $sram_rd -to $sram_regs 10.0

# V1 telemetry; source sticky/Gray bits evaluated only at first host capture.
gp2_bundle {*|bw_pocket_diag_v1:diag|s_seen*} {*|bw_pocket_diag_v1:diag|s1*} 8 12.0
gp2_bundle {*|bw_pocket_diag_v1:diag|p_seen*} {*|bw_pocket_diag_v1:diag|p1*} 8 12.0
gp2_bundle {*|bw_pocket_diag_v1:diag|gray*} {*|bw_pocket_diag_v1:diag|g1*} 8 12.0
gp2_bundle {*|bw_pocket_diag_v1:diag|f_seen*} {*|bw_pocket_diag_v1:diag|f1*} 4 12.0
gp2_first {*|bw_pocket_diag_v1:diag|lock_q*} {lock_q[0]}

# P008 sealed report: stable snapshot metadata crosses only after two host clocks.
gp2_first {*|bw_crash_recorder:crash_rec|manual_sync*} {manual_sync[0]}
gp2_first {*|bw_crash_recorder:crash_rec|sealed_sync*} {sealed_sync[0]}
# The recorded bus has a constant reserved bit, so match the actual routed registers.
set crash_src [get_registers -nowarn {*|bw_crash_recorder:crash_rec|fault_bus*}]
set crash_dst [get_registers -nowarn {*|bw_crash_recorder:crash_rec|host_fault*}]
if {[get_collection_size $crash_src]<63 || [get_collection_size $crash_dst]<63} {error "P008 crash bus endpoint mismatch"}
set_max_delay -from $crash_src -to $crash_dst 12.0
set_min_delay -from $crash_src -to $crash_dst 0.0
gp2_bundle {*|bw_crash_recorder:crash_rec|count*} {*|bw_crash_recorder:crash_rec|host_count*} 7 12.0
gp2_bundle {*|bw_crash_recorder:crash_rec|next*} {*|bw_crash_recorder:crash_rec|host_next*} 6 12.0
gp2_bundle {*|bw_crash_recorder:crash_rec|reason*} {*|bw_crash_recorder:crash_rec|host_reason*} 2 12.0

# P009 sealed sprite renderer overrun snapshot, same bundled CDC protocol.
gp2_bundle {*|bw_crash_recorder:crash_rec|sprite_overrun_snapshot*} {*|bw_crash_recorder:crash_rec|host_sprite_overrun*} 9 12.0

# P012: stack provenance uses dedicated dual-clock M10K; no direct register CDC.
