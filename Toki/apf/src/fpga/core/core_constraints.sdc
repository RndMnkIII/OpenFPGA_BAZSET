# P001 preliminary constraints; physical SDRAM I/O margins require board data.
# Keep related game PLL generated clocks timed, including video bundle.
set_clock_groups -asynchronous -group [get_clocks bridge_spiclk] -group [get_clocks clk_74a] -group [get_clocks clk_74b]
derive_clock_uncertainty

# P018 bundled data stays held until acknowledged; receiver waits two
# synchronizer stages plus another settle cycle. Source-to-capture delay
# budgets below are shorter than that receiver window.
foreach ent {toki_core_pcm_cdc_T932 toki_pocket_score_cdc} {
 # Use the real instance names; 35 ns for 81 ns audio receiver,
 # 20 ns for the shorter host/game destinations.
 foreach inst {boundary t932_pcm_boundary region_link report_link debug_addr_link link save_link menu_video_cdc} {
  set held [get_registers -nowarn [format {*%s:%s|held*} $ent $inst]]
  set dst [get_registers -nowarn [format {*%s:%s|dst_data*} $ent $inst]]
  if {[get_collection_size $held] && [get_collection_size $dst]} {
   set limit 20.0
   if {$inst eq "t932_pcm_boundary"} {set limit 35.0}
   if {$inst eq "menu_video_cdc"} {puts "P025 menu mailbox source_count=[get_collection_size $held] dest_count=[get_collection_size $dst] max_ns=$limit"}
   set_max_delay -from $held -to $dst $limit
   set_min_delay -from $held -to $dst 0.0
   puts "CDC bundle $inst held=[get_collection_size $held] dst=[get_collection_size $dst] budget=$limit"
  }
 }
 set req [get_registers -nowarn [format {*%s:*|req} $ent]]
 set ack [get_registers -nowarn [format {*%s:*|ack} $ent]]
 foreach_in_collection r [get_registers -nowarn [format {*%s:*|req_sync*} $ent]] {
  if {[regexp {\|req_sync\[0\]$} [get_register_info -name $r]]} {
   puts "P018 first-stage [get_register_info -name $r]"
   set_false_path -from $req -to $r
  }
 }
 foreach_in_collection r [get_registers -nowarn [format {*%s:*|ack_sync*} $ent]] {
  if {[regexp {\|ack_sync\[0\]$} [get_register_info -name $r]]} {
   puts "P018 first-stage [get_register_info -name $r]"
   set_false_path -from $ack -to $r
  }
 }
}
foreach n {ready_h err_h reset_s lock_h audio_lock_h pause_sys block_sys manual_sys} {
 foreach_in_collection r [get_registers -nowarn [format {*toki_pocket_io:io|%s*} $n]] {
  if {[regexp {\[0\]$} [get_register_info -name $r]]} {
   puts "P018 first-stage [get_register_info -name $r]"
   set_false_path -to $r
  }
 }
}

# P020: scoped Gray pointer and two-stage scalar CDC constraints.
# Gray FIFO pointers each change one bit on every source edge.
# Bound both buses well below their own source-clock period; max delay
# also provides a conservative per-bit skew bound for this first stage.
foreach {src_name dst_name budget} {wg w1 12.0 rg r1 14.0} {
 set src [get_registers -nowarn [format {*toki_pocket_loader:loader|%s*} $src_name]]
 set dst [get_registers -nowarn [format {*toki_pocket_loader:loader|%s*} $dst_name]]
 puts "GRAY $src_name to $dst_name source_count=[get_collection_size $src] dest_count=[get_collection_size $dst] max_ns=$budget"
 if {[get_collection_size $src]!=11 || [get_collection_size $dst]!=11} {error "Gray pointer width mismatch"}
 set_max_delay -from $src -to $dst $budget
 set_min_delay -from $src -to $dst 0.0
}
# Scalar two-stage synchronizers: exclude only asynchronous launch
# to first stage, never the downstream synchronous stage-to-stage path.
foreach {entity src_name dst_name} {toki_pocket_loader:loader finish fin1 toki_pocket_loader:loader host_error err1 toki_pocket_score_runtime:scores sys_wait wait_h toki_pocket_score_runtime:scores ack ack_s} {
 set src [get_registers -nowarn [format {*%s|%s} $entity $src_name]]
 set matched 0
 if {[get_collection_size $src]!=1} {error "Scalar CDC source not unique: $entity $src_name"}
 foreach_in_collection dst [get_registers -nowarn [format {*%s|%s*} $entity $dst_name]] {
  set n [get_register_info -name $dst]
  if {[string equal [lindex [split $n |] end] $dst_name] || [regexp {\[0\]$} $n]} {
   incr matched
   puts "ASYNC scalar $src_name to $n"
   set_false_path -from $src -to $dst
  }
 }
 if {$matched!=1} {error "Scalar CDC destination not unique: $entity $dst_name"}
}
