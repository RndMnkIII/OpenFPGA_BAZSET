# Pac-Man P004. Private-test timing constraints for Quartus 17.0.
# Every exception below names one specific crossing; no clock groups are used.
create_clock -name clk_74a -period 13.468 [get_ports clk_74a]
create_clock -name clk_74b -period 13.468 [get_ports clk_74b]
create_clock -name bridge_spiclk -period 13.468 [get_ports bridge_spiclk]
derive_pll_clocks
derive_clock_uncertainty

# 1. First flop of each two-flop control synchronizer, for paths arriving from
# the named foreign clock only. Quartus merges equivalent source flops, so the
# source is given by clock. Stage 1 to 2 and same-clock paths stay timed.
set P4_VID [get_clocks {*video_pll*divclk}]
set P4_AUD [get_clocks {*audio_pll*divclk}]
set P4_SYS [get_clocks clk_74a]
proc p4_sync {src dst} {
    set d [get_registers -nowarn $dst]
    post_message -type info "P004_SDC sync -> $dst : [get_collection_size $d]"
    if {[get_collection_size $d] > 0} { set_false_path -from $src -to $d }
}
foreach {s d} {req_dst1 AUD src_up_dst1 AUD ack_src1 VID dst_up_src1 VID} {
    p4_sync [expr {$d eq "AUD" ? $P4_VID : $P4_AUD}] "*bf_cdc_mailbox:sample_mailbox|$s*"
}
foreach {s d} {req_dst1 VID src_up_dst1 VID ack_src1 SYS dst_up_src1 SYS} {
    p4_sync [expr {$d eq "VID" ? $P4_SYS : $P4_VID}] "*bf_cdc_mailbox:writes|$s*"
}
p4_sync $P4_AUD {*bf_pcm_cdc:audio_cross|g_session.live_ack1*}
p4_sync $P4_VID {*bf_pcm_cdc:audio_cross|mute1*}
p4_sync $P4_SYS {*bf_pacman_pocket_guest_p002:game|p1_meta*}
p4_sync $P4_SYS {*bf_pacman_pocket_guest_p002:game|p2_meta*}

# 2. Held data buses. Source data is stable until acknowledged and is captured
# only after a two-flop request, so bound the delay below one destination
# period (audio 81.359 ns, game 20.345 ns). Hold is met by the protocol.
proc p4_bus {mb ns} {
    set s [get_registers -nowarn "$mb|src_hold*"]
    set d [get_registers -nowarn "$mb|dst_data*"]
    post_message -type info "P004_SDC bus $mb : [get_collection_size $s]/[get_collection_size $d]"
    if {[get_collection_size $s] > 0 && [get_collection_size $d] > 0} {
        set_max_delay -from $s -to $d $ns
        set_false_path -hold -from $s -to $d
    }
}
p4_bus {*bf_cdc_mailbox:sample_mailbox} 60.0
p4_bus {*bf_cdc_mailbox:writes} 18.0

# 3. Asynchronous clears of reset synchronizers in the game and audio domains
# that are asserted from clk_74a. clk_74a-to-clk_74a resets stay timed.
foreach r {*bf_reset_sync:gr|* *bf_reset_sync:ar|* *bf_reset_sync:run_release|* *bf_reset_sync:dreset|*
           *bf_pcm_cdc:audio_cross|bf_reset_sync:* *bf_cdc_mailbox:sample_mailbox|bf_reset_sync:*
           *bf_cdc_mailbox:writes|bf_reset_sync:dst_release|*} {
    set d [get_registers -nowarn $r]
    post_message -type info "P004_SDC reset $r : [get_collection_size $d]"
    if {[get_collection_size $d] > 0} { set_false_path -from [get_clocks clk_74a] -to $d }
}
