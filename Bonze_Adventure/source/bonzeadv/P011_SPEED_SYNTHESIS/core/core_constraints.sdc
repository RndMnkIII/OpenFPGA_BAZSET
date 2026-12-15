# P002 preliminary CDC budgets. No TimeQuest or physical timing signoff.
# APF apf_constraints.sdc derives PLL clocks, then reads this project-local file.
set_clock_groups -asynchronous -group [get_clocks bridge_spiclk] -group [get_clocks clk_74a] -group [get_clocks clk_74b]
derive_clock_uncertainty

# Coherent mailbox: source is held until acknowledgment. The destination
# waits two sync stages and an extra capture cycle. Preserve explicit delay
# budgets on the bundled data rather than declaring the whole mailbox false.
foreach {inst expected max_ns} {audio_link 32 35.0 debug_link 26 20.0 link 18 20.0} {
 set held [get_registers -nowarn [format {*asuka_pocket_mailbox:%s|held*} $inst]]
 set dst [get_registers -nowarn [format {*asuka_pocket_mailbox:%s|dst_data*} $inst]]
 puts "P002 mailbox $inst expected_bundle_width=$expected held=[get_collection_size $held] dst=[get_collection_size $dst] limit=$max_ns"
 if {[get_collection_size $held] && [get_collection_size $dst]} {
  set_max_delay -from $held -to $dst $max_ns
  set_min_delay -from $held -to $dst 0.0
 }
}
foreach {source sync} {req req_sync ack ack_sync} {
 set src [get_registers -nowarn [format {*asuka_pocket_mailbox:*|%s} $source]]
 foreach_in_collection q [get_registers -nowarn [format {*asuka_pocket_mailbox:*|%s*} $sync]] {
  if {[regexp {\[0\]$} [get_register_info -name $q]]} {
   puts "P002 mailbox synchronizer [get_register_info -name $q]"
   if {[get_collection_size $src]} {set_false_path -from $src -to $q}
  }
 }
}

# Loader AW=10: two 11-bit Gray pointer buses. Explicit tight path/skew
# proxy budgets to the first stage only; second-stage register timing remains.
foreach {src_name dst_name budget} {wg w1 12.0 rg r1 14.0} {
 set src [get_registers -nowarn [format {*asuka_pocket_host_loader:loader|%s*} $src_name]]
 set dst [get_registers -nowarn [format {*asuka_pocket_host_loader:loader|%s*} $dst_name]]
 puts "P002 Gray $src_name->$dst_name source_count=[get_collection_size $src] dest_count=[get_collection_size $dst] expected=11 max_ns=$budget"
 if {[get_collection_size $src] && [get_collection_size $dst]} {
  set_max_delay -from $src -to $dst $budget
  set_min_delay -from $src -to $dst 0.0
 }
}
# Narrow scalar crossings: avoid a blanket false path between the game
# and host clocks, since it would also mask the Gray/bundled-data budgets.
foreach {entity source first} {asuka_pocket_host_loader:loader finish fin1 asuka_pocket_host_loader:loader host_error err1} {
 set src [get_registers -nowarn [format {*%s|%s} $entity $source]]
 set dst [get_registers -nowarn [format {*%s|%s} $entity $first]]
 if {[get_collection_size $src] && [get_collection_size $dst]} {set_false_path -from $src -to $dst}
}
# No invented input/output delays: actual SDRAM/SRAM/APF timing constraints,
# matched collection counts and PLL phase must be checked on target later.

# P009: exact first-stage scalar CDC endpoints identified by P008 fitted path reports.
# Bound async signal flight times without testing arbitrary PLL phase relationships.
# No exception to second-stage synchronizers, same-domain game paths, mailbox data or Gray buses.
set p009_game [get_clocks -nowarn {*game_pll*general*0*divclk}]
set p009_host [get_clocks clk_74a]
# P010: TimeQuest iteration yields node handles, not collections.
foreach {pattern src bound} {
    {*core_top:ic|rom_ready_sync*} game 12.0
    {*core_top:ic|rom_error_sync*} game 12.0
    {*core_top:ic|host_running_sync*} host 14.0
} {
 set matches [get_registers -nowarn $pattern]
 set n 0
 foreach_in_collection q $matches {
  if {[regexp {\[0\]$} [get_register_info -name $q]]} {incr n}
 }
 puts "P010 scalar first stage $pattern count=$n"
 if {$n != 1} {error "P010 first-stage cardinality mismatch: $pattern count=$n"}
 set from [set p009_$src]
 foreach_in_collection q $matches {
  if {[regexp {\[0\]$} [get_register_info -name $q]]} {
   set_max_delay -from $from -to $q $bound
   set_min_delay -from $from -to $q 0.0
  }
 }
}
set p009_err [get_registers -nowarn {*asuka_pocket_host_stream:host_stream|err1}]
puts "P009 host error first stage count=[get_collection_size $p009_err]"
if {[get_collection_size $p009_err] == 1} {
 set_max_delay -from $p009_host -to $p009_err 14.0
 set_min_delay -from $p009_host -to $p009_err 0.0
}
# These five flops receive only async assertion from session_reset, with data
# input fed by constants or preceding LOCAL host-clock flops. Their async
# recovery relationship to the game clock is not meaningful. Keep local
# reset-pipe data timing and downstream reset recovery/removal intact.
foreach {pattern expected} {
 {*asuka_pocket_platform:platform|host_ready_pipe*} 3
 {*asuka_pocket_host_loader:loader|host_reset_pipe*} 2
} {
 set dest [get_registers -nowarn $pattern]
 puts "P009 async reset-release pipe $pattern count=[get_collection_size $dest] expected=$expected"
 if {[get_collection_size $dest] == $expected} {
  set_false_path -from $p009_game -to $dest
 }
}
