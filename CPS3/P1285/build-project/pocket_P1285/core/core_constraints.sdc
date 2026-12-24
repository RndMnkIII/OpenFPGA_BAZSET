# P015 FIRST FIT only. APF's official SDC defines reference clocks and
# derive_pll_clocks. Related generated clocks remain timed. No fabricated
# external part/board I/O min/max: fitted reports are preliminary and such
# paths remain physically unqualified. Counts below are source-derived;
# absent/optimized alias is reported explicitly, not silently waived.

proc cps3_regex_registers {pat} {
 set names {}
 foreach_in_collection n [get_registers -nowarn *] {
  set name [get_node_info -name $n]
  if {[regexp -- $pat $name]} {lappend names $name}
 }
 if {[llength $names]==0} {return [get_registers -nowarn __NO_MATCH__]}
 return [get_registers -nowarn $names]
}
proc cps3_counted_bundle {label frompat topat expected maxns} {
 set a [cps3_regex_registers $frompat]
 set b [cps3_regex_registers $topat]
 set na [get_collection_size $a]
 set nb [get_collection_size $b]
 if {$na != $expected || $nb != $expected} {
   puts "P015_CONSTRAINT_AUDIT_MISMATCH $label source=$na target=$nb expected=$expected"
   if {$na==0 || $nb==0} {return}
 }
 puts "P015_CDC_BUNDLE $label bits=$expected max_ns=$maxns"
 set_max_delay -from $a -to $b $maxns
 set_min_delay -from $a -to $b 0.0
}
# Future physical verification requires checking that these proposed max
# budgets remain shorter than actual held mailbox windows across PVT.
cps3_counted_bundle mem_response {.*p005_physical_cdc:crossing\|response_mailbox(\[[0-9]+\])?$} {.*p005_physical_cdc:crossing\|s_dout(\[[0-9]+\])?$} 128 8.0
# P516: raw SDR paired high half now captured by a game-domain register.
# This fragment REPLACES P515 direct raw->RX bank RAM exception. Do not append.
# Exact physical bit collections are validated before applying any constraints.
# Stage->RX RAM remains normally timed by native game clock.
proc p516_pair_stage_bus {label prefix bank} {
 set match [format {%s} $bank]
 set bits [dict create]
 set original [dict create]
 set seen [dict create]
 foreach_in_collection rr [get_registers -nowarn *] {
  set n [get_node_info -name $rr]
  if {[string first $prefix $n]!=0} {continue}
  set suffix [string range $n [string length $prefix] end]
  if {![string match "$bank*" $suffix]} {continue}
  set pat [format {^%s\[([0-9]+)\](~DUPLICATE[0-9]*)?$} $match]
  if {![regexp -- $pat $suffix _ bit replica] || ![string is integer -strict $bit] || $bit<0 || $bit>127 || [dict exists $seen $n]} {
   error "P516 $label unsupported stage endpoint $n"
  }
  dict set seen $n 1
  dict lappend bits $bit $n
  if {$replica eq ""} {
   if {[dict exists $original $bit]} {error "P516 $label duplicate logical original $bit"}
   dict set original $bit 1
  }
 }
 if {[dict size $original]!=128 || [dict size $bits]!=128} {error "P516 $label endpoint coverage !=128"}
 set result [dict create]
 for {set i 0} {$i<128} {incr i} {
  if {![dict exists $original $i] || ![dict exists $bits $i]} {error "P516 $label missing logical endpoint $i"}
  set want [lsort [dict get $bits $i]]
  set actual {}
  foreach_in_collection rr [get_registers -nowarn $want] {lappend actual [get_node_info -name $rr]}
  if {[lsort $actual] ne $want} {error "P516 $label endpoint resolution drift at $i"}
  dict set result $i $want
 }
 puts "P516_PAIR_STAGE_BUS $label logical=128 physical=[dict size $seen]"
 return $result
}
proc p516_pair_stage_collections {} {
 set root {core_top:ic|p008_pocket_qos_shell:cps3|}
 set raw_prefix [format {%sp006_memory_pipeline:physical|p005_memory_pins:pins|p004_sdram_controller:sdram|} $root]
 set raw [p516_pair_stage_bus raw $raw_prefix pair_hi]
 set staged [p516_pair_stage_bus game_stage $root runtime_dout_hi]
 return [list $raw $staged]
}
proc p516_apply_pair_stage {} {
 lassign [p516_pair_stage_collections] raw staged
 # All 128 source+target bit collections proved and resolved before any call.
 for {set i 0} {$i<128} {incr i} {
  set src [get_registers -nowarn [dict get $raw $i]]
  set dst [get_registers -nowarn [dict get $staged $i]]
  set_max_delay -from $src -to $dst 8.0
  set_false_path -hold -from $src -to $dst
 }
 puts "P516_PAIR_STAGE_APPLIED 128 exact same-bit max8ns hold-only; no RX RAM exception"
}
p516_apply_pair_stage
cps3_counted_bundle loader_write_gray {.*p006_batch_ingress:u_ingress\|wg(\[[0-9]+\])?$} {.*p006_batch_ingress:u_ingress\|w1(\[[0-9]+\])?$} 7 12.0
cps3_counted_bundle loader_read_gray {.*p006_batch_ingress:u_ingress\|rg(\[[0-9]+\])?$} {.*p006_batch_ingress:u_ingress\|r1(\[[0-9]+\])?$} 7 9.0
cps3_counted_bundle loader_response {.*p006_batch_ingress:u_ingress\|response_code(\[[0-9]+\])?$} {.*p006_batch_ingress:u_ingress\|code1(\[[0-9]+\])?$} 2 8.0
cps3_counted_bundle controller_mail {.*p008_qos_game_batch_shell:game\|keys_mail(\[[0-9]+\])?$} {.*p008_qos_game_batch_shell:game\|keys_sys(\[[0-9]+\])?$} 64 8.0
# P515 isolated candidate only: alias-aware audio Gray pointer constraints.
# Replace ONLY the two original cps3_counted_bundle calls for audio_write_gray
# and audio_read_gray; do not append so no duplicate constraint precedence.
# RTL: togray(n)=n^(n>>1), hence Gray MSB == binary MSB at AW=3.
# All four logical bits must be present, including physical replicas.
# Retain original 9 ns / 70 ns max. Write stage1 exact physical pairs only: hold asynchronous;
# retain read stage1 min0 pending actual routed read evidence.
proc p515_audio_gray_collect {gp bp dp} {
  set srcs [dict create]
  set dsts [dict create]
  set roots {}
  set sp [format {^(.*p003_audio_i2s:u_i2s)\|(%s|%s)\[([0-3])\](~DUPLICATE[0-9]*)?$} $gp $bp]
  set dpatt [format {^(.*p003_audio_i2s:u_i2s)\|%s\[([0-3])\](~DUPLICATE[0-9]*)?$} $dp]
  foreach_in_collection r [get_registers -nowarn *] {
    set n [get_node_info -name $r]
    if {[regexp -- $sp $n whole root kind bit suffix]} {
      if {$kind eq $gp || $bit == 3} {
        dict lappend srcs $bit $n
        lappend roots $root
      }
    }
    if {[regexp -- $dpatt $n whole root bit suffix]} {
      dict lappend dsts $bit $n
      lappend roots $root
    }
  }
  if {[llength [lsort -unique $roots]] != 1} {
    error "P515 audio Gray must resolve one exact FIFO instance: $gp $dp"
  }
  set result {}
  for {set bit 0} {$bit<4} {incr bit} {
    if {![dict exists $srcs $bit] || ![dict exists $dsts $bit]} {
      error "P515 audio Gray missing logical endpoint $gp $dp bit=$bit"
    }
    set sn [lsort -unique [dict get $srcs $bit]]
    set dn [lsort -unique [dict get $dsts $bit]]
    set s [get_registers -nowarn $sn]
    set d [get_registers -nowarn $dn]
    if {[get_collection_size $s] != [llength $sn] ||
        [get_collection_size $d] != [llength $dn]} {
      error "P515 audio Gray physical endpoint resolution mismatch $gp $dp bit=$bit"
    }
    lappend result [list $bit $s $d $sn $dn]
  }
  return $result
}
# Collect both directions before issuing any new constraint.
set p515_audio_w [p515_audio_gray_collect wgray wbin wgray_r1]
set p515_audio_r [p515_audio_gray_collect rgray rbin rgray_w1]
foreach {label bitsets budget} [list write $p515_audio_w 9.0 read $p515_audio_r 70.0] {
  foreach row $bitsets {
    lassign $row bit s d sn dn
    # Bit-specific source/destination only. Neither stage 2, binary low
    # bits, payload, nor same-clock fanouts are covered by these constraints.
    set_max_delay -from $s -to $d $budget
    if {$label eq "write"} {
      # Strictly require the four actual routed P515 aliases. Reject a new
      # topology or replica pending independent same-bit path re-audit.
      set base {core_top:ic|p008_pocket_qos_shell:cps3|p008_qos_game_batch_shell:game|p003_audio_i2s:u_i2s|}
      set srcreg [expr {$bit == 3 ? "wbin" : "wgray"}]
      set exactsrc [format {%s%s[%d]} $base $srcreg $bit]
      set exactdst [format {%swgray_r1[%d]} $base $bit]
      # P521: collector already verifies every exact logical bit, same instance and replica name.
      # Retain exact stage-one sink and original source; accept only collected same-bit replicas.
      if {$exactsrc ni $sn || $dn ne [list $exactdst]} {error "P521 write Gray stage1 original endpoint drift"}
      if {$sn ne [list $exactsrc]} {puts "P521_AUDIO_GRAY_REPLICA bit=$bit source=$sn"}
      set_false_path -hold -from $s -to $d
      puts "P516_WRITE_GRAY_STAGE1_HOLD_ONLY bit=$bit max_ns=$budget source=$sn dest=$dn"
    } else {
      set_min_delay -from $s -to $d 0.0
      puts "P515_AUDIO_GRAY_ALIAS $label bit=$bit max_ns=$budget min_ns=0.0 source=$sn dest=$dn"
    }
  }
}
# Only exclude first scalar synchronizer capture (preserve sync->sync).
# No broad group applied between PLL/memory/video/audio clocks.
proc cps3_scalar_first {label pattern} {
 set d [get_registers -nowarn $pattern]
 if {[get_collection_size $d] != 1} {
   puts "P015_CONSTRAINT_AUDIT_MISMATCH $label destination=[get_collection_size $d] expected=1"
   return
 }
 set_false_path -to $d
 puts "P015_CDC_FIRST $label"
}
foreach reg {dst_meta hfault_meta init_meta_h release_meta_h run_meta_h term_meta_h} {
 cps3_scalar_first $reg [format {*p008_pocket_qos_shell:cps3|%s} $reg]
}
foreach reg {lm rm fm} {
 cps3_scalar_first lock_$reg [format {*p008_apf_lock_monitor:lock_monitor|%s} $reg]
}
foreach reg {req_meta ack_meta online_meta fault_meta} {
 cps3_scalar_first phys_$reg [format {*p005_physical_cdc:crossing|%s} $reg]
}
foreach reg {kt1 ka1} {
 cps3_scalar_first pad_$reg [format {*p008_qos_game_batch_shell:game|%s} $reg]
}
foreach reg {online1 link1 fault1 setup1 running1 resp1} {
 cps3_scalar_first ingress_$reg [format {*p006_batch_ingress:u_ingress|%s} $reg]
}
cps3_scalar_first rate_req {*p004_audio_rate_match:u_rate|req_sync1}
derive_clock_uncertainty

# Candidate override for verified mailbox and first-stage synchronizer endpoints only.
# Not a blanket asynchronous clock group. Keep the max data-delay constraints.
proc cps3_mail_hold {label frompat topat} {
 set a [cps3_regex_registers $frompat]
 set b [cps3_regex_registers $topat]
 if {[get_collection_size $a] == 0 || [get_collection_size $b] == 0} {error "Missing verified mailbox endpoints $label"}
 puts "P057_MAIL_HOLD $label source=[get_collection_size $a] dest=[get_collection_size $b]"
 set_false_path -hold -from $a -to $b
}
cps3_mail_hold resp {.*p005_physical_cdc:crossing\|response_mailbox(\[[0-9]+\])?$} {.*p005_physical_cdc:crossing\|s_dout(\[[0-9]+\])?$}
foreach reg {init_meta fault_meta} {
 cps3_scalar_first physical_$reg [format {*p006_memory_pipeline:physical|%s} $reg]
}
# Each sticky diagnostic bit crosses to an independent two-flop synchronizer.
foreach {label pat} {runtime_diag {.*p008_pocket_qos_shell:cps3\|runtime_diag_meta(\[[0-9]+\])?$} boot_diag {.*p027_boot_diag:boot_diag\|meta(\[[0-9]+\])?$} } {
 set d [cps3_regex_registers $pat]
 if {[get_collection_size $d]>0} {
  set_false_path -to $d
  puts "P057_DIAG_FIRST $label bits=[get_collection_size $d]"
 }
}

# Diagnostic-only sticky bits; Gray count changes at most once per runtime completion.
set progress_meta [cps3_regex_registers {.*p008_pocket_qos_shell:cps3\|runtime_progress_meta(\[[0-9]+\])?$}]
if {[get_collection_size $progress_meta]>0} {set_false_path -to $progress_meta}
# Passive display diagnostic snapshot. Only asynchronous first-stage sampler exempt.
set map_diag_meta [cps3_regex_registers {.*p008_pocket_qos_shell:cps3\|map_diag_meta(\[[0-9]+\])?$}]
if {[get_collection_size $map_diag_meta]>0} {set_false_path -to $map_diag_meta}

# P063: async diagnostic-only first stages; retain second-stage timing.
foreach {label pat} {perf {.*p008_pocket_qos_shell:cps3\|perf_meta(\[[0-9]+\])?$} detail {.*p008_pocket_qos_shell:cps3\|detail_meta(\[[0-9]+\])?$}} {
 set d [cps3_regex_registers $pat]
 if {[get_collection_size $d]>0} {set_false_path -to $d; puts "P063_PASSIVE_DIAG_FIRST $label bits=[get_collection_size $d]"}
}

# P478 side mailbox: exact endpoints, no broad asynchronous exception.
# P100 side lane uses a held address and held readback, with two-stage token synchronizers.
# Address has >=2 destination clocks before physical use. Data captured after ACK+GAPs.
set p100_addr [cps3_regex_registers {.*p098_locked_read:side_transport\|address_hold(\[[0-9]+\])?$}]
set p100_pa [cps3_regex_registers {.*p391_psram_shared:ps\|p480_aligned_read16:side_array\|line_l\[(?:[0-9]|1[0-9])\]$}]
set p100_data [cps3_regex_registers {.*p391_psram_shared:ps\|p480_aligned_read16:side_array\|dout(\[[0-9]+\])?$}]
set p100_word [cps3_regex_registers {.*p099_read_stream:side_bridge\|word_hold(\[[0-9]+\])?$}]
foreach {label a b na nb budget} [list side_address $p100_addr $p100_pa 20 20 12.0 side_data $p100_data $p100_word 128 16 12.0] {
 # P102: TimeQuest expands original address names to fitter-generated duplicate
 # registers. Require all 20 distinct logical bits, and constrain ALL physical copies.
 if {$label eq "side_address"} {
   set original {}
   set replicas {}
   foreach_in_collection node $a {
     set name [get_node_info -name $node]
     if {![regexp {.*p098_locked_read:side_transport\|address_hold\[([0-9]+)\](~DUPLICATE[0-9]*)?$} $name whole bit suffix] || $bit<0 || $bit>=20} {error "P102 unexpected address endpoint $name"}
     if {$suffix eq ""} {lappend original $bit} else {lappend replicas $bit}
   }
   if {[llength $original]!=20 || [llength [lsort -unique $original]]!=20 || [get_collection_size $b]!=20} {error "P102 address logical endpoint mismatch"}
   puts "P102_ADDRESS_REPLICA_AUDIT logical=20 physical=[get_collection_size $a] replicas=$replicas"
 } elseif {[get_collection_size $a]!=$na || [get_collection_size $b]!=$nb} {error "P100 CDC endpoint mismatch $label [get_collection_size $a]/[get_collection_size $b] expected $na/$nb"}
 set_max_delay -from $a -to $b $budget
 set_false_path -hold -from $a -to $b
 puts "P100_CDC_BUNDLE $label $na/$nb max=$budget"
}
foreach reg {req_sync ack_sync release_sync online_sync fault_sync} {
 set d [cps3_regex_registers [format {.*p098_locked_read:side_transport\|%s\[0\]$} $reg]]
 if {[get_collection_size $d]!=1} {error "P100 synchronizer endpoint mismatch $reg"}
 set_false_path -to $d
 puts "P100_CDC_FIRST $reg"
}


# P373 recorder control synchronizer first stages; sealed data path needs separate timing review.
foreach {label pat} {rec_enable {.*p008_pocket_qos_shell:cps3\|rec_enable_meta$} rec_state {.*p008_pocket_qos_shell:cps3\|rec_state_meta(\[[0-9]+\])?$}} {
 set d [cps3_regex_registers $pat]
 if {[get_collection_size $d]>0} {set_false_path -to $d}
}

# P514 AUDIO PAYLOAD CANDIDATE ONLY: 8 words x 32 bits, exact endpoints.
# Ownership: source publishes the whole word and Gray pointer simultaneously.
# Reader can observe that pointer only after two mclk synchronizer stages;
# read decision uses pre-edge wgray_r2. Reverse Gray protects FIFO overflow.
# Do NOT waive Gray synchronizers, serializer, control, reset, or clocks.
proc p514_audio_named_regs {pat expected} {
 set d [dict create]
 foreach_in_collection n [get_registers -nowarn *] {
  set name [get_node_info -name $n]
  if {[regexp -- $pat $name whole idx]} {
   if {$idx<0 || $idx>=$expected || [dict exists $d $idx]} {error "P514 audio duplicate/out-of-bounds endpoint $name"}
   dict set d $idx $name
  }
 }
 if {[dict size $d]!=$expected} {error "P514 audio register mismatch [dict size $d]/$expected"}
 for {set i 0} {$i<$expected} {incr i} {
  if {![dict exists $d $i]} {error "P514 audio missing endpoint $i"}
 }
 return $d
}
set p514_payload_from [p514_audio_named_regs {.*p003_audio_i2s:u_i2s\|fifo~([0-9]+)$} 256]
set p514_payload_to [p514_audio_named_regs {.*p003_audio_i2s:u_i2s\|frame\[([0-9]+)\]$} 32]
# Exact entire hierarchy is invariant, not just equal regex suffix.
set p514_audio_prefix {core_top:ic|p008_pocket_qos_shell:cps3|p008_qos_game_batch_shell:game|p003_audio_i2s:u_i2s|}
foreach {reglist kind} [list $p514_payload_from fifo $p514_payload_to frame] {
 dict for {idx name} $reglist {
  if {$kind eq "fifo"} {set expected_name [format {%sfifo~%d} $p514_audio_prefix $idx]} else {set expected_name [format {%sframe[%d]} $p514_audio_prefix $idx]}
  if {$name ne $expected_name} {error "P514 payload unexpected instance or endpoint $name"}
 }
}
# Check all 256 originals and reject any unaccounted physical replicas/renames,
# rather than silently failing to constrain them.
foreach_in_collection n [get_registers -nowarn *] {
 set name [get_node_info -name $n]
 if {[string first $p514_audio_prefix $name] != 0} {continue}
 set suffix [string range $name [string length $p514_audio_prefix] end]
 if {[regexp {^(fifo|frame)(~|\[)} $suffix] && ![regexp {^(fifo~[0-9]+|frame\[[0-9]+\])$} $suffix]} {
  error "P514 payload unaccounted physical endpoint $name"
 }
}
for {set bit 0} {$bit<32} {incr bit} {
 set names {}
 for {set word 0} {$word<8} {incr word} {
  lappend names [dict get $p514_payload_from [expr {32*$word+$bit}]]
 }
 set a [get_registers -nowarn $names]
 set b [get_registers -nowarn [list [dict get $p514_payload_to $bit]]]
 if {[get_collection_size $a]!=8 || [get_collection_size $b]!=1} {
  error "P514 audio collection mismatch bit=$bit"
 }
 set_max_delay -from $a -to $b 40.0
 set_false_path -hold -from $a -to $b
}
puts "P514_AUDIO_PAYLOAD_CANDIDATE 256 exact source bits, 32 frame bits, 256 same-bit pairs, max 40ns, hold-only"

# P521 SD mailbox bundled-data protocol: exact endpoint roots and held data only.
# demand_tag captured on demand toggle, held through synchronized response; fill_offset
# samples only after demand_sync[2]. host_error stable from publish edge through next
# request; sampled only when publish_sync[2] equals demand in G_FILL. 8ns is less
# than either receiving clock period; second and later sync stages remain timed.
set p521_sd_root {core_top:ic|p008_pocket_qos_shell:cps3|p517_sd_page_cache:sd_cache|}
# P586: include original and every exact same-logical-bit physical replica.
# No wildcard exception; fail if the original or any collection differs.
proc p586_exact_family {label name} {
 set names {}
 foreach_in_collection n [get_registers -nowarn *] {
   set actual [get_node_info -name $n]
   if {$actual eq $name} {
     lappend names $actual
   } elseif {[string first [format {%s~DUPLICATE} $name] $actual]==0} {
     set suffix [string range $actual [string length $name] end]
     if {![regexp {^~DUPLICATE[0-9]*$} $suffix]} {error "$label unexpected replica $actual"}
     lappend names $actual
   }
 }
 if {$name ni $names} {error "$label exact original absent $name"}
 set c [get_registers -nowarn $names]
 set got {}
 foreach_in_collection n $c {lappend got [get_node_info -name $n]}
 if {[lsort -unique $got] ne [lsort -unique $names]} {error "$label exact replica coverage mismatch $name got=$got expected=$names"}
 if {[llength $names]>1} {puts "P586_REPLICA_COVERAGE $label $names"}
 return $c
}
proc p521_exact_one {name} {return [p586_exact_family "P521 SD" $name]}
# P867 draft exact held sector-tag/half and way bit endpoints.
for {set bit 1} {$bit<12} {incr bit} {
 set a [p521_exact_one [format {%sdemand_tag[%d]} $p521_sd_root $bit]]
 set b [p521_exact_one [format {%sfill_offset[%d]} $p521_sd_root [expr {$bit+11}]]]
 set_max_delay -from $a -to $b 8.0
 set_false_path -hold -from $a -to $b
}
set a [p521_exact_one [format {%sdemand_tag[0]} $p521_sd_root]]
set b [p521_exact_one [format {%shost_half} $p521_sd_root]]
set_max_delay -from $a -to $b 8.0
set_false_path -hold -from $a -to $b
for {set bit 0} {$bit<3} {incr bit} {
 set a [p521_exact_one [format {%sway[%d]} $p521_sd_root $bit]]
 set b [p521_exact_one [format {%shost_way[%d]} $p521_sd_root $bit]]
 set_max_delay -from $a -to $b 8.0
 set_false_path -hold -from $a -to $b
}
foreach signal {demand publish} {
 set a [p521_exact_one [format {%s%s} $p521_sd_root $signal]]
 set b [p521_exact_one [format {%s%s_sync[0]} $p521_sd_root $signal]]
 set_false_path -from $a -to $b
}
# All functional logic from game_error remains normally timed.
set a [p521_exact_one [format {%shost_error} $p521_sd_root]]
set b [p521_exact_one [format {%sgame_error} $p521_sd_root]]
set_max_delay -from $a -to $b 8.0
set_false_path -hold -from $a -to $b
puts "P867_SD_CDC 12 tag/half bits, 2 way bits, 2 first-stage toggles, 1 game_error endpoint, max8ns hold-only"

# P521 title admission CDC; proposed isolated constraints only.
# One asset per shared cold reset. Source asserts one immutable mailbox bit
# and holds it until sys reset; sticky duplicate status also holds until reset.
# Each bit has an independent two-register host-clock synchronizer.
# Waive ONLY exact sys-domain source -> matching host meta stage paths.
# The meta -> sync stage, all system/host functional logic, and reset timing
# remain normally timed. No asynchronous clock groups or generic wildcards.
set p521_title_root {core_top:ic|p008_pocket_qos_shell:cps3|p521_sd_title_admit:sd_title_epoch|}
proc p521_title_exact_reg {name} {return [p586_exact_family "P521 title" $name]}
# Resolve all twelve endpoints before setting any exceptions. This avoids
# partially applying an exception in an otherwise invalid collection.
set p521_title_pairs {}
for {set i 0} {$i < 3} {incr i} {
  set src [p521_title_exact_reg [format {%ssys_mailbox[%d]} $p521_title_root $i]]
  set meta [p521_title_exact_reg [format {%smailbox_meta[%d]} $p521_title_root $i]]
  set sync [p521_title_exact_reg [format {%smailbox_sync[%d]} $p521_title_root $i]]
  lappend p521_title_pairs [list $src $meta $sync]
}
set src [p521_title_exact_reg ${p521_title_root}sys_duplicate]
set meta [p521_title_exact_reg ${p521_title_root}dup_meta]
set sync [p521_title_exact_reg ${p521_title_root}dup_sync]
lappend p521_title_pairs [list $src $meta $sync]
if {[llength $p521_title_pairs] != 4} {error "P521 title CDC pair count drift"}
foreach p $p521_title_pairs {
  lassign $p a b downstream
  set_false_path -from $a -to $b
  # Do not waive $b -> $downstream. Must be timed/checked after fit.
}
puts "P521_TITLE_CDC exactly 4 source-to-first-stage pairs; host second stages retained"


# P539 experimental only: exact mailbox/stream CDC endpoint collections.
# Intentionally fails closed if disabled/optimized away or if the fitter
# changes a register name, logical bit, or instance. Use only on P539 stage.
set p539_phys_root {core_top:ic|p008_pocket_qos_shell:cps3|p006_memory_pipeline:physical|}
set p539_mail_root ${p539_phys_root}p005_physical_cdc:crossing|
set p539_stream_root ${p539_phys_root}p539_stream_cdc:stream_cdc|

# Collect original names and same-logical-bit replicas. For Gray pointer MSB
# only, registered binary MSB is allowed as a logical alias (Gray == binary).
# Keep exact original/alias name requirements; no fallback wildcard exception.
proc p539_exact_regs {index label originals} {
  set seen {}
  set rootfound 0
  foreach orig $originals {
    if {![dict exists $index $orig]} {continue}
    foreach name [dict get $index $orig] {
      if {$name eq $orig} {
        lappend seen $name
        set rootfound 1
      } elseif {[string first "${orig}~DUPLICATE" $name] == 0} {
        set suffix [string range $name [string length $orig] end]
        if {![regexp {^~DUPLICATE[0-9]*$} $suffix]} {
          error "P539 $label unexpected replica syntax: $name"
        }
        lappend seen $name
      }
    }
  }
  set seen [lsort -unique $seen]
  if {!$rootfound || [llength $seen]==0} {
    error "P539 $label missing original endpoint(s) $originals"
  }
  set col [get_registers -nowarn $seen]
  set got {}
  foreach_in_collection node $col {
    lappend got [get_node_info -name $node]
  }
  if {[lsort $got] ne $seen} {
    error "P539 $label physical endpoint collection drift: got=$got expected=$seen"
  }
  return [list $col $seen]
}

proc p539_bus_name {root name bit} {
  return [format {%s%s[%d]} $root $name $bit]
}

# Packed request: {stream[173],bank[172:171],wr[170],addr[169:144],
# din[143:16],dsn[15:0]}. Lower 173 bits unchanged from P521.
proc p539_mail_target {root bit} {
  if {$bit<16} {return [p539_bus_name $root d_dsn $bit]}
  if {$bit<144} {return [p539_bus_name $root d_din [expr {$bit-16}]]}
  if {$bit<170} {return [p539_bus_name $root d_addr [expr {$bit-144}]]}
  if {$bit==170} {return ${root}d_wr}
  if {$bit<173} {return [p539_bus_name $root d_bank [expr {$bit-171}]]}
  if {$bit==173} {return ${root}d_stream}
  error "P539 unsupported mailbox bit $bit"
}

proc p539_collect {mail stream} {
  set all_names {}
  set index [dict create]
  foreach_in_collection node [get_registers -nowarn *] {
    set name [get_node_info -name $node]
    lappend all_names $name
    set base $name
    regsub {~DUPLICATE.*$} $name {} base
    dict lappend index $base $name
  }
  set mailpairs {}
  set graypairs {}
  set scalarpairs {}
  set coverage {}
  # P584: actual P583 post-map netlist, full-line transport load_mode=0.
  # dsn is constant zero in the owner; destination d_dsn[0] is a
  # local reset-one/transaction-zero register, not a mailbox crossing.
  # P661: actual P654 mapping retains address bit 1, exact source/target
  # pair verified by TimeQuest. Retain same held-data delay/hold policy.
  for {set i 0} {$i<16} {incr i} {
    set src [p539_bus_name $mail request_mailbox $i]
    set dst [p539_mail_target $mail $i]
    if {[dict exists $index $src]} {error "P584 constant mask source reappeared $src"}
    if {$i==0} {
      lassign [p539_exact_regs $index "P584 local mask reset register" [list $dst]] local_mask names
      lappend coverage {*}$names
    } elseif {[dict exists $index $dst]} {error "P584 unexpected mask register $dst"}
  }
  # Discover all endpoint names before adding any timing exception.
  for {set i 16} {$i<174} {incr i} {
    lassign [p539_exact_regs $index "mail source $i" [list [p539_bus_name $mail request_mailbox $i]]] a sn
    lassign [p539_exact_regs $index "mail target $i" [list [p539_mail_target $mail $i]]] b dn
    lappend mailpairs [list $i $a $b $sn $dn]
    lappend coverage {*}$sn {*}$dn
  }
  # The stream admit pulse is a second physical capture of mailbox bit 173.
  lassign [p539_exact_regs $index "stream admit source" [list [p539_bus_name $mail request_mailbox 173]]] a sn
  lassign [p539_exact_regs $index "stream admit target" [list [format {%sd_stream_admit} $mail]]] b dn
  lappend mailpairs [list 173 $a $b $sn $dn]
  lappend coverage {*}$sn {*}$dn
  foreach {gray binary meta sync direction} {wgray wbin wmeta wsync write rgray rbin rmeta rsync read} {
    for {set i 0} {$i<6} {incr i} {
      set names [list [p539_bus_name $stream $gray $i]]
      if {$i==5} {lappend names [p539_bus_name $stream $binary $i]}
      lassign [p539_exact_regs $index "$direction Gray source $i" $names] a sn
      lassign [p539_exact_regs $index "$direction Gray stage1 $i" [list [p539_bus_name $stream $meta $i]]] b dn
      lassign [p539_exact_regs $index "$direction Gray stage2 $i" [list [p539_bus_name $stream $sync $i]]] downstream stage2
      lappend graypairs [list $direction $i $a $b $sn $dn $stage2]
      lappend coverage {*}$sn {*}$dn {*}$stage2
    }
  }
  foreach {from meta sync} {retire_tag retmeta retsync mem_fault fmeta fsync} {
    lassign [p539_exact_regs $index "$from source" [list ${stream}$from]] a sn
    lassign [p539_exact_regs $index "$from stage1" [list ${stream}$meta]] b dn
    lassign [p539_exact_regs $index "$from stage2" [list ${stream}$sync]] downstream stage2
    lappend scalarpairs [list $from $a $b $sn $dn $stage2]
    lappend coverage {*}$sn {*}$dn {*}$stage2
  }
  # Reject unexpected bit ranges, aliases, replicas, or renames of constrained
  # registers. Previously unrelated registers, including reset synchronizers,
  # remain normally timed.
  foreach name $all_names {
    if {[string first {p539_stream_cdc:} $name]>=0 && [string first $stream $name]!=0} {
      error "P539 unexpected stream instance $name"
    }
    if {[string first $mail $name]==0} {
      set local [string range $name [string length $mail] end]
      if {[regexp {^(request_mailbox|d_dsn|d_din|d_addr|d_wr|d_bank|d_stream|d_stream_admit)(\[|~|$)} $local] && $name ni $coverage} {
        error "P539 unaccounted mailbox endpoint $name"
      }
    }
    if {[string first $stream $name]==0} {
      set local [string range $name [string length $stream] end]
      if {[regexp {^(wgray|rgray|wmeta|rmeta|wsync|rsync|retire_tag|mem_fault|retmeta|retsync|fmeta|fsync)(\[|~|$)} $local] && $name ni $coverage} {
        error "P539 unaccounted stream endpoint $name"
      }
    }
  }
  if {[llength $mailpairs]!=159 || [llength $graypairs]!=12 || [llength $scalarpairs]!=2} {
    error "P539 collected endpoint coverage drift"
  }
  return [list $mailpairs $graypairs $scalarpairs]
}

proc p539_apply {mail stream} {
  lassign [p539_collect $mail $stream] mailpairs graypairs scalarpairs
  # 12ns request budget inherited from P521; original source fields held
  # across launch, retirement, and source completion.
  foreach row $mailpairs {
    lassign $row i a b sn dn
    set_max_delay -from $a -to $b 12.0
    set_false_path -hold -from $a -to $b
    if {$i==173} {puts "P539_STREAM_MAILBOX_BIT bit=$i source=$sn dest=$dn"}
  }
  # 9ns both directions is lower than source periods (60/96MHz).
  # Routed interbit skew/delay checks remain mandatory; no setup false paths.
  foreach row $graypairs {
    lassign $row direction i a b sn dn stage2
    set_max_delay -from $a -to $b 9.0
    set_false_path -hold -from $a -to $b
    puts "P539_GRAY_STAGE1 $direction bit=$i source=$sn dest=$dn stage2_timed=$stage2 max_ns=9.0"
  }
  # Only the exact retire/fault source -> first synchronizer stages waived.
  foreach row $scalarpairs {
    lassign $row from a b sn dn stage2
    set_false_path -from $a -to $b
    puts "P539_SCALAR_STAGE1 $from source=$sn dest=$dn stage2_timed=$stage2"
  }
  puts "P539_STREAM_CDC_APPLIED mailbox=159 (158 live bits plus one extra stream-admit destination; 16 optimized) gray=12 scalar=2 stage2_timed=14"
}
p539_apply $p539_mail_root $p539_stream_root

# P586 reset protocol audit: waive only raw assertion paths to the
# local asynchronous-assert/synchronous-release chain registers.
# All paths between stages, downstream local reset/data paths remain timed.
set p586_game {core_top:ic|p008_pocket_qos_shell:cps3|p008_qos_game_batch_shell:game|}
set p586_shell {core_top:ic|p008_pocket_qos_shell:cps3|}
set p586_clock {core_top:ic|p015_clock_provider:clocks|}
# Audio rate matcher and serializer share identical two-bit reset chains.
proc p586_reset_alias {label aliases} {
 set active {}
 foreach_in_collection n [get_registers -nowarn *] {
   set actual [get_node_info -name $n]
   foreach orig $aliases {if {$actual eq $orig} {lappend active $orig}}
 }
 if {[llength $active]==0} {error "P586 reset chain missing $label"}
 set names {}
 foreach a [lsort -unique $active] {
   set c [p586_exact_family $label $a]
   foreach_in_collection n $c {lappend names [get_node_info -name $n]}
 }
 return [get_registers -nowarn [lsort -unique $names]]
}
set audio_raw [p586_exact_family "audio raw hold" [format {%shold_reset} $p586_game]]
foreach {a b} {wreset src_reset rreset dst_reset} {
 for {set i 0} {$i<2} {incr i} {
  set aliases [list [format {%sp003_audio_i2s:u_i2s|%s[%d]} $p586_game $a $i] [format {%sp004_audio_rate_match:u_rate|%s[%d]} $p586_game $b $i]]
  set sink [p586_reset_alias "audio raw reset $a $i" $aliases]
  set_false_path -from $audio_raw -to $sink
 }
}
# SD cache reset = game_reset || sys_rst || sd_slot0_update, only
# enters host_rs/game_rs async control inputs.
set cache_root [format {%sp517_sd_page_cache:sd_cache|} $p586_shell]
set cache_sources [list [format {%ssys_release[1]} $p586_shell] [format {%ssys_rst[1]} $p586_game] [format {%sp008_apf_spi:apf|slot_update_d} $p586_shell] [format {%sp008_apf_spi:apf|p008_core_bridge_cmd:cmd|dataslot_update} $p586_shell]]
for {set i 0} {$i<16} {incr i} {lappend cache_sources [format {%sp008_apf_spi:apf|p008_core_bridge_cmd:cmd|dataslot_update_id[%d]} $p586_shell $i]}
set cache_sinks {}
foreach bus {host_rs game_rs} {
 for {set i 0} {$i<3} {incr i} {
  lappend cache_sinks [p586_exact_family "SD raw reset stage" [format {%s%s[%d]} $cache_root $bus $i]]
 }
}
foreach src $cache_sources {
 set a [p586_exact_family "SD raw reset driver" $src]
 foreach b $cache_sinks {set_false_path -from $a -to $b}
}
# The title sys_alive shift chain asynchronously asserts from sys_rst.
set a [p586_exact_family "title raw reset" [format {%ssys_release[1]} $p586_shell]]
for {set i 0} {$i<2} {incr i} {
 set b [p586_exact_family "title raw reset stage" [format {%sp521_sd_title_admit:sd_title_epoch|sys_alive[%d]} $p586_shell $i]]
 set_false_path -from $a -to $b
}
# Cold reset state directly asserts the top-level local release chains.
set a [p586_exact_family "cold reset" [format {%sstate.WAIT} $p586_clock]]
foreach bus {host_release sys_release} {
 for {set i 0} {$i<2} {incr i} {
   set b [p586_exact_family "cold reset release stage" [format {%s%s[%d]} $p586_shell $bus $i]]
   set_false_path -from $a -to $b
 }
}
puts "P586_RESET_RAW_ASSERTION_APPLIED audio SD title top local releases; downstream data and interstage timing retained"

# Candidate only: constraints for held side address and async FIFO payload.
# P098 address_hold is stable before req_sync[1] and throughout WAIT_ACK/DROP.
# P391 side_legal is recomputed every destination edge, consumed only on d_req
# after request token traverses the two destination synchronizer stages.
# Match all logical address bits (including replicas) to exact side_legal.
set root {core_top:ic|p008_pocket_qos_shell:cps3|p006_memory_pipeline:physical|}
set pa_root [format {%sp098_locked_read:side_transport|} $root]
set pa_dst [format {%sp005_memory_pins:pins|p391_psram_shared:ps|side_legal} $root]
set legal [p586_exact_family P587_side_legal $pa_dst]
for {set i 0} {$i<20} {incr i} {
 set src [p586_exact_family P587_side_address [format {%saddress_hold[%d]} $pa_root $i]]
 set_max_delay -from $src -to $legal 12.0
 set_false_path -hold -from $src -to $legal
}
# P539 FIFO payload is published before synchronized write pointer is visible.
# Source reader takes only after wmeta/wsync have forwarded the pointer.
# Fitted RAM data node fifo~(bit+1) to exact same-bit word_q.
# Preserve pointer timing and every other path.
set fifo_root [format {%sp539_stream_cdc:stream_cdc|} $root]
for {set i 0} {$i<16} {incr i} {
 set src [p586_exact_family P587_fifo_data [format {%sfifo~%d} $fifo_root [expr {$i+1}]]]
 set dst [p586_exact_family P587_fifo_capture [format {%sword_q[%d]} $fifo_root $i]]
 set_max_delay -from $src -to $dst 8.0
 set_false_path -hold -from $src -to $dst
}
puts P587_BOUNDED_PAYLOAD_CONSTRAINTS_APPLIED


# P590 actual P462 SH_core direct PIPE register same-phase qualification.
# Normal operation: EN && CE_R only, 25/96 scheduler min 3 clocks.
# SH7604 RES_SYNC_N is sampled only on CE_R; both reset inputs bound to
# same CPS3 reset, NMI_N tied high. First active CE_R follows >=3 clocks.
# P590 simulated all PIPE state transitions under reset/freeze/stall.
# Only internal same-CE register pairs; external, CE, reset, bus, regfile,
# peripherals, and other SH_core state retain original timing.
proc p590_pipeline_endpoints {} {
 set a [cps3_regex_registers {.*\|SH_core:core\|PIPE\.(ID\.(IR|PC)|EX\.(IR|PC|DI|RA|RB|R0|BC)|MA\.(IR|DI|PC|BC|RES|ADDR|WD)|WB\.(IR|DI|PC|RES|RD)|WB2\.(IR|DI|RESA|RESB))(\.[^|]+|\[[0-9]+\]|~DUPLICATE[0-9]*)*$}]
 set counts [dict create ID 0 EX 0 MA 0 WB 0 WB2 0]
 set found 0
 foreach_in_collection n $a {
  set name [get_node_info -name $n]
  if {![regexp {\|SH_core:core\|PIPE\.(ID|EX|MA|WB|WB2)\.} $name whole stage]} {error "P590 unexpected matched endpoint $name"}
  dict incr counts $stage
  if {[regexp {PIPE\.WB\.DI\.RA\.N\[0\]$} $name]} {set found 1}
 }
 foreach stage {ID EX MA WB WB2} {if {[dict get $counts $stage]<10} {error "P590 endpoint stage coverage $stage $counts"}}
 if {!$found || [get_collection_size $a]>3000} {error "P590 endpoint coverage drift $counts"}
 puts "P590_PIPELINE_ENDPOINTS $counts total=[get_collection_size $a]"
 return $a
}
set p590_pipe [p590_pipeline_endpoints]
set_multicycle_path -setup -from $p590_pipe -to $p590_pipe 3
set_multicycle_path -hold -from $p590_pipe -to $p590_pipe 2
# Exact provider raw qualified-lock assertion into local two-stage
# asynchronously asserted/synchronously released local_lock chain only.
# Sticky local_loss, downstream readiness and interstage paths remain timed.
set p590_srcroot {core_top:ic|p015_clock_provider:clocks|}
set p590_dstroot {core_top:ic|p008_pocket_qos_shell:cps3|p008_apf_lock_monitor:lock_monitor|}
foreach n {state.RUN loss_latch} {
 set a [p586_exact_family P590_raw_lock [format {%s%s} $p590_srcroot $n]]
 foreach i {0 1} {
  set b [p586_exact_family P590_local_lock [format {%slocal_lock[%d]} $p590_dstroot $i]]
  set_false_path -from $a -to $b
 }
}
puts P590_NARROW_PATHS_APPLIED

# Complement P590: previously tested actual P462 control/saved registers
# also change only on CE_R. Limit to the five explicitly witnessed groups.
set p593_ctl [cps3_regex_registers {.*\|SH_core:core\|(SAVE_ID\.(PC|IR)\[[0-9]+\]|STATE\[[0-9]+\]|IFID_STALL|INST_SPLIT)(~DUPLICATE[0-9]*)?$}]
set counts [dict create SAVE_ID.PC 0 SAVE_ID.IR 0 STATE 0 IFID_STALL 0 INST_SPLIT 0]
foreach_in_collection n $p593_ctl {
 set name [get_node_info -name $n]
 if {![regexp {\|SH_core:core\|(SAVE_ID\.(PC|IR)|STATE|IFID_STALL|INST_SPLIT)} $name whole group]} {error "P593 unexpected control endpoint $name"}
 dict incr counts $group
}
foreach n [dict keys $counts] {if {[dict get $counts $n]<1} {error "P593 omitted control endpoint $n"}}
puts "P593_CONTROL_ENDPOINTS $counts"
foreach {a b} [list $p590_pipe $p593_ctl $p593_ctl $p590_pipe $p593_ctl $p593_ctl] {
 set_multicycle_path -setup -from $a -to $b 3
 set_multicycle_path -hold -from $a -to $b 2
}

# P592 only raw cold/POR reset sources to local reset chains.
# Actual P589 recovery path inventory identifies these exact endpoints.
set shell {core_top:ic|p008_pocket_qos_shell:cps3|}
set phys [format {%sp006_memory_pipeline:physical|} $shell]
set cold [p586_exact_family P592_cold [format {%sstate.WAIT} {core_top:ic|p015_clock_provider:clocks|}]]
foreach {prefix bus} [list $phys src_release $phys dst_release [format {%sp005_physical_cdc:crossing|} $phys] s_release [format {%sp005_physical_cdc:crossing|} $phys] d_release [format {%sp098_locked_read:side_transport|} $phys] s_release [format {%sp098_locked_read:side_transport|} $phys] d_release [format {%sp539_stream_cdc:stream_cdc|} $phys] src_rel [format {%sp539_stream_cdc:stream_cdc|} $phys] dst_rel] {
 for {set i 0} {$i<2} {incr i} {
  set b [p586_exact_family P592_cold_local_chain [format {%s%s[%d]} $prefix $bus $i]]
  set_false_path -from $cold -to $b
 }
}
set por [p586_exact_family P592_por [format {%sp024_apf_poweron:apf_por|startup[7]} $shell]]
for {set i 0} {$i<2} {incr i} {
 set b [p586_exact_family P592_video_por [format {%svideo_por_release[%d]} $shell $i]]
 set_false_path -from $por -to $b
}
for {set i 0} {$i<3} {incr i} {
 set b [p586_exact_family P592_sd_por [format {%sp517_sd_page_cache:sd_cache|game_rs[%d]} $shell $i]]
 set_false_path -from $por -to $b
}
puts P592_RAW_LOCAL_RESET_PATHS_APPLIED


# P608 adopts P605 exact fitted-path audited synchronous CE_R endpoint correction.
# Actual wrapper uses common CLK, RST_N and CE_R for both source and destination.
# P604 checks source update, P590 checks destination families and CE_R spacing.
# Only the six observed failing destination groups are included.
set p605_from [cps3_regex_registers {.*\|SH7604_INTC:intc\|INT_ACCEPTED\[[0-3]\](~DUPLICATE[0-9]*)?$}]
set p605_to [cps3_regex_registers {.*\|SH_core:core\|(PIPE\.ID\.(PC|IR)\[[0-9]+\]|SAVE_ID\.(PC|IR)\[[0-9]+\]|STATE\[[0-9]+\]|IFID_STALL)(~DUPLICATE[0-9]*)?$}]
if {[get_collection_size $p605_from]<1 || [get_collection_size $p605_from]>32} {error "P605 source coverage unexpected"}
if {[get_collection_size $p605_to]<30 || [get_collection_size $p605_to]>250} {error "P605 destination coverage unexpected"}
set p605_groups [dict create PIPE.ID.PC 0 PIPE.ID.IR 0 SAVE_ID.PC 0 SAVE_ID.IR 0 STATE 0 IFID_STALL 0]
foreach_in_collection n $p605_to {
 set name [get_node_info -name $n]
 if {![regexp {\|SH_core:core\|(PIPE\.ID\.(PC|IR)|SAVE_ID\.(PC|IR)|STATE|IFID_STALL)} $name whole group]} {error "P605 unexpected endpoint $name"}
 dict incr p605_groups $group
}
foreach group [dict keys $p605_groups] {if {[dict get $p605_groups $group]<1} {error "P605 missing group $group"}}
puts "P605 EXACT ENDPOINTS $p605_groups source=[get_collection_size $p605_from] dest=[get_collection_size $p605_to]"

set_multicycle_path -setup -from $p605_from -to $p605_to 3
set_multicycle_path -hold -from $p605_from -to $p605_to 2
puts P605_EXACT_INTC_PHASE_APPLIED

# P1245: P1162 recorder payload/video-reset constraints retired with the p1153/p1154 capture blocks.


# P1243: side_fast is static per loaded title; 2-flop synchronized into mem_clk.
set_false_path -to [get_registers {*side_fast_meta*}]
set_false_path -to [get_registers {*main_fast_meta*}]
# P1245: recorder status 2FF synchronizers into clk_74a
set_false_path -to [get_registers {*trace_rec_meta* *trace_seal_meta*}]

# P1272: exceptions proven from RTL, so the fitter spends effort on live paths.
# (a) snap_active_bank and the zoomx banks reach u_video only as displayed state. The bank
#     flips only on snap_publish_edge (!LVBL, renderer idle, vdump<260); a zoom bank is
#     written only while it is the INACTIVE bank. First visible use is >=4 lines
#     (24,000 clocks) later. Four cycles is therefore conservative. Paths from these
#     registers to anything outside u_video stay single-cycle.
set p1272_disp_from [cps3_regex_registers {.*\|jtcps3_game:u_game\|(snap_active_bank|jtcps3_main:u_main\|zoomx_bank[01]\[[0-9]+\])(~DUPLICATE[0-9]*)?$}]
set p1272_disp_to [cps3_regex_registers {.*\|jtcps3_video:u_video\|(rb_rdaddr|srcx_last|rb_rd).*$}]
if {[get_collection_size $p1272_disp_from]<17 || [get_collection_size $p1272_disp_to]<20} {error "P1272 display coverage"}
set_multicycle_path -setup -from $p1272_disp_from -to $p1272_disp_to 4
set_multicycle_path -hold -from $p1272_disp_from -to $p1272_disp_to 3
# (b) header_ready/profile/title are written once, while the game and its caches are held in
#     reset pending ROM verification. Only paths INTO the game/adapter are relaxed.
set p1272_id_from [cps3_regex_registers {.*\|p025_rom_profile:select_profile\|(header_ready|profile\[[0-9]\]|title_id\[[0-9]\])(~DUPLICATE[0-9]*)?$}]
set p1272_id_to [cps3_regex_registers {.*\|(jtcps3_game:u_game|p008_qos_shell_adapter:runtime_adapter)\|.*$}]
if {[get_collection_size $p1272_id_from]<4 || [get_collection_size $p1272_id_to]<1000} {error "P1272 identity coverage"}
set_multicycle_path -setup -from $p1272_id_from -to $p1272_id_to 4
set_multicycle_path -hold -from $p1272_id_from -to $p1272_id_to 3
puts "P1272 disp [get_collection_size $p1272_disp_from]/[get_collection_size $p1272_disp_to] id [get_collection_size $p1272_id_from]/[get_collection_size $p1272_id_to]"

# P1273: remaining values that cannot change during play.
# pp_enable_q and the ROM identity are fixed before game reset is released.
# palette terminal_fault is a one-way error latch: once set, the core stops until reset.
set p1273_from [cps3_regex_registers {.*\|(p025_rom_profile:select_profile\|(header_ready|profile\[[0-9]\]|title_id\[[0-9]\])|pp_enable_q|p015_hybrid_ring:egress\|terminal_fault)(~DUPLICATE[0-9]*)?$}]
set p1273_to [cps3_regex_registers {.*\|(jtcps3_game:u_game|p008_qos_shell_adapter:runtime_adapter|p006_runtime_guard:runtime_guard)\|.*$}]
if {[get_collection_size $p1273_from]<6 || [get_collection_size $p1273_to]<1000} {error "P1273 coverage"}
set_multicycle_path -setup -from $p1273_from -to $p1273_to 4
set_multicycle_path -hold -from $p1273_from -to $p1273_to 3
puts "P1273 [get_collection_size $p1273_from]/[get_collection_size $p1273_to]"

# P1284: SH-2 same-phase paths proven from RTL. Every register below is written only under
# (EN && CE_R) or reset; CE_R spacing is >=3 fabric clocks (25/96 NCO, see P590).
#   core: NPC, MA_ACTIVE, INST_SPLIT, RD_SAVE, SR, PIPE.*     mult: MA, MB
set p1284_src [cps3_regex_registers {.*\|SH_core:core\|(NPC\[[0-9]+\]|MA_ACTIVE|INST_SPLIT|RD_SAVE\[[0-9]+\]|SR\.[A-Z0-9]+(\[[0-9]+\])?|PIPE\.(EX|MA|WB|WB2)\..*)(~DUPLICATE[0-9]*)?$}]
set p1284_dst [cps3_regex_registers {.*\|(SH_core:core\|(NPC\[[0-9]+\]|MA_ACTIVE|INST_SPLIT|RD_SAVE\[[0-9]+\]|SR\.[A-Z0-9]+(\[[0-9]+\])?|PIPE\.(MA|WB|WB2)\..*)|SH7604_MULT:mult\|M[AB]\[[0-9]+\])(~DUPLICATE[0-9]*)?$}]
if {[get_collection_size $p1284_src]<300 || [get_collection_size $p1284_dst]<300} {error "P1284 SH2 coverage"}
set_multicycle_path -setup -from $p1284_src -to $p1284_dst 3
set_multicycle_path -hold -from $p1284_src -to $p1284_dst 2
# P664 samples every clock but is consumed only at the next CE_R (+3), so CE_R-launched data
# has until +2. Selector/SCR staging registers (p635_*, p1057c, p1096) launch at +1 and stay
# SINGLE-CYCLE into p664; into the CE_R registers they have two clocks (+1 -> +3).
set p1284_t [cps3_regex_registers {.*\|SH_core:core\|p664_forward_t_q(~DUPLICATE[0-9]*)?$}]
set_multicycle_path -setup -from $p1284_src -to $p1284_t 2
set_multicycle_path -hold -from $p1284_src -to $p1284_t 1
set p1284_stage [cps3_regex_registers {.*\|SH_core:core\|(p635_[ABC]_q\[[0-9]\]|p1057c_scr_q\[[0-9]+\]|p1096_t_sel_q\[[0-9]+\])(~DUPLICATE[0-9]*)?$}]
if {[get_collection_size $p1284_t]<1 || [get_collection_size $p1284_stage]<20} {error "P1284 stage coverage"}
set_multicycle_path -setup -from $p1284_stage -to $p1284_dst 2
set_multicycle_path -hold -from $p1284_stage -to $p1284_dst 1
# One-way fault latches: once set the core halts until reset.
set p1284_f [cps3_regex_registers {.*\|(p008_qos_shell_adapter:runtime_adapter\|fault|p006_runtime_guard:runtime_guard\|fault|p025_rom_profile:select_profile\|fault|p015_epoch_build:u_palette\|[^|]*\|terminal_fault)(~DUPLICATE[0-9]*)?$}]
if {[get_collection_size $p1284_f]<3} {error "P1284 fault coverage"}
set_multicycle_path -setup -from $p1284_f -to $p1273_to 4
set_multicycle_path -hold -from $p1284_f -to $p1273_to 3
puts "P1284 src [get_collection_size $p1284_src] dst [get_collection_size $p1284_dst] t [get_collection_size $p1284_t] stage [get_collection_size $p1284_stage] fault [get_collection_size $p1284_f]"
