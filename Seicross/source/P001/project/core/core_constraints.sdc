# P014: retain SDK primary and derived PLL clocks; no blanket async-clock cut.
derive_clock_uncertainty
proc qix_bound {src dst ns} {
    set s [get_registers $src]
    set d [get_registers $dst]
    if {[get_collection_size $s] == 0 || [get_collection_size $d] == 0} {
        post_message -type warning "QIX CDC endpoint missing/optimized: $src -> $dst"
        return
    }
    set_max_delay -from $s -to $d $ns
    set_min_delay -from $s -to $d -5.0
}
foreach {box ns} {key_mail 12.0 sample_mail 20.0} {
    set p [format "*|arcade_av_mailbox:%s|" $box]
    qix_bound [format {%sheld[*]} $p] [format {%sdst_data[*]} $p] $ns
    qix_bound [format {%sreq} $p] [format {%sreq_sync[0]} $p] 12.0
    qix_bound [format {%sack} $p] [format {%sack_sync[0]} $p] 12.0
}
qix_bound {*|arcade_apf_loader:transport|wg[*]} {*|arcade_apf_loader:transport|w1[*]} 12.0
qix_bound {*|arcade_apf_loader:transport|rg[*]} {*|arcade_apf_loader:transport|r1[*]} 12.0
qix_bound {*|arcade_apf_loader:transport|finish} {*|arcade_apf_loader:transport|fin1} 12.0
qix_bound {*|arcade_apf_loader:transport|host_error} {*|arcade_apf_loader:transport|err1} 12.0
qix_bound {*|rx_byte[*]} {*|rx_byte_1[*]} 12.0
qix_bound {*|rx_byte_done} {*|synch_3:s03|stage_1[0]} 12.0
# Remaining status/async-reset endpoint timing audited from actual mapped netlist.


# P015: first-stage CDC endpoints, bounded rather than blanket clock cuts.
qix_bound {*|arcade_slot_session:session|release_pipe[2]} {*|pocket_apf_bus_boundary:bus|run_h[0]} 12.0
qix_bound {*|arcade_stream_guard:guard|loaded} {*|arcade_slot_session:session|ld[0]} 12.0
qix_bound {*|arcade_stream_guard:guard|failed} {*|arcade_slot_session:session|fl[0]} 12.0
qix_bound {*|arcade_apf_boot_guard:boot|err_sync[1]} {*|arcade_slot_session:session|fl[0]} 12.0
qix_bound {*|arcade_apf_loader:transport|host_error} {*|arcade_apf_boot_guard:boot|err_sync[0]} 12.0
proc qix_host_first {dst} {
    set d [get_registers $dst]
    if {[get_collection_size $d] != 0} {
        set_max_delay -from [get_clocks clk_74a] -to $d 12.0
        set_min_delay -from [get_clocks clk_74a] -to $d -5.0
    }
}
foreach target {{*|arcade_slot_session:session|grant_sync[0]} {*|arcade_slot_session:session|admitted_sync[0]} {*|arcade_slot_session:session|fault_sync[0]} {*|arcade_slot_session:session|exit_sync[0]} {*|arcade_slot_session:session|detail_meta[*]} {*|arcade_slot_session:session|host_completed_sync[0]}} {qix_host_first $target}
# Async assertion / local multi-stage deassertion: only the intentional reset
# chains, not the downstream destination logic, are exempt from async recovery.
set por [get_registers {*|pocket_clock_bank:clock_bank|por[15]}]
foreach target {{*|arcade_reset_release:*|sync[*]} {*|arcade_apf_loader:transport|sys_reset_pipe[*]} {*|arcade_av_mailbox:*|dr[*]} {*|arcade_av_mailbox:*|sr[*]} {*|arcade_pcm_bridge:audio|release_sync[*]}} {
    set d [get_registers $target]
    if {[get_collection_size $por] && [get_collection_size $d]} {set_false_path -from $por -to $d}
}
set r [get_registers {*|arcade_slot_session:session|release_pipe[2]}]
set a [get_registers {*|arcade_pcm_bridge:audio|release_sync[*]}]
if {[get_collection_size $r] && [get_collection_size $a]} {set_false_path -from $r -to $a}
set c [get_registers {*|arcade_slot_session:session|clock_lost}]
set h [get_registers {*|arcade_reset_release:hold_guard|sync[*]}]
if {[get_collection_size $c] && [get_collection_size $h]} {set_false_path -from $c -to $h}
# Synchronous reset fanout and all second stages remain timed.

# P015 signoff: asynchronous assertion from the I/O-domain local POR into
# the intentional two-flop audio reset release chain. Downstream serializer
# recovery remains timed from release_sync[1] in the audio clock domain.
set syspor [get_registers {*|pocket_io_boundary:boundary|arcade_reset_release:sys_por|sync[2]}]
if {[get_collection_size $syspor] != 1 || [get_collection_size $a] != 2} {post_message -type error "QIX audio reset CDC endpoints unexpected"} else {set_false_path -from $syspor -to $a}
