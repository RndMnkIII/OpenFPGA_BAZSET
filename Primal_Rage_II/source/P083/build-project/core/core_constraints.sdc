# PR2 P015 CANDIDATE -- REPLACES P014 core/core_constraints.sdc.
# Source from the APF framework after create_clock and derive_pll_clocks.
# Never import the old PSRAM generated clocks as well: that would duplicate them.
# No whole-clock-domain cuts. Related 1x/2x/3x and PSRAM phase paths remain timed.
# Board delays are engineering bounds, not measurements or a timing-closure claim.
# CL3 SDRAM: AS4C32M16MSA-6 timing, assumed per-leg board flight 0..0.5ns.
# PSRAM: reviewed local 101.6064MHz FULL_RATE(1) SLOW_DIV(3) READ_PIPE(0)
# OUT_REG(1) LATENCY(6) profile and 4716ps output phase; verify actual PLL/STA.
# APF output receiver setup/hold below are explicitly diagnostic assumptions.
# This is an uncompiled candidate. Every scope must be audited on fitted netlist.
# Map-only missing collections may be deferred; fitter/STA cannot silently drop them.
proc pr2_candidate_problem {msg} {
    set tool ""
    if {[info exists ::TimeQuestInfo(nameofexecutable)]} {
        set tool $::TimeQuestInfo(nameofexecutable)
    } elseif {[info exists ::quartus(nameofexecutable)]} {
        set tool $::quartus(nameofexecutable)
    }
    if {[string match *quartus_map* $tool]} {
        puts "PR2_CANDIDATE_MAP_DEFER $msg"
        return
    }
    error "PR2_CANDIDATE_SCOPE $msg"
}
proc pr2_expect {collection count label} {
    if {[get_collection_size $collection]!=$count} {
        pr2_candidate_problem "$label expected $count got [get_collection_size $collection]"
        return 0
    }
    return 1
}
proc pr2_nonempty {collection label} {
    if {[get_collection_size $collection]<1} {
        pr2_candidate_problem "$label empty"
        return 0
    }
    return 1
}
proc pr2_clock_target {clock} {
    set targets ""
    foreach_in_collection c $clock {
        set targets [get_clock_info -targets $c]
    }
    return $targets
}
proc pr2_period {clock} {
    foreach_in_collection c $clock {
        return [get_clock_info -period $c]
    }
}
proc pr2_phase {clock} {
    foreach_in_collection c $clock {
        return [lindex [get_clock_info -waveform $c] 0]
    }
}
# A clock-domain launch to an explicitly scoped first-stage receiver only.
# Local synchronous reset and all subsequent stages are deliberately still timed.
proc pr2_meta_cut {launch pattern label expected} {
    set dest [get_registers -nowarn $pattern]
    if {$expected<0} {
        if {![pr2_nonempty $dest $label]} {return}
    } elseif {![pr2_expect $dest $expected $label]} {return}
    set_false_path -from $launch -to $dest
    puts "PR2_CANDIDATE_META $label [get_collection_size $dest]"
}
# Keep delay and skew accountability for actual bundled-data buses.
# Do NOT use a false path on Gray pointers or mailbox payloads.
proc pr2_bounds {source dest budget label direct} {
    if {![pr2_nonempty $source "$label source"] || ![pr2_nonempty $dest "$label dest"]} {return}
    set_max_delay -from $source -to $dest $budget
    set_min_delay -from $source -to $dest [expr {-$budget}]
    if {[llength [info commands set_max_skew]]!=0} {
        set_max_skew -from $source -to $dest $budget
    } else {
        puts "PR2_CANDIDATE_UNQUALIFIED $label max-skew command unavailable; independent physical skew audit required"
    }
    # Direct wires can also be independently bounded (reference clean-memory CDC).
    # A payload crossing a logic mux needs postfit get_path_info -data_delay audit.
    if {$direct && [llength [info commands set_net_delay]]!=0} {
        set_net_delay -max -from $source -to $dest $budget
        set_net_delay -min -from $source -to $dest 0
    } elseif {$direct} {
        puts "PR2_CANDIDATE_UNQUALIFIED $label net-delay command unavailable; independent physical flight audit required"
    }
    puts "PR2_CANDIDATE_BUNDLE $label src=[get_collection_size $source] dest=[get_collection_size $dest] max=$budget"
}
# Audio Gray source may legally use binary MSB (identical transition sequence).
# Require every logical bit and a single instance; never substitute lower bits.
proc pr2_audio_gray {pointer} {
    set scope {*|pr2_audio_bridge:sound|}
    set g [format {%s%s_gray[*]*} $scope $pointer]
    set nodes [get_registers -nowarn $g]
    set bits {}
    set owners {}
    foreach_in_collection n $nodes {
        set name [get_node_info -name $n]
        set rx [format {^(.*)\|%s_gray\[([0-6])\](~DUPLICATE[0-9]*|~_Duplicate_[0-9]+)?$} $pointer]
        if {![regexp $rx $name ignored owner bit duplicate]} {
            pr2_candidate_problem "Unknown audio Gray register $name"
            return $nodes
        }
        lappend bits $bit
        lappend owners $owner
    }
    set bits [lsort -integer -unique $bits]
    if {[llength [lsort -unique $owners]]!=1} {
        pr2_candidate_problem "Missing/ambiguous audio Gray owner $pointer"
        return $nodes
    }
    if {$bits eq {0 1 2 3 4 5 6}} {return $nodes}
    if {$bits ne {0 1 2 3 4 5}} {
        pr2_candidate_problem "Missing audio Gray lower bits: $pointer $bits"
        return $nodes
    }
    set alias [format {%s%s_bin[6]*} $scope $pointer]
    set aliases [get_registers -nowarn $alias]
    if {![pr2_nonempty $aliases "$pointer Gray MSB alias"]} {return $nodes}
    foreach_in_collection n $aliases {
        set name [get_node_info -name $n]
        set rx [format {^(.*)\|%s_bin\[6\](~DUPLICATE[0-9]*|~_Duplicate_[0-9]+)?$} $pointer]
        if {![regexp $rx $name ignored owner duplicate] || $owner ne [lindex $owners 0]} {
            pr2_candidate_problem "Unproven audio Gray MSB alias $name"
            return $nodes
        }
    }
    return [get_registers [list $g $alias]]
}
# Explicit mailbox bundle sink scope. Source registers may also feed local
# control logic; do not blanket-override their same-clock fanout.
# P015 holds request/payload/response until closed-loop acknowledgement.
# Payload write path can be entirely pruned by the hard read-only disk option.
proc pr2_mailbox_sinks {source direction} {
    set target_names {}
    foreach_in_collection launch $source {
        set launch_name [get_node_info -name $launch]
        foreach_in_collection out [get_fanouts [get_registers -nowarn [list $launch_name]]] {
            set name [get_node_info -name $out]
            # Local mailbox fanout remains ordinary timing except command capture.
            if {$direction eq "command" && [string match {*|block_cdc_mailbox:transport|host_command*} $name]} {
                lappend target_names $name
                continue
            }
            if {[string match {*|block_cdc_mailbox:transport|*} $name]} {continue}
            # Exact native command bit 32 also gates n_payload_ready to the
            # legacy disk state machine, which is clocked by the SAME clk1.
            # Keep this local path normally timed, not in the CDC bundle.
            if {$direction eq "command" &&
                [string match {*|block_cdc_mailbox:transport|command\[32\]} $launch_name] &&
                [string match {*|pr2_arcade_logic_platform:arcade|legacy_sector_bridge:disk|*} $name]} {
                puts "PR2_CANDIDATE_LOCAL_MAILBOX $launch_name -> $name (clk1)"
                continue
            }
            # The write payload can reach host window memory input registers.
            if {$direction eq "payload" && [string match {*|pr2_multislot_window:window|*} $name]} {
                lappend target_names $name
                continue
            }
            # Response only passes to boot loader, boot-owner or native legacy
            # bridge/EEPROM consumers. Verify actual destination clocks in STA.
            if {$direction eq "response" && ([string match {*|pr2_pull_boot:loader|*} $name] ||
                    [string match {*|pr2_arcade_logic_platform:arcade|*} $name])} {
                lappend target_names $name
                continue
            }
            pr2_candidate_problem "Unreviewed mailbox $direction fanout $launch_name -> $name"
        }
    }
    set target_names [lsort -unique $target_names]
    if {![llength $target_names]} {return [get_registers -nowarn __PR2_EMPTY_COLLECTION__]}
    return [get_registers -nowarn $target_names]
}
# P040: response is a host-held bundle captured in native n_response.
# Do not reuse the old P032 external response endpoint selection. Every
# source bit must reach its corresponding native capture bit, and no other
# sequential endpoints. Allow only known Quartus duplicate names.
proc pr2_response_capture {source} {
    set src_bits {}
    set dst_bits {}
    set names {}
    set owners {}
    set rx {^(.*\|block_cdc_mailbox:transport)\|response\[([0-9]+)\](~DUPLICATE[0-9]*|~_Duplicate_[0-9]+)?$}
    set rd {^(.*\|block_cdc_mailbox:transport)\|n_response\[([0-9]+)\](~DUPLICATE[0-9]*|~_Duplicate_[0-9]+)?$}
    foreach_in_collection launch $source {
        set name [get_node_info -name $launch]
        if {![regexp $rx $name ignored owner bit duplicate] || $bit>33} {
            pr2_candidate_problem "P040 response unknown source $name"
            return
        }
        lappend src_bits $bit
        lappend owners $owner
        set local [get_registers -nowarn [list $name]]
        if {![pr2_expect $local 1 "P040 response exact source $name"]} {return}
        set sinks [get_fanouts $local]
        if {![pr2_nonempty $sinks "P040 response fanout $name"]} {return}
        foreach_in_collection target $sinks {
            set t [get_node_info -name $target]
            if {![regexp $rd $t ignored dest_owner dest_bit duplicate] ||
                $dest_owner ne $owner || $dest_bit!=$bit} {
                pr2_candidate_problem "P040 response unexpected fanout $name -> $t"
                return
            }
            lappend names $t
            lappend dst_bits $dest_bit
        }
    }
    set expected {}
    for {set bit 0} {$bit<34} {incr bit} {lappend expected $bit}
    if {[llength [lsort -unique $owners]]!=1 ||
        [lsort -integer -unique $src_bits] ne $expected ||
        [lsort -integer -unique $dst_bits] ne $expected} {
        pr2_candidate_problem "P040 response missing/ambiguous logical source or destination bits"
        return
    }
    set names [lsort -unique $names]
    set dest [get_registers -nowarn $names]
    if {![pr2_expect $dest [llength $names] "P040 response exact destinations"]} {return}
    # Capture occurs continuously; consumers act only after the two-stage
    # response toggle. Both source (13.468ns) and destination (29.525ns)
    # periods exceed 10ns. All local n_response-to-consumer paths stay timed.
    pr2_bounds $source $dest 10.0 mailbox_response_capture 1
}


# P048_NARROW_CDC. Proof obligations: direct first-stage only, exact matching
# held-register/capture bit pairs; no clock groups or related-clock changes.
proc pr2_p048_names {collection} {
    set names {}
    foreach_in_collection n $collection {lappend names [get_node_info -name $n]}
    return $names
}
proc pr2_p048_first_stage {srcpat metapat syncpat label} {
    set src [get_registers -nowarn $srcpat]
    set meta [get_registers -nowarn $metapat]
    set sync [get_registers -nowarn $syncpat]
    if {![pr2_nonempty $src "$label source"] ||
        ![pr2_expect $meta 1 "$label meta"] ||
        ![pr2_expect $sync 1 "$label sync"]} {return}
    set mn [lindex [pr2_p048_names $meta] 0]
    set sn [lindex [pr2_p048_names $sync] 0]
    set matches {}
    set logical {}
    foreach_in_collection n $src {
        set name [get_node_info -name $n]
        lappend logical [regsub {~DUPLICATE[0-9]*$|~_Duplicate_[0-9]+$} $name {}]
        set one [get_registers -no_duplicates -nowarn [list $name]]
        if {![pr2_expect $one 1 "$label exact source $name"]} {return}
        if {[pr2_p048_names $one] ne [list $name]} {pr2_candidate_problem "$label source identity mismatch"; return}
        if {[lsearch -exact [pr2_p048_names [get_fanouts $one]] $mn]>=0} {lappend matches $name}
    }
    if {[llength [lsort -unique $logical]]!=1 || [llength $matches]!=1 ||
        [lsort -unique [pr2_p048_names [get_fanouts $meta]]] ne [list $sn]} {
        pr2_candidate_problem "$label alias/fanout contract changed: $logical / $matches -> $mn -> $sn"; return
    }
    set name [lindex $matches 0]
    set src [get_registers -no_duplicates -nowarn [list $name]]
    if {![pr2_expect $src 1 "$label feeding source"] || [pr2_p048_names $src] ne [list $name]} {pr2_candidate_problem "$label final source mismatch"; return}
    if {[llength [info commands set_net_delay]]==0} {
        pr2_candidate_problem "$label physical first-stage flight bound unavailable"; return
    }
    set_false_path -from $src -to $meta
    set_net_delay -max -from $src -to $meta 10.0
    puts "PR2_P048_FIRST_STAGE $label $name -> $mn; stage2 remains timed"
}

proc pr2_p048_suffix {name stem} {
    set tail [lindex [split $name |] end]
    set length [string length $stem]
    if {[string range $tail 0 [expr {$length-1}]] ne $stem} {return ""}
    set tail [string range $tail $length end]
    if {![regexp {^(\.[A-Za-z0-9_]+(\[[0-9]+\])?|\[[0-9]+\])$} $tail]} {return ""}
    return $tail
}
proc pr2_p048_held {srcpat dstpat srcstem dststem maxbits label} {
    set src [get_registers -nowarn $srcpat]
    set dst [get_registers -nowarn $dstpat]
    set nsrc [get_collection_size $src]
    set ndst [get_collection_size $dst]
    if {$nsrc<1 || $ndst<1 || $nsrc>4*$maxbits || $ndst>4*$maxbits} {
        pr2_candidate_problem "$label unreasonable physical source/destination count $nsrc/$ndst"; return
    }
    array set sourcebits {}
    array set targetbits {}
    array set sbits {}
    array set tbits {}
    array set drivers {}
    set owners {}
    foreach_in_collection n $src {
        set name [get_node_info -name $n]
        set base [regsub {~DUPLICATE[0-9]*$|~_Duplicate_[0-9]+$} $name {}]
        set bit [pr2_p048_suffix $base $srcstem]
        if {$bit eq "" || [info exists sourcebits($name)]} {pr2_candidate_problem "$label ambiguous source $name"; return}
        lappend owners [join [lrange [split $base |] 0 end-1] |]
        set sourcebits($name) $bit
        set sbits($bit) 1
    }
    foreach_in_collection n $dst {
        set name [get_node_info -name $n]
        set base [regsub {~DUPLICATE[0-9]*$|~_Duplicate_[0-9]+$} $name {}]
        set bit [pr2_p048_suffix $base $dststem]
        if {$bit eq "" || [info exists targetbits($name)] || ![info exists sbits($bit)]} {pr2_candidate_problem "$label target missing same-bit source $name"; return}
        lappend owners [join [lrange [split $base |] 0 end-1] |]
        set targetbits($name) $bit
        set tbits($bit) 1
        set drivers($name) 0
    }
    if {[llength [lsort -unique $owners]]!=1 || [array size sbits]>$maxbits || [array size tbits]>$maxbits} {pr2_candidate_problem "$label logical scope/count mismatch"; return}
    foreach name [array names sourcebits] {
        set one [get_registers -no_duplicates -nowarn [list $name]]
        if {![pr2_expect $one 1 "$label exact source $name"]} {return}
        if {[pr2_p048_names $one] ne [list $name]} {pr2_candidate_problem "$label exact identity mismatch $name"; return}
        foreach out [lsort -unique [pr2_p048_names [get_fanouts $one]]] {
            if {[info exists targetbits($out)]} {
                if {$sourcebits($name) ne $targetbits($out)} {pr2_candidate_problem "$label unexpected crossing $name -> $out"; return}
                incr drivers($out)
            }
        }
    }
    foreach name [array names targetbits] {
        if {$drivers($name)!=1} {pr2_candidate_problem "$label capture $name has $drivers($name) direct physical sources"; return}
    }
    pr2_bounds $src $dst 10.0 $label 1
    puts "PR2_P048_HELD $label $nsrc/$ndst direct physical coverage; logical [array size sbits]/[array size tbits]"
}

proc pr2_apply_candidate {} {
    # Clock creation is owned by the APF framework; only source-qualified
    # generated output-pin clocks are added below.
    set hclk [get_clocks -nowarn clk_74a]
    set clk1 [get_clocks -nowarn {*cpu_pll*general[0]*OUTPUT_COUNTER*divclk}]
    set clk2 [get_clocks -nowarn {*cpu_pll*general[1]*OUTPUT_COUNTER*divclk}]
    set clk3 [get_clocks -nowarn {*cpu_pll*general[2]*OUTPUT_COUNTER*divclk}]
    set psclk [get_clocks -nowarn {*cpu_pll*general[3]*OUTPUT_COUNTER*divclk}]
    set sdrampin [get_clocks -nowarn {*cpu_pll*general[4]*OUTPUT_COUNTER*divclk}]
    set vclk [get_clocks -nowarn {*video_pll*general[0]*OUTPUT_COUNTER*divclk}]
    set v90 [get_clocks -nowarn {*video_pll*general[1]*OUTPUT_COUNTER*divclk}]
    set aclk [get_clocks -nowarn {*audio_pll*general[0]*OUTPUT_COUNTER*divclk}]
    foreach {label c nominal tol} [list hclk $hclk 13.468 0.04 clk1 $clk1 29.5251 0.04 \
        clk2 $clk2 14.76255 0.02 clk3 $clk3 9.8417 0.02 psclk $psclk 9.8417 0.02 sdrampin $sdrampin 9.8417 0.02 \
        vclk $vclk 18.6243 0.05 v90 $v90 18.6243 0.05 aclk $aclk 81.3802 0.1] {
        if {![pr2_expect $c 1 $label]} {return}
        if {abs([pr2_period $c]-$nominal)>$tol} {
            pr2_candidate_problem "$label unexpected period [pr2_period $c]"
            return
        }
    }
    # Guard actual clock family and phase before applying the reviewed I/O edges.
    # Tolerances admit small fractional PLL quantization, not arbitrary ratios.
    if {abs([pr2_period $clk1]-3*[pr2_period $clk3])>0.01 ||
        abs([pr2_period $clk2]*2-3*[pr2_period $clk3])>0.01 ||
        abs([pr2_phase $clk1]-[pr2_phase $clk3])>0.01 ||
        abs([pr2_phase $clk2]-[pr2_phase $clk3])>0.01 ||
        abs([pr2_phase $psclk]-[pr2_phase $clk3]-4.716)>0.12 ||
        abs([pr2_phase $sdrampin]-[pr2_phase $clk3]-0.410)>0.15 ||
        abs([pr2_phase $v90]-[pr2_phase $vclk]-[pr2_period $vclk]/4)>0.12} {
        pr2_candidate_problem "Unexpected PLL family/phase geometry"
        return
    }
    # Native SDRAM: reference pocket_native_sdram_io.tcl pin budget.
    set ssrc [pr2_clock_target $sdrampin]
    set scaps [get_registers -nowarn {*|psx_sdram_ctrl:ctrl|dq_in[*]}]
    set sin [get_ports {dram_dq[*]}]
    set sout [get_ports {dram_a[*] dram_ba[*] dram_dqm[*] dram_dq[*] dram_we_n dram_ras_n dram_cas_n dram_cke}]
    set spin [get_ports dram_clk]
    if {[pr2_expect $ssrc 1 SDRAM_source] && [pr2_expect $scaps 16 SDRAM_capture] &&
        [pr2_expect $sin 16 SDRAM_input] && [pr2_expect $sout 37 SDRAM_output] &&
        [pr2_expect $spin 1 SDRAM_clock_pin]} {
        create_generated_clock -name pr2_native_sdram_chip -source $ssrc -divide_by 1 -invert $spin
        set_input_delay -clock pr2_native_sdram_chip -max 6.5 $sin
        set_input_delay -clock pr2_native_sdram_chip -min 2.5 $sin
        set_output_delay -clock pr2_native_sdram_chip -max 2.5 $sout
        set_output_delay -clock pr2_native_sdram_chip -min -1.5 $sout
        # Delayed physical output clock preserves data capture and ACK pipeline.
        # Setup relation from previous beat nominally 14.352ns, normal hold retained.
        # Verify actual pin setup/hold and command/write paths after fitting.
        set_multicycle_path -setup 2 -from $sin -to $scaps
        puts "PR2_P069_SDRAM small pin-clock phase delay; original capture/normal hold retained"
    }
    # PSRAM output clocks use shifted PLL output and per-clock DDIO enables.
    # Keep reference prepare_pocket_early.py's 2-setup / 1-hold input edges for
    # this exact pin/controller profile; confirm physical capture edge/beat.
    set psrc [pr2_clock_target $psclk]
    set pcaps [get_registers -nowarn {*|psx_vram_psram:graphics|dq_r[*]}]
    if {[pr2_expect $psrc 1 PSRAM_source] && [pr2_expect $pcaps 32 PSRAM_capture]} {
        foreach c {cram0 cram1} {
            set ports [get_ports [list [format {%s_a[*]} $c] [format {%s_dq[*]} $c] \
                [format {%s_adv_n} $c] [format {%s_cre} $c] [format {%s_ce0_n} $c] \
                [format {%s_ce1_n} $c] [format {%s_oe_n} $c] [format {%s_we_n} $c] \
                [format {%s_ub_n} $c] [format {%s_lb_n} $c]]]
            set dp [get_ports [format {%s_dq[*]} $c]]
            set cp [get_ports [format {%s_clk} $c]]
            if {![pr2_expect $ports 30 "$c outputs"] || ![pr2_expect $dp 16 "$c dq"] ||
                ![pr2_expect $cp 1 "$c clock"]} {continue}
            set pname [format {pr2_%s_clk} $c]
            create_generated_clock -name $pname -source $psrc -divide_by 1 $cp
            set_output_delay -clock $pname -max 2.5 -add_delay $ports
            set_output_delay -clock $pname -min -1.5 -add_delay $ports
            set_input_delay -clock $pname -max 6.5 -add_delay $dp
            set_input_delay -clock $pname -min 2.0 -add_delay $dp
            set_multicycle_path -setup 2 -from [get_clocks $pname] -to $pcaps
            set_multicycle_path -hold 1 -from [get_clocks $pname] -to $pcaps
        }
    }
    # APF receiver is uncharacterized. Diagnostic setup=1ns, hold=0.5ns and
    # board skew=0.5ns for each interface. DDR video checked on BOTH edges;
    # audio checked at every MCLK rising edge, independent of serial phase.
    set vp [get_ports {scal_vid[*] scal_vs scal_hs scal_de scal_skip}]
    set ap [get_ports {scal_auddac scal_audlrck}]
    set vpin [get_ports scal_clk]
    set apin [get_ports scal_audmclk]
    set vs [pr2_clock_target $v90]
    set as [pr2_clock_target $aclk]
    if {[pr2_expect $vp 16 APF_video_ports] && [pr2_expect $ap 2 APF_audio_ports] &&
        [pr2_expect $vpin 1 APF_video_pin] && [pr2_expect $apin 1 APF_audio_pin] &&
        [pr2_expect $vs 1 APF_video_source] && [pr2_expect $as 1 APF_audio_source]} {
        create_generated_clock -name pr2_apf_video_pin -source $vs -divide_by 1 $vpin
        create_generated_clock -name pr2_apf_audio_pin -source $as -divide_by 1 $apin
        set_output_delay -clock pr2_apf_video_pin -max 1.5 $vp
        set_output_delay -clock pr2_apf_video_pin -min -1.0 $vp
        set_output_delay -clock pr2_apf_video_pin -clock_fall -max 1.5 -add_delay $vp
        set_output_delay -clock pr2_apf_video_pin -clock_fall -min -1.0 -add_delay $vp
        set_output_delay -clock pr2_apf_audio_pin -max 1.5 $ap
        set_output_delay -clock pr2_apf_audio_pin -min -1.0 $ap
        puts "PR2_CANDIDATE_APF_PIN ASSUMPTIONS_ONLY (electrical/board qualification open)"
    }
    derive_clock_uncertainty
    # Single-bit mailbox events. Explicit source clock avoids cutting each
    # first-stage register's local synchronous-reset path.
    foreach stem {n_finish n_r n_cancel_ack} {
        pr2_meta_cut $hclk [format {*|block_cdc_mailbox:transport|%s[0]} $stem] $stem 1
    }
    foreach stem {h_cmd h_r_ack h_cancel_sync} {
        pr2_meta_cut $clk1 [format {*|block_cdc_mailbox:transport|%s[0]} $stem] $stem 1
    }
    # Read-only media may prune the entire write-handshake cone. If either
    # stage exists, require the first-stage endpoint and constrain it normally.
    foreach {stem launch} [list n_start $hclk n_p_ack $hclk h_p $clk1] {
        set cone [get_registers -nowarn [format {*|block_cdc_mailbox:transport|%s[*]} $stem]]
        if {[get_collection_size $cone]!=0} {
            pr2_meta_cut $launch [format {*|block_cdc_mailbox:transport|%s[0]} $stem] $stem 1
        } else {puts "PR2_CANDIDATE_READONLY_CONE_PRUNED $stem"}
    }
    # Host controls. graphics_n crosses the related clk3->clk1 family;
    # pause_n also has a clk1/manual-pause source, which must stay timed.
    foreach stem {ready_n disable_n reset_n pause_n session_n} {
        pr2_meta_cut $hclk [format {*|pr2_platform:platform|%s[0]} $stem] $stem 1
    }
    # APF boot_done and setup_done are identical, so the running-status
    # branch is unreachable in this exact fixed wrapper. Quartus reports both
    # boot_h stages removed for lost fanout. Permit BOTH absent only; any
    # partial/ambiguous surviving synchronizer remains a hard error.
    set boot_meta [get_registers -nowarn {*|core_top:ic|boot_h[0] core_top:ic|boot_h[0]}]
    set boot_sync [get_registers -nowarn {*|core_top:ic|boot_h[1] core_top:ic|boot_h[1]}]
    set boot_meta_count [get_collection_size $boot_meta]
    set boot_sync_count [get_collection_size $boot_sync]
    if {$boot_meta_count==0 && $boot_sync_count==0} {
        puts "PR2_CANDIDATE_APF_STATUS_PRUNED boot_h both absent, exact wrapper boot=setup"
    } elseif {$boot_meta_count==1 && $boot_sync_count==1} {
        pr2_meta_cut $clk1 {*|core_top:ic|boot_h[0] core_top:ic|boot_h[0]} boot_h 1
    } else {
        pr2_candidate_problem "APF boot status partial or ambiguous $boot_meta_count/$boot_sync_count"
    }
    pr2_meta_cut $clk1 {*|core_top:ic|video_blank[0] core_top:ic|video_blank[0]} video_blank 1
    foreach pad {a b} {
        # The six-button map prunes some unused keys; require nonempty stage.
        pr2_meta_cut $hclk [format {*|psx_pocket_pad:%s|keys_meta[*]} $pad] "pad_$pad" -1
    }
    # Mailbox bus endpoints resolved by actual fanout of held launch registers.
    # QSF preserves stage names; report all actual endpoint clocks post-map.
    foreach stem {command payload response} {
        if {$stem eq "response"} {
            set source [get_registers -nowarn {*|block_cdc_mailbox:transport|response[*]*}]
        } else {
            set source [get_registers -nowarn [format {*|block_cdc_mailbox:transport|%s[*]} $stem]]
        }
        if {$stem eq "payload" && [get_collection_size $source]==0} {
            set residue [get_registers -nowarn {*|block_cdc_mailbox:transport|p_t *|block_cdc_mailbox:transport|h_p[*]}]
            puts "PR2_CANDIDATE_PAYLOAD_PRUNED source bits absent; read-only path assumed; inspect residual control=[get_collection_size $residue]"
            continue
        }
        if {![pr2_nonempty $source "mailbox_$stem launch"]} {continue}
        if {$stem eq "response"} {
            pr2_response_capture $source
            continue
        }
        set dest [pr2_mailbox_sinks $source $stem]
        if {$stem eq "payload" && [get_collection_size $dest]==0} {
            puts "PR2_CANDIDATE_PAYLOAD_PRUNED no host write-data sink; read-only path assumed"
            continue
        }
        pr2_bounds $source $dest 10.0 "mailbox_$stem" [expr {$stem eq "command"}]
    }
    # Audio pointers: qualified Gray increment contract, 20ns flight/skew
    # below BOTH launch periods. Consumer stages are normally timed.
    foreach stem {wr rd} {
        set source [pr2_audio_gray $stem]
        set dest [get_registers -nowarn [format {*|pr2_audio_bridge:sound|%s_gray_meta[*]} $stem]]
        if {[pr2_expect $dest 7 "audio_$stem Gray meta"]} {
            pr2_bounds $source $dest 20.0 "audio_$stem Gray" 1
        }
    }
    foreach stem {running_meta} {
        pr2_meta_cut $clk1 [format {*|pr2_audio_bridge:sound|%s} $stem] $stem 1
    }
    # Asynchronous assertion/deassertion is allowed ONLY on reset-release
    # pipeline registers. All local reset consumers and recovery/removal stay.
    set cold [get_registers -nowarn {core_top:ic|reset_hold[3] *|core_top:ic|reset_hold[3]}]
    set cold_dest [get_registers -nowarn {core_top:ic|cpu_reset_pipe[*] core_top:ic|mem_reset_pipe[*] *|core_top:ic|cpu_reset_pipe[*] *|core_top:ic|mem_reset_pipe[*]}]
    if {[pr2_expect $cold 1 cold_reset_launch] && [pr2_expect $cold_dest 6 local_reset_release]} {
        set_false_path -from $cold -to $cold_dest
    }
    set sound_reset [get_registers -nowarn {core_top:ic|sound_reset *|core_top:ic|sound_reset}]
    set audio_dest [get_registers -nowarn {*|pr2_audio_bridge:sound|src_reset_pipe[*] *|pr2_audio_bridge:sound|audio_reset_pipe[*]}]
    if {[pr2_expect $audio_dest 6 audio_reset_release] && [pr2_expect $sound_reset 1 sound_reset_launch] && [pr2_expect $cold 1 cold_reset_launch]} {
        set_false_path -from $cold -to $audio_dest
        set_false_path -from $sound_reset -to $audio_dest
    }
    # P081: debug recorder removed, with its constraints.

    # P048 boot witness has registered source-family levels and two host stages.
    # Match exactly source bit -> host first stage; stage2 remains normally timed.
    foreach {srcstem srcbit dstbit} {boot_w_3x 1 3 boot_w_1x 1 2 boot_w_3x 0 1 boot_w_1x 0 0} {
        set sp [list [format {core_top:ic|%s[%d]} $srcstem $srcbit] [format {*|core_top:ic|%s[%d]} $srcstem $srcbit]]
        set mp [list [format {core_top:ic|boot_w_meta[%d]} $dstbit] [format {*|core_top:ic|boot_w_meta[%d]} $dstbit]]
        set yp [list [format {core_top:ic|boot_w_sync[%d]} $dstbit] [format {*|core_top:ic|boot_w_sync[%d]} $dstbit]]
        pr2_p048_first_stage $sp $mp $yp "boot_witness_$dstbit"
    }

    # cold_reset connects ONLY to the asynchronous assertion pins of this
    # 3-stage video-reset chain. Its synchronous release/consumer paths remain timed.
    set video_reset [get_registers -nowarn {core_top:ic|video_reset_pipe[*] *|core_top:ic|video_reset_pipe[*]}]
    if {[pr2_expect $cold 1 video_cold_reset_source] && [pr2_expect $video_reset 3 video_reset_release_chain]} {
        set_false_path -from $cold -to $video_reset
        puts "PR2_P048_VIDEO_RESET cold assertion only, 3 stages"
    }

    # Coherent GPU mailboxes: the VHDL holds fields across req handshake
    # until ack returns; destination captures after TWO synchronized stages.
    # Bound the actual direct held payloads and make only toggle first stages
    # asynchronous. Scope aliases/counts must be resolved or fail closed.
    set va {*|gpu_videoout_async:igpu_videoout_async|}
    foreach {src meta sync} {settings_req settings_req_meta settings_req_sync settings_ack settings_ack_meta settings_ack_sync fetch_req fetch_req_meta fetch_req_sync fetch_ack fetch_ack_meta fetch_ack_sync} {
        pr2_p048_first_stage [format {%s%s} $va $src] [format {%s%s} $va $meta] [format {%s%s} $va $sync] "gpu_$src"
    }
    pr2_p048_held [format {%ssettings_held.*} $va] [format {%svideoout_settings.*} $va] settings_held videoout_settings 80 gpu_settings
    pr2_p048_held [format {%sfetch_held[*]} $va] [format {%sfetch_delivered[*]} $va] fetch_held fetch_delivered 20 gpu_fetch

    # Other GPU video level and timer crossings remain timed until source,
    # consumer stability and exact fitted aliases are qualified independently.
    # No SPI or generated-clock exceptions, and no related 1x/2x/3x cuts.

}
pr2_apply_candidate

# P049 GPU CDC candidate. Append after P048 pr2_apply_candidate call.
# Source-only proof, map/fit must resolve every endpoint. No related clocks cut.
# The one-hot clock domains and alias list are exact RTL + historical P032 evidence.
# HBlank, optional/unused report fields, raw reset async pins and linebuf2 are NOT exempted.
# pr2_p049_gpu_paths records the exact physical endpoints for the later independent audit.
set ::pr2_p049_gpu_paths {}
proc pr2_p049_gpu_level {source_patterns meta_pattern sync_pattern launch capture label} {
    if {$launch eq $capture} {
        pr2_candidate_problem "$label same-domain exception prohibited"; return
    }
    set meta [get_registers -nowarn $meta_pattern]
    set sync [get_registers -nowarn $sync_pattern]
    if {![pr2_expect $meta 1 "$label meta"] || ![pr2_expect $sync 1 "$label sync"]} {return}
    set mn [lindex [pr2_p048_names $meta] 0]
    set sn [lindex [pr2_p048_names $sync] 0]
    # Do not guess fitter duplicate aliases. Resolve only the enumerated historical
    # names, then select the single candidate with a real path into the meta FF.
    set matched {}
    foreach_in_collection s [get_registers -nowarn $source_patterns] {
        set sname [get_node_info -name $s]
        # TimeQuest foreach returns a scalar node ID; get_fanouts needs a collection.
        set one [get_registers -no_duplicates -nowarn [list $sname]]
        if {![pr2_expect $one 1 "$label exact source candidate $sname"]} {return}
        if {[pr2_p048_names $one] ne [list $sname]} {pr2_candidate_problem "$label source candidate name mismatch $sname"; return}
        if {[lsearch -exact [pr2_p048_names [get_fanouts $one]] $mn]>=0} {
            lappend matched $sname
        }
    }
    set matched [lsort -unique $matched]
    if {[llength $matched]!=1} {
        pr2_candidate_problem "$label expected single feeding source, got $matched"; return
    }
    set source [get_registers -no_duplicates -nowarn [list [lindex $matched 0]]]
    if {![pr2_expect $source 1 "$label exact source"]} {return}
    if {[pr2_p048_names $source] ne [list [lindex $matched 0]]} {pr2_candidate_problem "$label final source name mismatch"; return}
    if {[lsort -unique [pr2_p048_names [get_fanouts $meta]]] ne [list $sn]} {
        pr2_candidate_problem "$label meta must feed ONLY $sn"; return
    }
    set srcname [lindex $matched 0]
    # Emit exact endpoints and expected clock ownership even when cut disabled
    # for a fitted-database timing audit. Do NOT use broad clock groups.
    lappend ::pr2_p049_gpu_paths [list $label $srcname $mn $sn $launch $capture]
    puts "PR2_P049_GPU_SCOPE $label $srcname -> $mn -> $sn $launch->$capture"
    if {[info exists ::pr2_p049_gpu_audit_only] && $::pr2_p049_gpu_audit_only} {return}
    if {[llength [info commands set_net_delay]]==0} {
        pr2_candidate_problem "$label independent physical 10ns flight bound unavailable"; return
    }
    set_false_path -from $source -to $meta
    set_net_delay -max -from $source -to $meta 10.0
}
proc pr2_p049_gpu_level_scopes {} {
    # clk1x -> clkvid stable CPU-held controls (all existing 3 FF chains).
    set va {*|gpu_videoout_async:igpu_videoout_async|}
    set vw {*|gpu_videoout:igpu_videoout|}
    set top {*|psx_top:ipsx_top|}
    set gpu {*|psx_top:ipsx_top|gpu:igpu|}
    pr2_p049_gpu_level [list [format {%ssoftReset} $gpu]] [format {%ssoftReset_s2} $va] [format {%ssoftReset_s1} $va] clk1x clkvid gpu_soft_reset
    pr2_p049_gpu_level [list [format {%ssavestates:isavestates|reset_out} $top]] [format {%sreset_s2} $va] [format {%sreset_s1} $va] clk1x clkvid gpu_reset
    pr2_p049_gpu_level [list [format {%spausing} $top] [format {%spausing~DUPLICATE} $top]] [format {%ssystem_paused_s2} $va] [format {%ssystem_paused_s1} $va] clk1x clkvid gpu_system_pause
    pr2_p049_gpu_level [list [format {%sce} $top]] [format {%sce_s2} $va] [format {%sce_s1} $va] clk1x clkvid gpu_ce
    # clk2x -> clkvid. Savestate output may map onto encoded IDLE register.
    pr2_p049_gpu_level [list [format {%ssavestates:isavestates|savestate_pause} $top] [format {%ssavestates:isavestates|state.IDLE} $top] [format {%ssavestates:isavestates|state.IDLE~DUPLICATE} $top]] [format {%ssavestate_pause_s2} $va] [format {%ssavestate_pause_s1} $va] clk2x clkvid gpu_savestate_pause
    pr2_p049_gpu_level [list [format {%slinebuf_valid_2x} $vw]] [format {%slinebuf_valid_vid1} $vw] [format {%slinebuf_valid_vid2} $vw] clk2x clkvid gpu_linebuf_primary
    # clkvid -> clk1x; dot clock is a qualified toggle and not a narrow pulse.
    pr2_p049_gpu_level [list [format {%sdotclock_toggle_vid} $va]] [format {%sdotclock_meta_1x} $va] [format {%sdotclock_sync_1x} $va] clkvid clk1x gpu_dotclock
    pr2_p049_gpu_level [list [format {%sallowunpause} $va]] [format {%sallowunpause_s1} $va] [format {%sallowunpause_s2} $va] clkvid clk1x gpu_allowunpause
    foreach field {irq_VBLANK inVsync GPUSTAT_InterlaceField GPUSTAT_DrawingOddline activeLineLSB} {
        set names [list [format {%svideoout_reports.%s} $va $field]]
        if {$field eq "activeLineLSB"} {
            lappend names [format {%svideoout_reports.%s~DUPLICATE} $va $field]
        }
        pr2_p049_gpu_level $names [format {%svideoout_reports_s1.%s} $va $field] [format {%svideoout_reports_s2.%s} $va $field] clkvid clk1x "gpu_report_$field"
    }
}
pr2_p049_gpu_level_scopes



# ANALYSIS-ONLY trial: exact debug witness, timer synchronizer and asynchronous reset chain.
pr2_p048_first_stage {core_top:ic|pr2_apf_idle_mux:idle_guard|using_guest} {core_top:ic|video_guest_meta} {core_top:ic|video_guest_sync} host_video_guest
# P056 passive diagnostic CDC; only actual source-to-meta, no data-path cut.
# The existing helper requires the exact source/fanout/second-stage contract.
for {set bit 0} {$bit < 6} {incr bit} {
    pr2_p048_first_stage [format {core_top:ic|pr2_platform:platform|pr2_arcade_logic_platform:arcade|diagnostic_reset_bits[%d]} $bit] [format {core_top:ic|reset_diag_meta[%d]} $bit] [format {core_top:ic|reset_diag_sync[%d]} $bit] "p056_reset_witness_$bit"
}

pr2_p049_gpu_level [list {*|gpu_videoout_async:igpu_videoout_async|videoout_reports.hblank_tmr}] {*|gpu_videoout_async:igpu_videoout_async|videoout_reports_s1.hblank_tmr} {*|gpu_videoout_async:igpu_videoout_async|videoout_reports_s2.hblank_tmr} clkvid clk1x gpu_report_hblank_timer_trial
proc pr2_trial_linebuf_reset {} {
    set src [get_registers -nowarn {*|savestates:isavestates|reset_out}]
    set meta [get_registers -nowarn {*|gpu_videoout:igpu_videoout|linebuf_reset_meta}]
    set sync [get_registers -nowarn {*|gpu_videoout:igpu_videoout|linebuf_reset_vid}]
    if {![pr2_expect $src 1 trial_linebuf_reset_src] || ![pr2_expect $meta 1 trial_linebuf_reset_meta] || ![pr2_expect $sync 1 trial_linebuf_reset_sync]} {return}
    set mn [lindex [pr2_p048_names $meta] 0]
    set sn [lindex [pr2_p048_names $sync] 0]
    set outs [pr2_p048_names [get_fanouts $src]]
    set rn [lindex [pr2_p048_names $src] 0]
    if {[llength [lsort -unique [list $rn $mn $sn]]]!=3 ||
        [lsearch -exact $outs $mn]<0 || [lsearch -exact $outs $sn]<0 ||
        [lsort -unique [pr2_p048_names [get_fanouts $meta]]] ne [list $sn]} {
        pr2_candidate_problem "trial_linebuf_reset physical fanout mismatch"; return
    }
    if {[llength [info commands set_net_delay]]==0} {pr2_candidate_problem "trial reset net delay unavailable"; return}
    foreach endpoint [list $meta $sync] {
        set_false_path -from $src -to $endpoint
        set_net_delay -max -from $src -to $endpoint 10.0
    }
    puts "PR2_TRIAL_LINEBUF_RESET exact async assertion chain; other recovery/removal remain timed"
}
pr2_trial_linebuf_reset


# P058 passive, sticky witnesses. Exact source-to-meta only; subsequent stages stay timed.
foreach {srcstem dststem n scope} {
 diagnostic_board_bits board_diag 3 {core_top:ic|pr2_platform:platform|pr2_arcade_logic_platform:arcade|}
 diagnostic_vram_bits vram_diag 3 {core_top:ic|pr2_platform:platform|pr2_arcade_logic_platform:arcade|}
 diagnostic_video_bits video_diag 4 {core_top:ic|pr2_apf_idle_mux:idle_guard|}
} {
 for {set bit 0} {$bit < $n} {incr bit} {
  pr2_p048_first_stage [format {%s%s[%d]} $scope $srcstem $bit] [format {core_top:ic|%s_meta[%d]} $dststem $bit] [format {core_top:ic|%s_sync[%d]} $dststem $bit] "p058_${dststem}_$bit"
 }
}

# P060 isolated first-stage passive diagnostic crossings; all second stages stay timed.
foreach {srcstem dststem n} {
 diagnostic_init_hist init_diag 4
 diagnostic_cpu_hist cpu_diag 4
 diagnostic_cpu_request_hist cpu_req_diag 4
 diagnostic_storage_hist storage_diag 3
 diagnostic_first_watchdog watchdog_diag 4
 diagnostic_watchdog_phase phase_diag 3
} {
 for {set bit 0} {$bit < $n} {incr bit} {
  pr2_p048_first_stage [format {core_top:ic|pr2_platform:platform|pr2_arcade_logic_platform:arcade|pr2_boot_progress_witness:boot_progress|%s[%d]} $srcstem $bit] [format {core_top:ic|%s_meta[%d]} $dststem $bit] [format {core_top:ic|%s_sync[%d]} $dststem $bit] "p060_${dststem}_$bit"
 }
}

# P080 disk buffer in the 256 KB 55 ns asynchronous SRAM. Each access holds its address 6 clocks (80.8 ns);
# 80.8-55 = 25.8 ns is available for output plus input delay. Bound them to 11 + 8 ns.
foreach p {sram_a[*] sram_oe_n sram_we_n} { set_max_delay -to [get_ports $p] 11.0; set_min_delay -to [get_ports $p] 0.0 }
# Write data is set up 5 clocks (67 ns) before WE# rises; the part needs 25 ns.
set_max_delay -to [get_ports {sram_dq[*]}] 20.0
set_min_delay -to [get_ports {sram_dq[*]}] 0.0
set_max_delay -from [get_ports {sram_dq[*]}] 8.0
# P081: the part keeps old data at least 3 ns after an address change, and the address pins move no earlier than
# the clock edge (min delay 0 above), so the input needs no hold of its own.
set_min_delay -from [get_ports {sram_dq[*]}] -2.0

# P081 disk cache CDC. Pointers are Gray coded (one bit changes per launch clock), toggles pass two stages, and
# raddr/rwords are held from the request toggle until the answering toggle returns.
proc pr2_p081_cross {from to bound label} {
    set s [get_registers -nowarn $from]; set d [get_registers -nowarn $to]
    if {![pr2_nonempty $s "$label source"] || ![pr2_nonempty $d "$label dest"]} {return}
    set_max_delay -from $s -to $d $bound
    set_min_delay -from $s -to $d -$bound
    if {[llength [info commands set_max_skew]]!=0} {set_max_skew -from $s -to $d $bound}
    puts "PR2_P081_CDC $label src=[get_collection_size $s] dest=[get_collection_size $d]"
}
set p081 {core_top:ic|pr2_platform:platform|pr2_disk_l2:disk_cache|}
foreach {a b} {wpg wpg_m frg1 frm rpg2 rpg_m fwg2 fwm} { pr2_p081_cross "${p081}${a}\[*\]*" "${p081}${b}\[*\]*" 10.0 $a }
foreach {a b} {raddr ra2 rwords rl2} { pr2_p081_cross "${p081}${a}\[*\]*" "${p081}${b}\[*\]*" 12.0 $a }
pr2_p081_cross "${p081}rtog*" "${p081}rt_m*" 10.0 rtog
pr2_p081_cross "${p081}rdntog*" "${p081}rdn_m*" 10.0 rdntog
pr2_p081_cross "${p081}mem_ok*" "${p081}ok_m*" 10.0 mem_ok
pr2_p081_cross {core_top:ic|cache_down} {core_top:ic|cache_down_h[0]} 10.0 cache_down
pr2_p081_cross {core_top:ic|cache_wait[9]*} {core_top:ic|cache_en_2[0]} 10.0 cache_enable
