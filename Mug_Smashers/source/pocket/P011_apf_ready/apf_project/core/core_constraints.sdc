# P002: explicit bounded CDC, SDR board I/O budget. Post-map coverage mandatory.
# APF clocks and derive_pll_clocks are already loaded by apf_constraints.sdc.
# AS4C32M16MSA-6BIN, CL3: tAC 5.5ns, tOH 2.5ns, tSU 2.0ns, tH 1.0ns.
# Additional 0.5ns board skew assumption (not a measured routing budget).
# Quartus 17.0 derived clock name confirmed in P002 fit.log, counter 1
# drives mem_fwd (62.88MHz, 108 degrees). Avoid newer -of_objects syntax.
# Actual pin reference verified on prior fitted database (not internal PLL node).
create_generated_clock -name dram_pin_clk -source {ic|game_pll|pll|general[1].gpll~PLL_OUTPUT_COUNTER|divclk} -divide_by 1 [get_ports dram_clk]
derive_clock_uncertainty
set dram_out_clock [get_clocks dram_pin_clk]
if {[get_collection_size $dram_out_clock]!=1} {error "missing SDR pad clock"}
set dctrl [get_ports {dram_a[*] dram_ba[*] dram_dqm[*] dram_cke dram_ras_n dram_cas_n dram_we_n dram_dq[*]}]
set dram_data [get_ports {dram_dq[*]}]
set_output_delay -clock $dram_out_clock -max 2.500 $dctrl
set_output_delay -clock $dram_out_clock -min -1.500 $dctrl
set_input_delay -clock $dram_out_clock -max 6.000 $dram_data
set_input_delay -clock $dram_out_clock -min 2.000 $dram_data

# Exact RTL entity:instance patterns, following the validated BAZSET donor.
# Report optimization/replication rather than silently skipping endpoints.
proc p002_bundle {entity inst src dst limit} {
 set held [get_registers -nowarn [format {*%s:%s|%s*} $entity $inst $src]]
 set cap [get_registers -nowarn [format {*%s:%s|%s*} $entity $inst $dst]]
 set a [get_collection_size $held]
 set b [get_collection_size $cap]
 puts "P002 BUNDLE $entity:$inst $src->$dst $a->$b max_ns=$limit"
 if {$a && $b} {
  set_max_delay -from $held -to $cap $limit
  set_min_delay -from $held -to $cap 0.0
 } else {
  puts "P002 COVERAGE_REVIEW $entity:$inst $src->$dst optimized or not matched"
 }
}
foreach inst {pad_cdc dip_cdc diag_cdc cdc preload_cdc} {
 p002_bundle baz_pocket_coherent $inst hold dst_data 20.0
}
p002_bundle baz_pocket_read_cdc read_cdc addr_hold dst_addr 20.0
p002_bundle baz_pocket_read_cdc read_cdc data_hold src_data 20.0
# First-stage scalar synchronizers only; never cut second-stage paths.
proc p002_first {pattern} {
 set n 0
 foreach_in_collection r [get_registers -nowarn $pattern] {
  set name [get_register_info -name $r]
  if {[regexp {\[0\]$} $name]} {
   puts "P002 FIRST_STAGE $name"
   set_false_path -to $r
   incr n
  }
 }
 if {!$n} {puts "P002 COVERAGE_REVIEW $pattern optimized or not matched"}
}
foreach n {tx_sync rx_sync} {
 p002_first [format {*baz_pocket_coherent:*|%s*} $n]
}
foreach n {src_ack_sync dst_req_sync} {
 p002_first [format {*baz_pocket_read_cdc:read_cdc|%s*} $n]
}
foreach n {ram_sync preload_sync done_sync verified_sync error_sync ready_sync storage_error_sync permit_sync} {
 p002_first [format {*baz_pocket_port_boundary:*|%s*} $n]
}
# Sticky diagnostic payload remains stable; Gray counter path bounded below
# shortest source period. Do not false-path the Gray registers.
p002_bundle bazset_pocket_diag_v1 diag status_history status_meta 12.0
p002_bundle bazset_pocket_diag_v1 diag progress_history progress_meta 12.0
p002_bundle bazset_pocket_diag_v1 diag count_gray progress_meta 12.0
set gray_msb [get_registers -nowarn {*bazset_pocket_diag_v1:diag|count[7]}]
set gray_cap [get_registers -nowarn {*bazset_pocket_diag_v1:diag|progress_meta[7]}]
if {[get_collection_size $gray_msb] && [get_collection_size $gray_cap]} {
 set_max_delay -from $gray_msb -to $gray_cap 12.0
 set_min_delay -from $gray_msb -to $gray_cap 0.0
 puts "P002 Gray MSB merged binary endpoint bounded"
}
# Only common reset assertion/release to the two-stage reset synchronizers
# is asynchronous. Their Q-to-state paths and internal stage paths remain timed.
set reset_src [get_registers -nowarn {*core_top:ic|reset_pipe[3]}]
set reset_targets [get_registers -nowarn {*baz_pocket_port_boundary:port_boundary|hr[*] *baz_pocket_port_boundary:port_boundary|sr[*] *baz_pocket_read_cdc:read_cdc|sr[*] *baz_pocket_read_cdc:read_cdc|dr[*] *baz_pocket_coherent:*|sr[*] *baz_pocket_coherent:*|dr[*] *baz_pocket_stereo:audio|audio_reset[*] *core_top:ic|video_reset[*]}]
puts "P002 reset assertion source=[get_collection_size $reset_src] targets=[get_collection_size $reset_targets]"
if {[get_collection_size $reset_src] && [get_collection_size $reset_targets]} {
 set_false_path -from $reset_src -to $reset_targets
} else {error "reset synchronizer endpoints unmatched"}

p002_bundle bazset_pocket_diag_v1 diag first_fault fault_meta 12.0
set df [get_registers -nowarn {*bazset_pocket_diag_v1:diag|fault_valid_meta}]
if {[get_collection_size $df]} {set_false_path -to $df}
# APF SPI byte held 4 incoming clock edges; flag synchronizer adds settling.
# All SPI data capture stages remain timed. Clock groups must NOT cut bundles.
set spi_src [get_registers -nowarn {*io_bridge_peripheral:*|rx_byte[*]}]
set spi_cap [get_registers -nowarn {*io_bridge_peripheral:*|rx_byte_1[*]}]
puts "P002 SPI byte [get_collection_size $spi_src] -> [get_collection_size $spi_cap]"
if {[get_collection_size $spi_src] && [get_collection_size $spi_cap]} {
 set_max_delay -from $spi_src -to $spi_cap 20.0
 set_min_delay -from $spi_src -to $spi_cap 0.0
} else {puts "P002 COVERAGE_REVIEW APF SPI capture"}
foreach i {s02 s03} {
 set first [get_registers -nowarn [format {*io_bridge_peripheral:*|synch_3:%s|stage_1*} $i]]
 puts "P002 APF first stage $i [get_collection_size $first]"
 if {[get_collection_size $first]} {set_false_path -to $first}
}
# Outstanding before GO: pin-level PSRAM access and video/audio output
# budgets; confirmed PLL ratio/phase; exact post-map endpoint report.


# PSRAM0 async interface: measured normal array cycle, 74.25 MHz:
# address/ADV setup 2 cycles, address hold 1, CE high gap 4;
# write low 12, data setup 10, CE-to-write-end 13;
# OE asserted 7 negedge intervals before the actual capture edge.
# Output bound 10ns, input bound 6ns, 0.5ns board skew assumption.\n# 1-cycle address hold retains 2.968ns conservative margin before memory tAH.\n# Other event intervals >= 2 host cycles; inspect exact path
# coverage including output enables and every active data/control bit.
set ps_out [get_ports {cram0_a[*] cram0_dq[*] cram0_adv_n cram0_ce0_n cram0_ce1_n cram0_oe_n cram0_we_n cram0_ub_n cram0_lb_n cram0_cre}]
set ps_in [get_ports {cram0_dq[*]}]
set ps_host [get_clocks clk_74a]
if {[get_collection_size $ps_out]!=30 || [get_collection_size $ps_in]!=16} {
 puts "P002 COVERAGE_REVIEW PSRAM active pins out=[get_collection_size $ps_out] in=[get_collection_size $ps_in]"
}
set_max_delay -from $ps_host -to $ps_out 10.0
set_min_delay -from $ps_host -to $ps_out 0.0
set_max_delay -from $ps_in -to $ps_host 6.0
set_min_delay -from $ps_in -to $ps_host 0.0

# APF DDR video launches 12-bit halves on pixel clock edges, forwarded
# clock is 90 degrees related. Audio launches on falling MCLK. The
# receiver's unpublished electrical setup/hold is NOT invented.
# Conservative implementation datapath budgets, not an external STA pass:
# 10ns data/pin latency plus 10ns forwarded-clock/skew reserve leaves
# >= 19.75ns nominal DDR video aperture and >= 20.69ns audio aperture.
set scaler_data [get_ports {scal_vid[*] scal_de scal_skip scal_vs scal_hs}]
set scaler_audio [get_ports {scal_auddac scal_audlrck}]
puts "P002 APF outputs video=[get_collection_size $scaler_data] audio=[get_collection_size $scaler_audio]"
set_max_delay -to $scaler_data 10.0
set_min_delay -to $scaler_data 0.0
set_max_delay -to $scaler_audio 10.0
set_min_delay -to $scaler_audio 0.0
# Clock forwarding (scal_clk and scal_audmclk) and DDR pad clocks must be
# explicitly inspected in final STA/netlist. Receiver edge/phase margins
# require a fitted output arrival comparison, not a blanket false path.

