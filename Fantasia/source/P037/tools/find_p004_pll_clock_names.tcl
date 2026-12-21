# EXPRO02 P004 SDRAM read-only clock binding discovery helper.
# Source after caller has opened a SUCCESSFUL post-MAP timing netlist,
# derived PLL clocks and updated timing netlist. This file does not launch
# a tool, create a timing netlist, set any timing constraint, edit any file,
# write a binding artifact, or invoke discovery automatically.
# In a separately authorized TimeQuest 17 session:
# source tools/find_p004_pll_clock_names.tcl
# expro02_discover_p004_sdram
# A complete return is evidence for review, NOT a pass or authorization to fit.
proc expro02_map_one {tag col} {
    set n [get_collection_size $col]
    if {$n != 1} {error "EXPRO02_MAP_BINDING $tag expected one, found $n"}
    set out {}
    foreach_in_collection x $col {set out $x}
    return $out
}
proc expro02_map_clock_name_id {name} {
    # Do not use a glob selector on names containing bus brackets.
    set found {}
    foreach_in_collection c [get_clocks] {
        if {[get_clock_info -name $c] eq $name} {lappend found $c}
    }
    if {[llength $found] != 1} {error "EXPRO02_MAP_BINDING exact clock $name absent/ambiguous"}
    return [lindex $found 0]
}
proc expro02_map_clock_phase {sys other p} {
    set d [expr {[lindex [get_clock_info -waveform $other] 0]-[lindex [get_clock_info -waveform $sys] 0]}]
    while {$d<0.0} {set d [expr {$d+$p}]}
    while {$d>=$p} {set d [expr {$d-$p}]}
    return $d
}
proc expro02_map_clock_trace {tag node target_name} {
    # Same clock graph primitive used by the validated Seta P035/P058
    # physical trial. A missing or ambiguous edge is a discovery failure;
    # do not select the first guessed input or silently fall back to phase.
    set seen {}
    for {set depth 0} {$depth<32} {incr depth} {
        set name [get_node_info -name $node]
        if {$name eq $target_name} {
            puts "EXPRO02_CLOCK_TRACE_PASS $tag -> $name"
            return
        }
        if {[lsearch -exact $seen $name] >= 0} {error "EXPRO02_MAP_BINDING cycle in $tag at $name"}
        lappend seen $name
        set parents {}
        foreach e [get_node_info -clock_edges $node] {
            set parent [get_edge_info -src $e]
            if {[lsearch -exact $parents $parent]<0} {lappend parents $parent}
        }
        if {[llength $parents] != 1} {
            error "EXPRO02_MAP_BINDING $tag $name clock-parent count [llength $parents]; no fallback"
        }
        set node [lindex $parents 0]
        puts "EXPRO02_CLOCK_TRACE $tag $name <- [get_node_info -name $node]"
    }
    error "EXPRO02_MAP_BINDING $tag exceeded 32 upstream clock edges"
}
proc expro02_discover_p004_sdram {} {
    # P004 failed MAP did elaborate game_pll and SDRAM u_sdram hierarchy.
    # Index meanings are from RTL, not inferred from clock periods:
    # game_pll outclk[0] = SYS, [1] = CAP, [2] = MEM.
    # Exact clock counter naming style was checked in Quartus 17 Seta P058
    # post-map diagnostic. Both typed/untyped instance names are accepted only
    # on this observed chain and exact output counter suffix; no broad phase
    # matching against audio PLL, reference, VCO, or arbitrary output.
    array set matches {0 {} 1 {} 2 {}}
    foreach_in_collection c [get_clocks] {
        set name [get_clock_info -name $c]
        puts "EXPRO02_CLOCK $name period=[get_clock_info -period $c] waveform=[get_clock_info -waveform $c] nreg_pos=[get_clock_info -nreg_pos $c]"
        if {[regexp {(^|\|)(core_top:)?ic\|(expro02_pocket_clocks:)?clocks\|(altera_pll:)?game_pll\|general\[([012])\]\.gpll~PLL_OUTPUT_COUNTER\|divclk$} $name -> _a _b _c _d idx]} {
            lappend matches($idx) $name
        }
    }
    foreach idx {0 1 2} {
        if {[llength $matches($idx)]!=1} {
            error "EXPRO02_MAP_BINDING game_pll output $idx candidate count [llength $matches($idx)]; audit complete live clock list"
        }
        set names($idx) [lindex $matches($idx) 0]
        set ids($idx) [expro02_map_clock_name_id $names($idx)]
        set srcs($idx) [expro02_map_one "PLL output $idx target" [get_clock_info -targets $ids($idx)]]
        set target_names($idx) [get_node_info -name $srcs($idx)]
        set periods($idx) [get_clock_info -period $ids($idx)]
        puts "EXPRO02_PLL_TARGET $idx $names($idx) -> $target_names($idx)"
        # Candidate locked SDC currently uses get_clocks -nowarn $name. Do not
        # assume bus-bracket behavior; verify it resolves exactly the same ID.
        set resolved [expro02_map_one "locked get_clocks selector $idx" [get_clocks -nowarn $names($idx)]]
        if {[get_clock_info -name $resolved] ne $names($idx)} {error "EXPRO02_MAP_BINDING locked selector mismatch $idx; revise in successor, not locked P004"}
    }
    set p $periods(0)
    set cp [expro02_map_clock_phase $ids(0) $ids(1) $p]
    set mp [expro02_map_clock_phase $ids(0) $ids(2) $p]
    set read_window [expr {$p-$mp+$cp}]
    puts "EXPRO02_PHASES SYS period=$p CAP=$cp MEM=$mp ideal MEM-launch-to-next-CAP=$read_window"
    # Exact current candidate guard; changed actual phase requires review and
    # phase-aware SDRAM regression, not relaxing this bound to make FIT pass.
    if {abs($p-20.833)>0.10 || abs($periods(1)-$p)>0.01 || abs($periods(2)-$p)>0.01 || abs($cp-$p/4)>0.25 || abs($mp-$p/2)>0.25} {
        error "EXPRO02_MAP_BINDING actual PLL differs from simulated clock envelope"
    }
    if {[get_collection_size [get_ports -nowarn {dram_dq[*]}]]!=16} {error "EXPRO02_MAP_BINDING DQ pin count mismatch"}
    if {[get_collection_size [get_ports -nowarn {dram_a[*] dram_ba[*] dram_dqm[*] dram_dq[*] dram_cke dram_ras_n dram_cas_n dram_we_n}]]!=37} {error "EXPRO02_MAP_BINDING SDRAM output count mismatch"}
    set pin [expro02_map_one dram_clk [get_ports -nowarn {dram_clk}]]
    expro02_map_clock_trace dram_clk $pin $target_names(2)

    # Match all sixteen unique bit indices in both actual capture stages.
    # The typed hierarchy below is taken from P004's MAP elaboration; any
    # optimized/renamed stage is a stop/review, not a broadened constraint.
    set cap_n 0
    set in_n 0
    foreach_in_collection regid [get_registers -nowarn {*} ] {
        set name [get_register_info -name $regid]
        if {[regexp {(^|\|)(core_top:)?ic\|(expro02_pocket_sdram:)?sdram\|(expro02_pocket_sdram_external:)?u_ext\|(expro02_pocket_sdram_engine:)?u_sdram\|dq_(cap|in)\[([0-9]+)\]$} $name -> _a _b _c _d _e stage bit]} {
            if {$bit>15} {error "EXPRO02_MAP_BINDING unexpected $stage bit $bit"}
            if {$stage eq "cap"} {
                if {[info exists cap($bit)]} {error "EXPRO02_MAP_BINDING duplicate dq_cap bit $bit"}
                set cap($bit) $regid
                incr cap_n
            } else {
                if {[info exists inp($bit)]} {error "EXPRO02_MAP_BINDING duplicate dq_in bit $bit"}
                set inp($bit) $regid
                incr in_n
            }
            puts "EXPRO02_DQ_REGISTER $stage $bit $name"
        }
    }
    if {$cap_n!=16 || $in_n!=16} {error "EXPRO02_MAP_BINDING capture/re-register counts $cap_n/$in_n expected 16/16"}
    for {set bit 0} {$bit<16} {incr bit} {
        if {![info exists cap($bit)]||![info exists inp($bit)]} {error "EXPRO02_MAP_BINDING missing DQ bit $bit"}
        expro02_map_clock_trace "dq_cap bit=$bit" $cap($bit) $target_names(1)
        expro02_map_clock_trace "dq_in bit=$bit" $inp($bit) $target_names(0)
    }
    # Print only; caller must review exact mapped reports, data-path connectivity,
    # DQ capture/turnaround, PLL phase and actual candidate lock before reusing.
    puts "EXPRO02_REVIEW_ONLY_BINDING [list expro02_sdram_timing $names(0) $names(2) $names(1)]"
    return [list $names(0) $names(2) $names(1)]
}

