# P015 FIRST FIT only. APF's official SDC defines reference clocks and
# derive_pll_clocks. Related generated clocks remain timed. No fabricated
# external part/board I/O min/max: fitted reports are preliminary and such
# paths remain physically unqualified. Counts below are source-derived;
# absent/optimized alias is reported explicitly, not silently waived.

proc cps3_regex_registers {pat} {
 set names {}
 foreach_in_collection n [get_registers -nowarn *] {
  set name [get_node_info -name $n]
  if {[regexp -- $pat $name]} {lappend names $name}
 }
 if {[llength $names]==0} {return [get_registers -nowarn __NO_MATCH__]}
 return [get_registers -nowarn $names]
}
proc cps3_counted_bundle {label frompat topat expected maxns} {
 set a [cps3_regex_registers $frompat]
 set b [cps3_regex_registers $topat]
 set na [get_collection_size $a]
 set nb [get_collection_size $b]
 if {$na != $expected || $nb != $expected} {
   puts "P015_CONSTRAINT_AUDIT_MISMATCH $label source=$na target=$nb expected=$expected"
   if {$na==0 || $nb==0} {return}
 }
 puts "P015_CDC_BUNDLE $label bits=$expected max_ns=$maxns"
 set_max_delay -from $a -to $b $maxns
 set_min_delay -from $a -to $b 0.0
}
# Future physical verification requires checking that these proposed max
# budgets remain shorter than actual held mailbox windows across PVT.
cps3_counted_bundle mem_request {.*p005_physical_cdc:crossing\|request_mailbox(\[[0-9]+\])?$} {.*p005_physical_cdc:crossing\|d_(bank|wr|addr|din|dsn)(\[[0-9]+\])?$} 173 12.0
cps3_counted_bundle mem_response {.*p005_physical_cdc:crossing\|response_mailbox(\[[0-9]+\])?$} {.*p005_physical_cdc:crossing\|s_dout(\[[0-9]+\])?$} 128 8.0
# P062 paired high half: stable from SDR read drain through synchronized done.
set p062_hi [cps3_regex_registers {.*p004_sdram_controller:sdram\|pair_hi(\[[0-9]+\])?$}]
set p062_buf [cps3_regex_registers {.*p004_burst_adapter:bridge\|buf_data(\[[0-9]+\])?$}]
if {[get_collection_size $p062_hi] != 128 || [get_collection_size $p062_buf] == 0} {error "P062 pair CDC endpoints missing"}
set_max_delay -from $p062_hi -to $p062_buf 8.0
set_false_path -hold -from $p062_hi -to $p062_buf
cps3_counted_bundle loader_write_gray {.*p006_batch_ingress:u_ingress\|wg(\[[0-9]+\])?$} {.*p006_batch_ingress:u_ingress\|w1(\[[0-9]+\])?$} 7 12.0
cps3_counted_bundle loader_read_gray {.*p006_batch_ingress:u_ingress\|rg(\[[0-9]+\])?$} {.*p006_batch_ingress:u_ingress\|r1(\[[0-9]+\])?$} 7 9.0
cps3_counted_bundle loader_response {.*p006_batch_ingress:u_ingress\|response_code(\[[0-9]+\])?$} {.*p006_batch_ingress:u_ingress\|code1(\[[0-9]+\])?$} 2 8.0
cps3_counted_bundle controller_mail {.*p008_qos_game_batch_shell:game\|keys_mail(\[[0-9]+\])?$} {.*p008_qos_game_batch_shell:game\|keys_sys(\[[0-9]+\])?$} 64 8.0
cps3_counted_bundle audio_write_gray {.*p003_audio_i2s:u_i2s\|wgray(\[[0-9]+\])?$} {.*p003_audio_i2s:u_i2s\|wgray_r1(\[[0-9]+\])?$} 4 9.0
cps3_counted_bundle audio_read_gray {.*p003_audio_i2s:u_i2s\|rgray(\[[0-9]+\])?$} {.*p003_audio_i2s:u_i2s\|rgray_w1(\[[0-9]+\])?$} 4 70.0
# Only exclude first scalar synchronizer capture (preserve sync->sync).
# No broad group applied between PLL/memory/video/audio clocks.
proc cps3_scalar_first {label pattern} {
 set d [get_registers -nowarn $pattern]
 if {[get_collection_size $d] != 1} {
   puts "P015_CONSTRAINT_AUDIT_MISMATCH $label destination=[get_collection_size $d] expected=1"
   return
 }
 set_false_path -to $d
 puts "P015_CDC_FIRST $label"
}
foreach reg {dst_meta hfault_meta init_meta_h release_meta_h run_meta_h term_meta_h} {
 cps3_scalar_first $reg [format {*p008_pocket_qos_shell:cps3|%s} $reg]
}
foreach reg {lm rm fm} {
 cps3_scalar_first lock_$reg [format {*p008_apf_lock_monitor:lock_monitor|%s} $reg]
}
foreach reg {req_meta ack_meta online_meta fault_meta} {
 cps3_scalar_first phys_$reg [format {*p005_physical_cdc:crossing|%s} $reg]
}
foreach reg {kt1 ka1} {
 cps3_scalar_first pad_$reg [format {*p008_qos_game_batch_shell:game|%s} $reg]
}
foreach reg {online1 link1 fault1 setup1 running1 resp1} {
 cps3_scalar_first ingress_$reg [format {*p006_batch_ingress:u_ingress|%s} $reg]
}
cps3_scalar_first rate_req {*p004_audio_rate_match:u_rate|req_sync1}
derive_clock_uncertainty

# Candidate override for verified mailbox and first-stage synchronizer endpoints only.
# Not a blanket asynchronous clock group. Keep the max data-delay constraints.
proc cps3_mail_hold {label frompat topat} {
 set a [cps3_regex_registers $frompat]
 set b [cps3_regex_registers $topat]
 if {[get_collection_size $a] == 0 || [get_collection_size $b] == 0} {error "Missing verified mailbox endpoints $label"}
 puts "P057_MAIL_HOLD $label source=[get_collection_size $a] dest=[get_collection_size $b]"
 set_false_path -hold -from $a -to $b
}
cps3_mail_hold req {.*p005_physical_cdc:crossing\|request_mailbox(\[[0-9]+\])?$} {.*p005_physical_cdc:crossing\|d_(bank|wr|addr|din|dsn)(\[[0-9]+\])?$}
cps3_mail_hold resp {.*p005_physical_cdc:crossing\|response_mailbox(\[[0-9]+\])?$} {.*p005_physical_cdc:crossing\|s_dout(\[[0-9]+\])?$}
foreach reg {init_meta fault_meta} {
 cps3_scalar_first physical_$reg [format {*p006_memory_pipeline:physical|%s} $reg]
}
# Each sticky diagnostic bit crosses to an independent two-flop synchronizer.
foreach {label pat} {runtime_diag {.*p008_pocket_qos_shell:cps3\|runtime_diag_meta(\[[0-9]+\])?$} boot_diag {.*p027_boot_diag:boot_diag\|meta(\[[0-9]+\])?$} } {
 set d [cps3_regex_registers $pat]
 if {[get_collection_size $d]>0} {
  set_false_path -to $d
  puts "P057_DIAG_FIRST $label bits=[get_collection_size $d]"
 }
}

# Diagnostic-only sticky bits; Gray count changes at most once per runtime completion.
set progress_meta [cps3_regex_registers {.*p008_pocket_qos_shell:cps3\|runtime_progress_meta(\[[0-9]+\])?$}]
if {[get_collection_size $progress_meta]>0} {set_false_path -to $progress_meta}
# Passive display diagnostic snapshot. Only asynchronous first-stage sampler exempt.
set map_diag_meta [cps3_regex_registers {.*p008_pocket_qos_shell:cps3\|map_diag_meta(\[[0-9]+\])?$}]
if {[get_collection_size $map_diag_meta]>0} {set_false_path -to $map_diag_meta}

# P063: async diagnostic-only first stages; retain second-stage timing.
foreach {label pat} {perf {.*p008_pocket_qos_shell:cps3\|perf_meta(\[[0-9]+\])?$} detail {.*p008_pocket_qos_shell:cps3\|detail_meta(\[[0-9]+\])?$}} {
 set d [cps3_regex_registers $pat]
 if {[get_collection_size $d]>0} {set_false_path -to $d; puts "P063_PASSIVE_DIAG_FIRST $label bits=[get_collection_size $d]"}
}
