# P005 post-MAP CDC inventory: read-only, no automatic invocation.
# Call after a separately authorized TimeQuest timing netlist is available:
# source tools/discover_p005_cdc_endpoints.tcl
# expro02_discover_p005_cdc
# This prints exact source-expected logical names, physical selector counts,
# and all missing/ambiguous endpoints. It does not install any constraint.
proc p005_cdc_endpoint {tag hier leaf bits} {
    upvar 1 logical logical physical physical bad bad
    set prefix "$hier|$leaf"
    if {$hier eq ""} {set prefix $leaf}
    set count 0
    set total [llength $bits]
    set phys 0
    foreach bit $bits {
        set name $prefix
        if {$bit ne "scalar"} {append name [format {[%d]} $bit]}
        set hits {}
        # Exact or hierarchy-root suffix; no partial register-name match.
        foreach k [array names logical] {
            if {$k eq $name || [string range $k end-[string length $name] end] eq "|$name"} {
                foreach id $logical($k) {lappend hits [list $k $id]}
            }
        }
        if {[llength $hits]!=1} {
            puts "P005_CDC_MISMATCH $tag expected=$name count=[llength $hits] hits=$hits"
            incr bad
            continue
        }
        incr count
        set k [lindex [lindex $hits 0] 0]
        # Inventory physical names exactly, and separately report TimeQuest's
        # get_registers selector expansion (may include optimized duplicates).
        set n_exact 0
        if {[info exists physical($k)]} {set n_exact [llength $physical($k)]}
        set expanded [get_registers -nowarn $k]
        set n_expanded [get_collection_size $expanded]
        set expanded_names {}
        foreach_in_collection id $expanded {lappend expanded_names [get_register_info -name $id]}
        puts "P005_CDC_NAME $tag bit=$bit actual=$k exact_physical=$n_exact selector_physical=$n_expanded selector_names=$expanded_names"
        if {$n_exact<1 || $n_expanded<1 || [lsearch -exact $expanded_names $k]<0} {
            puts "P005_CDC_MISMATCH unable to resolve representative $k"
            incr bad
        }
        # Expansion >1 is not permission to constrain all matches: audit every
        # duplicate alias by connectivity and explicitly bind in a successor.
        if {$n_expanded!=$n_exact} {puts "P005_CDC_REVIEW duplicate/selector expansion $k"}
        incr phys $n_expanded
    }
    puts "P005_CDC_GROUP $tag logical=$count/$total physical_selector_total=$phys"
}
proc expro02_discover_p005_cdc {} {
    array set logical {}
    array set physical {}
    set bad 0
    foreach_in_collection id [get_registers -no_duplicates -nowarn {*} ] {
        lappend logical([get_register_info -name $id]) $id
    }
    foreach_in_collection id [get_registers -nowarn {*} ] {
        lappend physical([get_register_info -name $id]) $id
    }
    puts "P005_CDC_COUNTS logical_names=[array size logical] actual_names=[array size physical]"
    # MAP Info(12128) elaborated paths and RTL leaves. These are expected
    # logical names, NOT yet verified TimeQuest names. Renames/merges need review.
    set ld {core_top:ic|expro02_pocket_apf:loader}
    set cm {core_top:ic|expro02_pocket_controls:controls|expro02_pocket_controls_mailbox:pad_mail}
    set ctl {core_top:ic|expro02_pocket_controls:controls}
    set av {core_top:ic|expro02_pocket_av:av}
    set clk {core_top:ic|expro02_pocket_clocks:clocks}
    set sd {core_top:ic|expro02_pocket_sdram:sdram}
    set spi {io_bridge_peripheral:ibs}
    set pad {io_pad_controller:ipm}
    set s {scalar}
    set b2 {0 1}
    set b8 {0 1 2 3 4 5 6 7}
    set b9 {0 1 2 3 4 5 6 7 8}
    set b16 {0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15}
    foreach leaf {head_gray head_m head_s tail_gray tail_m tail_s} {
        p005_cdc_endpoint "fifo/$leaf" $ld $leaf $b9
    }
    foreach leaf {start_seq end_seq run_request dip_req start_ack end_ack dip_ack clock_lost} {
        p005_cdc_endpoint "loader/$leaf" $ld $leaf $s
    }
    foreach leaf {host_rel sys_rel start_s end_s run_s dip_req_s start_ack_h end_ack_h dip_ack_h boot_h ready_h setup_h board_fault_h running_h clock_h clock_s stream_fault_s} {
        p005_cdc_endpoint "loader/$leaf" $ld $leaf $b2
    }
    p005_cdc_endpoint loader/dip_held $ld dip_held {0 1 2 3 4 5 6 7 16 17 18 19 20 21 22 23}
    p005_cdc_endpoint loader/dip_held_mask $ld dip_held_mask $b2
    foreach leaf {dip1_data dip2_data} {p005_cdc_endpoint "loader/$leaf" $ld $leaf $b8}
    foreach leaf {dip1_wr dip2_wr} {p005_cdc_endpoint "loader/$leaf" $ld $leaf $s}
    foreach leaf {payload dst_data} {
        p005_cdc_endpoint "controls/$leaf" $cm $leaf {0 1 2 3 4 5 6 7 8 9 14 15 16 17 18 19 20 21 22 23 30 31}
    }
    foreach leaf {offer ack} {p005_cdc_endpoint "controls/$leaf" $cm $leaf $s}
    foreach leaf {offer_sync ack_sync src_release dst_release} {p005_cdc_endpoint "controls/$leaf" $cm $leaf $b2}
    p005_cdc_endpoint controls/pause $ctl pause $s
    foreach leaf {audio_payload latest_pcm left_shift right_shift} {
        p005_cdc_endpoint "audio/$leaf" $av $leaf $b16
    }
    foreach leaf {req_tgl req_meta req_sync ack_tgl ack_meta ack_sync mute_meta mute_sync audio_reset_meta audio_reset audio_lrck audio_dac} {
        p005_cdc_endpoint "audio/$leaf" $av $leaf $s
    }
    p005_cdc_endpoint video/rgb $av video_rgb {0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23}
    foreach leaf {video_de video_skip video_vs video_hs} {p005_cdc_endpoint "video/$leaf" $av $leaf $s}
    p005_cdc_endpoint reset/apf_por $clk por $b16
    p005_cdc_endpoint reset/board_pipe $clk board_reset_pipe {0 1 2 3}
    p005_cdc_endpoint reset/sdram_cold_pipe $sd cold_pipe $b2
    foreach i {0 1} {
        set ps "core_top:ic|expro02_pocket_psram_phy:ps$i"
        foreach leaf {reset_meta reset_sync clk_run clock_run_meta clock_run_sync clk_gate} {
            p005_cdc_endpoint "psram$i/$leaf" $ps $leaf $s
        }
    }
    p005_cdc_endpoint apf/reset_n {} reset_n $s
    foreach leaf {rx_byte rx_byte_1 rx_byte_2} {p005_cdc_endpoint "spi/$leaf" $spi $leaf $b8}
    foreach leaf {rx_byte_done rx_byte_done_r_1 rx_byte_done_r_2} {p005_cdc_endpoint "spi/$leaf" $spi $leaf $s}
    foreach pair [list [list $spi s00] [list $spi s02] [list $spi s03] [list $pad s00] [list $pad s01]] {
        set h "[lindex $pair 0]|synch_3:[lindex $pair 1]"
        foreach leaf {stage_1 stage_2 o} {p005_cdc_endpoint "apf/$h/$leaf" $h $leaf $s}
    }
    # Stage 3 exists only where optional rising/falling edge ports remain used.
    foreach pair [list [list $spi s02] [list $spi s03] [list $pad s01]] {
        set h "[lindex $pair 0]|synch_3:[lindex $pair 1]"
        p005_cdc_endpoint "apf/$h/stage_3" $h stage_3 $s
    }
    # Composite clock-ok/readiness/fault signals need exact fan-in connectivity,
    # not invented source-register matches; ports require physical clock audit.
    foreach p {bridge_spiss bridge_spiclk bridge_spimosi bridge_spimiso bridge_1wire scal_audmclk scal_auddac scal_audlrck scal_clk scal_de scal_skip scal_vs scal_hs} {
        set col [get_ports -nowarn $p]
        set n [get_collection_size $col]
        puts "P005_CDC_PORT $p count=$n"
        if {$n!=1} {incr bad}
    }
    puts "P005_CDC_DISCOVERY_EXPECTATION_MISMATCHES $bad"
    puts "P005_CDC_DISCOVERY NOT timing closure; review duplicate aliases, actual clock edges, path connectivity, constraints and recovery/removal."
    if {$bad!=0} {error "P005_CDC_REVIEW missing/ambiguous expected mapped endpoints"}
}

