# Pack n Bang Bang Pocket: independent APF bridge clock domains.
# Keep all related PLL clocks timed. No blanket cuts between game clocks.
set_clock_groups -asynchronous -group [get_clocks bridge_spiclk] -group [get_clocks clk_74a] -group [get_clocks clk_74b]
derive_clock_uncertainty
# Gray buses: constrain both directions below their source periods.
foreach {src dst limit} {wg w1 12.0 rg r1 18.0} {
 set a [get_registers -nowarn [format {*packbang_pocket_loader:loader|%s*} $src]]
 set b [get_registers -nowarn [format {*packbang_pocket_loader:loader|%s*} $dst]]
 puts "PACKBANG GRAY $src to $dst source=[get_collection_size $a] dest=[get_collection_size $b]"
 if {[get_collection_size $a]!=11 || [get_collection_size $b]!=11} {error "PACKBANG Gray endpoint width mismatch"}
 set_max_delay -from $a -to $b $limit
 set_min_delay -from $a -to $b 0.0
}
# Stable data held until acknowledged: bound each bundle separately.
foreach {inst width budget} {pads 22 20.0 pcm_mail 16 35.0 debug_mail 32 20.0} {
 set held [get_registers -nowarn [format {*packbang_pocket_mailbox:%s|held*} $inst]]
 set dst [get_registers -nowarn [format {*packbang_pocket_mailbox:%s|dst_data*} $inst]]
 set n [get_collection_size $held]
 set m [get_collection_size $dst]
 puts "PACKBANG MAILBOX $inst held=$n dest=$m nominal=$width max_ns=$budget"
 # Optimized constant bits or unused inputs can reduce the physical count.
 if {!$n || !$m || $n>$width || $m>$width} {error "PACKBANG mailbox endpoints invalid: $inst"}
 set_max_delay -from $held -to $dst $budget
 set_min_delay -from $held -to $dst 0.0
 foreach {src sync} {req req_sync ack ack_sync} {
  set a [get_registers -nowarn [format {*packbang_pocket_mailbox:%s|%s} $inst $src]]
  set count 0
  foreach_in_collection b [get_registers -nowarn [format {*packbang_pocket_mailbox:%s|%s*} $inst $sync]] {
   if {[regexp {\[0\]$} [get_register_info -name $b]]} {incr count;set_false_path -from $a -to $b}
  }
  if {[get_collection_size $a]!=1 || $count!=1} {error "PACKBANG mailbox synchronizer mismatch $inst $sync"}
 }
}
# Only first stages of scalar CDC chains; leave second stages timed.
foreach {entity sync} {packbang_pocket_loader:loader close1 packbang_pocket_loader:loader err1 packbang_pocket_system:game mem_h packbang_pocket_system:game rom_h packbang_pocket_system:game err_h packbang_pocket_system:game run_s} {
 set count 0
 foreach_in_collection b [get_registers -nowarn [format {*%s|%s*} $entity $sync]] {
  set n [get_register_info -name $b]
  if {[string equal [lindex [split $n |] end] $sync] || [regexp {\[0\]$} $n]} {incr count;set_false_path -to $b}
 }
 puts "PACKBANG scalar $entity $sync first-stage=$count"
 if {$count!=1} {error "PACKBANG scalar CDC endpoint mismatch"}
}
# SRAM and mobile SDRAM external board timing still require fitted I/O
# and physical qualification; no fabricated input/output delay constraints.


# Raw host POR only asserts explicitly enumerated asynchronous reset conditioners.
# All local reset distribution and related SYS/FAST timing remain timed.
set por [get_registers -nowarn {*core_top:ic|por*}]
if {[get_collection_size $por]!=8} {error "P002 POR source count mismatch"}
set reset_endpoints 0
foreach {pattern expected} {
 {*packbang_pocket_reset_sync:*|pipe*} 12
 {*packbang_pocket_loader:loader|hr*} 2
 {*packbang_pocket_loader:loader|sr*} 2
 {*packbang_pocket_mailbox:*|rs*} 6
 {*packbang_pocket_mailbox:*|rd*} 6
 {*berlinwall_mister_rom0_sdram:*|sys_lock_pipe*} 3
 {*berlinwall_mister_rom0_sdram:*|fast_lock_pipe*} 3
} {
 set dest [get_registers -nowarn $pattern]
 puts "P002 reset scope $pattern count=[get_collection_size $dest]"
 # Equivalent pipes can merge; count only fitted explicitly named endpoints.
 set n [get_collection_size $dest]
 if {$n>$expected} {error "P002 reset scope mismatch"}
 if {$n>0} {incr reset_endpoints $n; set_false_path -from $por -to $dest}
}
puts "P002 reset scoped-total=$reset_endpoints"
if {$reset_endpoints<6} {error "P002 reset scope incomplete"}
