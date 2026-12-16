# P044 exact split main/audio recovery-only exception; no function/data/hold waiver.
# P039 all-corner exact TimeQuest pin-only semantics validated (audit_reset_P038/P039_P040_EXCEPTION_SEMANTICS.log).
# Source from explicit post-map/post-fit edge gate and native SDC only after map.
proc p040_reset_names {col} {
 set ls {}
 foreach_in_collection o $col {lappend ls [get_node_info -name $o]}
 return [lsort -unique $ls]
}
proc p040_reset_reg {scope expected} {
 set hit [get_registers -nowarn {__P040_RESET_NONE__}]
 set count 0
 foreach_in_collection r [get_registers -nowarn $scope] {
  set rn [get_register_info -name $r]
  if {$rn eq $expected} {
   incr count
   set hit [add_to_collection $hit [get_registers -nowarn [list $rn]]]
  } elseif {[string first $expected $rn] == 0} {
   error "P040 unknown reset register alias $rn"
  }
 }
 if {$count!=1 || [get_collection_size $hit]!=1} {error "P040 absent/duplicate reset register $expected"}
 return $hit
}
# A routed ASDATA pin is safe only on a nonzero reset release stage, as a
# physical synchronous selected input. P040 actual fitted controls proved
# aload=0,sload=1 and prior-Q data truth. Every new fit needs its own EDA
# control proof in addition to this strict dynamic graph check.
proc p042_reset_prove_asdata {n en rn short stem pin_stem i {prev_override {}} {qpin_override {}}} {
 set pn [format {%s|asdata} $short]
 set prev [format {core_top:ic|%s[%d]} $stem [expr {$i-1}]]
 set qpin [format {ic|%s[%d]|q} $pin_stem [expr {$i-1}]]
 if {$prev_override ne {}} {set prev $prev_override;set qpin $qpin_override}
 set c [get_node_info -cell $n]
 if {[get_cell_info -name $c] ne $short || [get_cell_info -wysiwyg_type $c] ne "cyclonev_ff" || [lsort [get_cell_info -pin_names $c]] ne {asdata clk clrn q}} {
  error "P042 unsafe ASDATA physical FF/control pin shape $rn"
 }
 set pc [get_pins -nowarn [list $pn]]
 if {[get_collection_size $pc]!=1 || [p040_reset_names $pc] ne [list $pn]} {error "P042 ASDATA exact pin lookup $pn"}
 foreach flags {{} {-no_logic} {-no_logic -non_inverting_paths}} {
  if {[p040_reset_names [get_fanins {*}$flags $pc]] ne [list $prev]} {error "P042 ASDATA not sole direct positive prior-Q $rn"}
 }
 if {[llength [p040_reset_names [get_fanins -no_logic -inverting_paths $pc]]]!=0} {error "P042 ASDATA inverting route $rn"}
 set drivers [get_node_info -synch_edges $en]
 if {[llength $drivers]!=1} {error "P042 ASDATA wrong physical driver count $rn"}
 set e [lindex $drivers 0]
 if {[get_edge_info -type $e] ne "edge" || [get_edge_info -unateness $e] ne "positive" || [get_node_info -name [get_edge_info -src $e]] ne $qpin || [get_node_info -name [get_edge_info -dst $e]] ne $pn} {
  error "P042 ASDATA physical direct wire mismatch $rn"
 }
 puts "P042_RESET_ASDATA_GRAPH_PASS $rn <- $prev"
}
# Chain identity includes exact full register names and physical input pin stems.
# Ref-clock chains are checked but NOT excepted (19 + 4 = 23 raw reset sinks).
set p040_reset_chains {
 {seta_local_reset:ar|sync_reset} {ar|sync_reset} 3 mclk 1 audio
 {seta_local_reset:sr|sync_reset} {sr|sync_reset} 3 sys 1 main
 {seta_local_reset:vr|sync_reset} {vr|sync_reset} 3 video 1 main
 {seta_mailbox:audio_mail|sr} {audio_mail|sr} 2 sys 1 audio
 {seta_mailbox:audio_mail|dr} {audio_mail|dr} 2 mclk 1 audio
 {seta_mailbox:pad_mail|sr} {pad_mail|sr} 2 ref 0 main
 {seta_mailbox:pad_mail|dr} {pad_mail|dr} 2 sys 1 main
 {seta_pocket_game:game|seta_apf_ingress:ingress|hr} {game|ingress|hr} 2 ref 0 main
 {seta_pocket_game:game|seta_apf_ingress:ingress|sr} {game|ingress|sr} 2 sys 1 main
 {seta_pocket_game:game|local_reset_pipe} {game|local_reset_pipe} 2 sys 1 main
}
set p040_reset_rawname {core_top:ic|seta_pocket_clocks:clocks|stable[7]}
set p040_reset_raw [p040_reset_reg {*|seta_pocket_clocks:clocks|*} $p040_reset_rawname]
set p044_audio_rawname {core_top:ic|seta_pocket_clocks:clocks|audio_stable[7]}
set p044_reset_root(main) $p040_reset_raw
set p044_reset_root(audio) [p040_reset_reg {*|seta_pocket_clocks:clocks|*} $p044_audio_rawname]
foreach rootname {main audio} {
 set p044_reset_sinks($rootname) {}
 set p044_reset_cutnames($rootname) {}
 set p044_reset_cutpins($rootname) [get_pins -nowarn {__P044_EMPTY_PIN__}]
}
# Main/audio PLL qualification: all 16 actual FFs, prior-Q connectivity,
# single async clrn, no extra intermediate fanout. The one main stable[7]
# -> audio_stable[0] synchronous dependency remains timed and is NEVER cut.
array unset p044_qual_reg
set p044_qual_asdata_count 0
set p044_main0_folded 0
foreach {qual qstem} {main stable audio audio_stable} {
 for {set i 0} {$i<8} {incr i} {
  set stem [format {seta_pocket_clocks:clocks|%s} $qstem]
  set pin_stem [format {clocks|%s} $qstem]
  set rn [format {core_top:ic|%s[%d]} $stem $i]
  set short [format {ic|%s[%d]} $pin_stem $i]
  set r [p040_reset_reg {*|seta_pocket_clocks:clocks|*} $rn]
  set p044_qual_reg($qual,$i) $r
  set prev {}
  set prevq {}
  if {$i>0} {
   set prev [format {core_top:ic|%s[%d]} $stem [expr {$i-1}]]
   set prevq [format {ic|%s[%d]|q} $pin_stem [expr {$i-1}]]
  } elseif {$qual eq "audio"} {
   set prev $p040_reset_rawname
   set prevq {ic|clocks|stable[7]|q}
  }
  foreach_in_collection n $r {
   foreach {kind opt suffix} {asynch -asynch_edges clrn synch -synch_edges d clock -clock_edges clk} {
    set ed [get_node_info $opt $n]
    if {$kind eq "synch" && $qual eq "main" && $i==0 && [llength $ed]==0} {
     incr p044_main0_folded
     continue
    }
    if {[llength $ed]!=1} {error "P044 wrong qualifier $kind edge count $rn"}
    set e [lindex $ed 0]
    set pin [get_edge_info -src $e]
    set pn [get_node_info -name $pin]
    set expected [format {%s|%s} $short $suffix]
    if {$kind eq "synch" && $prev ne {} && $pn eq [format {%s|asdata} $short]} {
     if {[info exists stage] && $stage eq "prefit"} {error "P044 unexpected mapped qualifier ASDATA $rn"}
     p042_reset_prove_asdata $n $pin $rn $short $stem $pin_stem $i $prev $prevq
     incr p044_qual_asdata_count
     set expected $pn
    }
    if {$pn ne $expected || [get_node_info -name [get_edge_info -dst $e]] ne $rn || [get_node_info -type $pin] ne "pin"} {
     error "P044 wrong qualifier pin $rn $pn expected=$expected"
    }
    if {$kind eq "synch" && $prev ne {}} {
     set pc [get_pins -nowarn [list $pn]]
     if {[get_collection_size $pc]!=1 || [p040_reset_names [get_fanins $pc]] ne [list $prev]} {
      error "P044 qualifier D source must be sole prior Q $rn <- $prev"
     }
    }
   }
  }
  if {$i<7} {
   set next [format {core_top:ic|%s[%d]} $stem [expr {$i+1}]]
   if {[p040_reset_names [get_fanouts $r]] ne [list $next]} {error "P044 unexpected qualifier intermediate fanout $rn"}
  }
  puts "P044_QUALIFIER_STAGE $qual bit=$i reg=$rn prev=$prev"
 }
}
if {$p044_main0_folded ni {0 1} || ([info exists stage] && $stage eq "postfit" && $p044_main0_folded!=0) || ([info exists stage] && $stage eq "prefit" && $p044_main0_folded!=1)} {
 error "P044 unexpected main qualifier constant-D shape"
}
if {$p044_qual_asdata_count>15} {error "P044 qualifier ASDATA count invalid"}
puts "P044_QUALIFIER_TOPOLOGY_PASS registers=16 timed_interstage=15 main0_folded=$p044_main0_folded asdata=$p044_qual_asdata_count"
set p040_reset_all {}
set p040_reset_pin_names {}
set p040_reset_pins [get_pins -nowarn {__P040_RESET_NONE__}]
set p040_reset_interstage 0
set p040_reset_bit0_folded 0
set p042_reset_asdata_count 0
array unset p040_reset_register
foreach {stem pin_stem bits domain cut rootname} $p040_reset_chains {
 # '' protects literal bracketed register indices from Tcl substitution.
 for {set i 0} {$i<$bits} {incr i} {
  set rn [format {core_top:ic|%s[%d]} $stem $i]
  set short [format {ic|%s[%d]} $pin_stem $i]
  set r [p040_reset_reg [format {*|%s*} $stem] $rn]
  set p040_reset_register($rn) $r
  lappend p040_reset_all $rn
  lappend p044_reset_sinks($rootname) $rn
  # A single associated asynchronous clrn, distinct synchronous D, distinct CLK.
  foreach_in_collection n $r {
   foreach {kind option suffix} {asynch -asynch_edges clrn synch -synch_edges d clock -clock_edges clk} {
    set ed [get_node_info $option $n]
    if {$kind eq "synch" && $i==0 && [llength $ed]==0} {
     # Only the proved mapped constant-D stage0 graph has no D arc.
     # P040 attempt1 mapped discovery: all ten stage0 arcs are folded;
     # every later stage has exactly one D and all 23 clrn/clock arcs remain.
     incr p040_reset_bit0_folded
     puts "P040_RESET_MAP_CONSTANT_D $rn"
     continue
    }
    if {[llength $ed]!=1} {error "P040 wrong stage $kind edge count $rn"}
    set e [lindex $ed 0]
    set en [get_edge_info -src $e]
    set ename [get_node_info -name $en]
    set dname [get_node_info -name [get_edge_info -dst $e]]
    set want [format {%s|%s} $short $suffix]
    set exact_pin [expr {$ename eq $want}]
    # Only the exact synchronous alternate of a nonzero stage, with strict
    # direct positive predecessor graph and no dynamic load/control pins.
    if {$kind eq "synch" && $i>0 && $ename eq [format {%s|asdata} $short]} {
     if {[info exists stage] && $stage eq "prefit"} {error "P042 unexpected mapped ASDATA stage $rn"}
     p042_reset_prove_asdata $n $en $rn $short $stem $pin_stem $i
     incr p042_reset_asdata_count
     set exact_pin 1
    }
    if {!$exact_pin || $dname ne $rn || [get_node_info -type $en] ne "pin"} {error "P040 unexpected physically associated $kind edge $ename -> $dname (expected $want -> $rn)"}
    if {$cut && $kind eq "asynch"} {
     # Select by exact physical pin name, independently verified against actual arc.
     set pc [get_pins -nowarn [list $want]]
     if {[get_collection_size $pc]!=1 || [p040_reset_names $pc] ne [list $want]} {error "P040 async pin missing/aliased: $want"}
     set p040_reset_pins [add_to_collection $p040_reset_pins $pc]
     lappend p040_reset_pin_names $want
     lappend p044_reset_cutnames($rootname) $want
     set p044_reset_cutpins($rootname) [add_to_collection $p044_reset_cutpins($rootname) $pc]
    }
   }
  }
  set fan [p040_reset_names [get_fanouts $r]]
  if {$i+1<$bits} {
   set next [format {core_top:ic|%s[%d]} $stem [expr {$i+1}]]
   if {$fan ne [list $next]} {error "P040 unsafe intermediate fanout $rn -> $fan"}
   incr p040_reset_interstage
  } else {
   if {[llength $fan]==0} {error "P040 missing final useful fanout $rn"}
  }
  puts "P040_RESET_STAGE $domain $rn cut=$cut fanout=[llength $fan] bit=$i/$bits root=$rootname"
 }
}
if {$p040_reset_bit0_folded ni {0 10}} {error "P040 unexpected mixed first-stage D folding"}
if {[info exists stage] && $stage eq "postfit" && $p040_reset_bit0_folded!=0} {error "P040 postfit requires exact all-ten physical stage0 D arcs"}
if {[info exists stage] && $stage eq "prefit" && $p040_reset_bit0_folded!=10} {error "P040 mapped constant-D shape changed"}
puts "P040_RESET_SHAPE folded_stage0_d=$p040_reset_bit0_folded"
if {$p042_reset_asdata_count<0 || $p042_reset_asdata_count>13 || ([info exists stage] && $stage eq "prefit" && $p042_reset_asdata_count!=0)} {error "P042 invalid ASDATA count"}
puts "P042_RESET_ASDATA_COUNT $p042_reset_asdata_count"
if {[llength $p040_reset_all]!=23 || [llength [lsort -unique $p040_reset_pin_names]]!=19 || [get_collection_size $p040_reset_pins]!=19 || $p040_reset_interstage!=13} {error "P040 raw reset topology cardinality failed"}
# Main reset root has 16 asynchronous sinks plus one explicit same-reference
# synchronous data dependency. Audio root has seven and no game/memory fanout.
set p044_main_sync_sink {core_top:ic|seta_pocket_clocks:clocks|audio_stable[0]}
foreach {rootname ns nc} {main 16 12 audio 7 7} {
 if {[llength [lsort -unique $p044_reset_sinks($rootname)]]!=$ns || [llength [lsort -unique $p044_reset_cutnames($rootname)]]!=$nc || [get_collection_size $p044_reset_cutpins($rootname)]!=$nc} {
  error "P044 per-root cardinality failed $rootname"
 }
 set wanted $p044_reset_sinks($rootname)
 if {$rootname eq "main"} {lappend wanted $p044_main_sync_sink}
 if {[lsort $wanted] ne [p040_reset_names [get_fanouts $p044_reset_root($rootname)]]} {
  error "P044 unexpected per-root raw fanout $rootname actual=[p040_reset_names [get_fanouts $p044_reset_root($rootname)]] expected=[lsort $wanted]"
 }
 puts "P044_RESET_ROOT_TOPOLOGY_PASS $rootname async=$ns recovery_only=$nc sync_extra=[expr {$rootname eq "main"}]"
}
puts "P040_RESET_TOPOLOGY_PASS raw=23 recovery_only=19 reference_timed=4 interstage=13"
foreach name [lsort $p040_reset_pin_names] {puts "P040_RESET_EXACT_RECOVERY_PIN $name"}
# Proven P039 exact pin-only recovery semantics, independently recheck P040 map/fit.
foreach rootname {main audio} {
 set_false_path -setup -from $p044_reset_root($rootname) -to $p044_reset_cutpins($rootname)
}
# Explicit invariant: no broad register/clock endpoint; all removal remains timed.
proc p040_reset_retained_audit {stage} {
 global p040_reset_raw p040_reset_register p040_reset_chains p044_reset_root p044_qual_reg
 set interstage 0; set host_recovery 0; set removed_recovery 0; set removal_count 0
 foreach {stem pin_stem bits domain cut rootname} $p040_reset_chains {
  set prior {}; set arrival {}; set period 0
  set raw $p044_reset_root($rootname)
  foreach kind {setup hold} {set min_$kind 1000000.0}
  for {set i 0} {$i<$bits} {incr i} {
   set rn [format {core_top:ic|%s[%d]} $stem $i]
   set r $p040_reset_register($rn)
   set expclk {}
   switch -- $domain {
    sys {set expclk {ic|clocks|pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk}}
    mclk {set expclk {ic|clocks|apll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk}}
    video {set expclk {ic|clocks|pll|general[1].gpll~PLL_OUTPUT_COUNTER|divclk}}
    ref {set expclk clk_74a}
    default {error "P040 unknown clock domain $domain"}
   }
   set rec [get_timing_paths -recovery -from $raw -to $r -pairs_only -npaths 10 -nworst 10]
   set rec_n [get_collection_size $rec]
   if {$cut} {
    if {$rec_n!=0} {error "P040 recovery exception ineffective $rn"}
    incr removed_recovery
   } else {
    if {$rec_n!=1} {error "P040 host recovery not retained $rn"}
    foreach_in_collection p $rec {
     set rc [get_clock_info -name [get_path_info -to_clock $p]]
     set slack [get_path_info -slack $p]
     if {$rc ne $expclk || ($stage eq "postfit" && $slack<0)} {error "P040 invalid host recovery $rn clock=$rc slack=$slack"}
     puts "P040_RESET_HOST_RECOVERY $rn slack=$slack"
    }
    incr host_recovery
   }
   set rem [get_timing_paths -removal -from $raw -to $r -pairs_only -npaths 10 -nworst 10]
   if {[get_collection_size $rem]!=1} {error "P040 raw removal not retained $rn"}
   foreach_in_collection p $rem {
    set rc [get_clock_info -name [get_path_info -to_clock $p]]
    set fromclk [get_clock_info -name [get_path_info -from_clock $p]]
    set slack [get_path_info -slack $p]
    set period [get_clock_info -period [get_path_info -to_clock $p]]
    set effective [expr {[get_path_info -data_delay $p]-[get_path_info -clock_skew $p]}]
    if {$rc ne $expclk || $fromclk ne "clk_74a" || ($stage eq "postfit" && $slack<0)} {error "P040 invalid raw removal $rn clock=$rc from=$fromclk slack=$slack"}
    lappend arrival $effective
    puts "P040_RESET_RAW_REMOVAL $rn slack=$slack arrival=$effective period=$period"
   }
   incr removal_count
   if {$i>0} {
    foreach kind {setup hold} {
     set ps [get_timing_paths -$kind -from $prior -to $r -pairs_only -npaths 10 -nworst 10]
     if {[get_collection_size $ps]!=1} {error "P040 missing one reset interstage $kind path $rn"}
     foreach_in_collection p $ps {
      set fc [get_clock_info -name [get_path_info -from_clock $p]]
      set tc [get_clock_info -name [get_path_info -to_clock $p]]
      set slack [get_path_info -slack $p]
      if {$fc ne $expclk || $tc ne $expclk || ($stage eq "postfit" && $slack<0)} {error "P040 invalid reset interstage $kind $rn clock=$fc/$tc slack=$slack"}
      set min_$kind [expr {min([set min_$kind],$slack)}]
      puts "P040_RESET_INTERSTAGE $rn $kind slack=$slack"
     }
    }
    incr interstage
   }
   set prior $r
  }
  set arrive [lsort -real $arrival]
  set spread [expr {[lindex $arrive end]-[lindex $arrive 0]}]
  puts "P040_RESET_RELEASE_SPREAD $stem period=$period spread=$spread margin=[expr {$period-$spread}] min_setup=$min_setup min_hold=$min_hold"
  # Conservative half-period bound. Pre-map data-delay estimates not accepted as final proof.
  if {$period<=0 || ($stage eq "postfit" && $spread>=($period/2.0))} {error "P040 unsafe release skew $stem"}
  # Final synchronizer Q is not exempt. Check retained worst downstream paths in
  # each supported timing class, including remaining downstream async resets.
  foreach kind {setup hold recovery removal} {
   set ps [get_timing_paths -$kind -from $prior -pairs_only -npaths 1 -nworst 1]
   set n [get_collection_size $ps]
   if {$kind in {setup hold} && $n!=1} {error "P040 no final-Q $kind path $stem"}
   foreach_in_collection p $ps {
    set slack [get_path_info -slack $p]
    set dst [get_node_info -name [get_path_info -to $p]]
    if {$stage eq "postfit" && $slack<0} {error "P040 failed final-Q $kind $stem -> $dst slack=$slack"}
    puts "P040_RESET_FINAL_Q $stem $kind slack=$slack dst=$dst"
   }
  }
 }
 if {$interstage!=13 || $host_recovery!=4 || $removed_recovery!=19 || $removal_count!=23} {error "P040 invalid retained path totals"}
 # Assert all 15 qualifier synchronous path pairs, including main stable[7]
 # -> audio_stable[0]. Both launch/latch clocks MUST be clk_74a. Never cut.
 set qcount 0
 foreach qual {main audio} {
  for {set i 0} {$i<8} {incr i} {
   if {$qual eq "main" && $i==0} {continue}
   set dst $p044_qual_reg($qual,$i)
   if {$i==0} {set src $p044_qual_reg(main,7)} else {set src $p044_qual_reg($qual,[expr {$i-1}])}
   foreach kind {setup hold} {
    set ps [get_timing_paths -$kind -from $src -to $dst -pairs_only -npaths 10 -nworst 10]
    if {[get_collection_size $ps]!=1} {error "P044 missing qualifier timed $kind pair $qual/$i"}
    foreach_in_collection p $ps {
     set fc [get_clock_info -name [get_path_info -from_clock $p]]
     set tc [get_clock_info -name [get_path_info -to_clock $p]]
     set slack [get_path_info -slack $p]
     if {$fc ne "clk_74a" || $tc ne "clk_74a" || ($stage eq "postfit" && $slack<0)} {error "P044 qualifier $kind failure $qual/$i $fc/$tc slack=$slack"}
     puts "P044_QUALIFIER_TIMED $qual/$i $kind slack=$slack"
    }
   }
   incr qcount
  }
 }
 if {$qcount!=15} {error "P044 qualifier path count changed"}
 puts "P044_QUALIFIER_TIMING_PASS $stage setup_pairs=15 hold_pairs=15 main_to_audio_pair=timed"
 foreach kind {recovery removal} {
  set ps [get_timing_paths -$kind -npaths 1 -nworst 1]
  if {[get_collection_size $ps]!=1} {error "P040 no remaining global $kind path"}
  foreach_in_collection p $ps {
   set slack [get_path_info -slack $p]
   puts "P040_GLOBAL_RESET_WNS $kind $slack"
   if {$stage eq "postfit" && $slack<0} {error "P040 remaining global $kind failure $slack"}
  }
 }
 puts "P040_RESET_RETAINED_AUDIT_PASS $stage recovery_removed=19 host_retained=4 removal_retained=23 interstage=13"
}





