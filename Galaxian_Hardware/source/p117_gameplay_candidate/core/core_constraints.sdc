derive_clock_uncertainty
proc p077_match {pattern} {
 set r [get_registers -nowarn $pattern]
 if {[get_collection_size $r] == 0} {puts "P077 REVIEW missing register: $pattern"}
 return $r
}
proc p077_pair {src dst} {
 set a [p077_match $src]; set b [p077_match $dst]
 if {[get_collection_size $a] && [get_collection_size $b]} {set_false_path -from $a -to $b}
}
p077_pair {*|bazset_pcm_mailbox:*|req} {*|bazset_pcm_mailbox:*|req_1}
p077_pair {*|bazset_pcm_mailbox:*|ack} {*|bazset_pcm_mailbox:*|ack_1}
set a [p077_match {*|bazset_pcm_mailbox:*|held*}]
set b [p077_match {*|bazset_pcm_mailbox:*|dst_data*}]
if {[get_collection_size $a] && [get_collection_size $b]} {
 set_max_delay -from $a -to $b 10.0
 set_min_delay -from $a -to $b 0.0
}
p077_pair {*|bazset_p005_boot:*|run_permission} {*|bazset_p005_endpoint:*|run_m}
p077_pair {*|bazset_direct_main_ingress:*|req} {*|bazset_direct_main_ingress:*|req_m}
p077_pair {*|bazset_direct_main_ingress:*|ack} {*|bazset_direct_main_ingress:*|ack_m}
p077_pair {*|bazset_direct_main_ingress:*|ok} {*|bazset_direct_main_ingress:*|ok_m}
# Header bytes held for entire verification; do not cut the bundled paths.
# Review STA after mapping; no blanket clock group exclusions.

# Bundled header is written before payload, then held until synchronized ack.
# Capture after req_m/req_s; the physical max-delay is far shorter than
# two system clock cycles and the entire payload interval.
set p116_hdr_src [get_registers -nowarn [list \
 {*|bazset_direct_main_ingress:host|header_profile*} \
 {*|bazset_direct_main_ingress:host|header_ctl*} \
 {*|bazset_direct_main_ingress:host|hlen1_packed*} \
 {*|bazset_direct_main_ingress:host|htotal_packed*} \
 {*|bazset_direct_main_ingress:host|hdr_crc*} \
 {*|bazset_direct_main_ingress:host|hcrc*}]]
set p116_hdr_dst [get_registers -nowarn {*|bazset_direct_main_ingress:host|sys_header_mailbox*}]
puts "P116 bundled header source count [get_collection_size $p116_hdr_src], destination count [get_collection_size $p116_hdr_dst]"
if {[get_collection_size $p116_hdr_src] && [get_collection_size $p116_hdr_dst]} {
 set_max_delay -from $p116_hdr_src -to $p116_hdr_dst 10.0
 set_min_delay -from $p116_hdr_src -to $p116_hdr_dst 0.0
} else {
 puts "P116 ERROR: header bundle registers unavailable; verify fitter names"
}


# Asynchronous assertion into ingress hold synchronizer: only the
# registered host disallow and reset-stage producers feed its preset.
# The same-clock hold_meta->hold_sync data path remains timed.
set hold_src [get_registers -nowarn [list {*|bazset_direct_main_ingress:host|host_hold*} {*|bazset_direct_main_ingress:host|hr2*} {*|bazset_direct_main_ingress:host|sr2*}]]
set hold_dst [get_registers -nowarn [list {*|bazset_direct_main_ingress:host|hold_meta*} {*|bazset_direct_main_ingress:host|hold_sync*}]]
if {[get_collection_size $hold_src] && [get_collection_size $hold_dst]} {
 set_false_path -from $hold_src -to $hold_dst
}

# P117: only cross-domain async assertion into the two reset-release chains.
# Both stages preset high; first D=0, second D=first. The release is local.
# Opposite-clock recovery is inherently asynchronous; keep all same-clock,
# data, synchronizer stage-to-stage and unrelated timing paths timed.
set p117_host_async [get_registers -nowarn {*|bazset_pcm_mailbox:crossing|bazset_reset_release:dr_sync|sync?2?}]
set p117_sys_async [get_registers -nowarn {*|bazset_pcm_mailbox:crossing|bazset_reset_release:sr_sync|sync?2?}]
set p117_hr [get_registers -nowarn [list {*|bazset_direct_main_ingress:host|hr1} {*|bazset_direct_main_ingress:host|hr2}]]
set p117_sr [get_registers -nowarn [list {*|bazset_direct_main_ingress:host|sr1} {*|bazset_direct_main_ingress:host|sr2}]]
puts "P117 reset source/dest counts [get_collection_size $p117_host_async] [get_collection_size $p117_hr] / [get_collection_size $p117_sys_async] [get_collection_size $p117_sr]"
if {[get_collection_size $p117_host_async]==1 && [get_collection_size $p117_hr]==2 && [get_collection_size $p117_sys_async]==1 && [get_collection_size $p117_sr]==2} {
 set_false_path -from $p117_host_async -to $p117_hr
 set_false_path -from $p117_sys_async -to $p117_sr
} else { puts "P117 ERROR: reset synchronizer constraint did not resolve exactly; review STA" }

