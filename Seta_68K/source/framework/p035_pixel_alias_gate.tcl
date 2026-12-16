# P061/P062 pixel CDC: rigorously account for reticle-aware synthesized aliases.
# Source proof: pal5(v)={v,v[4:2]}; RGB channels share blanket DE gating,
# then direct contiguous {r,g,b} into hold and identical capture/reset.
# Reticle RGB mux can break four original aliases. Every mapped merge is checked against palette plus both exact reticle constants.
# No timing bound, logical width or non-pixel gate is reduced.
proc seta_pixel_snippet {path snippet} {
 set f [open $path r]; set t [read $f]; close $f
 set t [string map {" " "" "\t" "" "\r" "" "\n" ""} $t]
 set q [string map {" " "" "\t" "" "\r" "" "\n" ""} $snippet]
 if {[string first $q $t] < 0} {error "PIXEL_ALIAS_RTL_PROOF_MISSING $path $snippet"}
}
proc seta_pixel_source_proof {} {
 seta_pixel_snippet ../rtl/video/seta_palette.sv {function automatic logic [7:0] pal5(input logic [4:0] v); pal5 = {v, v[4:2]}; endfunction}
 seta_pixel_snippet ../rtl/video/seta_palette.sv {r <= pal5(vid_q[14:10]);g <= pal5(vid_q[9:5]);b <= pal5(vid_q[4:0]);}
 seta_pixel_snippet ../rtl/video/seta_video.sv {.index(pal_index), .r(pr), .g(pg), .b(pb)}
 seta_pixel_snippet ../rtl/video/seta_video.sv {vga_r <= de_d ? pr : 8'd0;vga_g <= de_d ? pg : 8'd0;vga_b <= de_d ? pb : 8'd0;}
 seta_pixel_snippet ../rtl/seta_core.sv {.vga_r(video_r), .vga_g(video_g), .vga_b(video_b),}
 seta_pixel_snippet ../platform/seta_pocket_game.sv {.video_r(raw_red),.video_g(raw_green),.video_b(raw_blue),}
 seta_pixel_snippet ../platform/seta_pocket_game.sv {seta_zombie_reticle gun_reticle(.clk(clk),.reset(game_reset),.ce(ce),.hb(hb),.vb(vb),.de(de),}
 seta_pixel_snippet ../platform/seta_pocket_game.sv {.gun_aim(gun_aim),.rgb_in({raw_red,raw_green,raw_blue}),.rgb_out({red,green,blue}));}
 seta_pixel_snippet ../platform/seta_pocket_game.sv {assign rgb_out=draw1?24'hff2020:draw2?24'h2060ff:rgb_in;}
 seta_pixel_snippet core/core_top.v {.red(r),.green(g),.blue(b),}
 seta_pixel_snippet core/core_top.v {seta_video_out vid(clk,sys_reset,vidclk,vid_reset,active,ce,hs,vs,de,{r,g,b},game_mode,rotation,}
 seta_pixel_snippet ../platform/seta_pocket_io.sv {reg [29:0] pix_hold=0;}
 seta_pixel_snippet ../platform/seta_pocket_io.sv {if(reset) begin pix_hold<=0;pix_toggle<=0;end else if(active&&ce) begin pix_hold<={hs,vs,de,mode,rgb};pix_toggle<=~pix_toggle;end}
 seta_pixel_snippet ../platform/seta_pocket_io.sv {reg [29:0] pixel_sample=0;}
 seta_pixel_snippet ../platform/seta_pocket_io.sv {pixel_sync<=0;active_sync<=0;pix_seen<=0;pixel_sample<=0;pixel_valid<=0;}
 seta_pixel_snippet ../platform/seta_pocket_io.sv {if(pixel_sync[1]!=pix_seen)begin pix_seen<=pixel_sync[1];pixel_sample<=pix_hold;pixel_valid<=1;end}
 puts "PIXEL_ALIAS_RTL_PROOF PASS pal5, exact reticle mux constants, common enable/reset, full palette-to-video wiring"
}
proc seta_pixel_class {i} {
 if {$i < 0 || $i >= 30} {error "PIXEL_ALIAS_INDEX $i"}
 # Each raw RGB segment has duplicate low 0..2 and high 5..7; retain only pairs preserved by either overlay constant.
 # All other RGB bits and six control bits remain independent.
 if {$i < 24 && ($i % 8) >= 5} {
  set j [expr {$i-5}]
  # A palette-equivalent pair survives iff BOTH overlay colors have equal pair bits.
  foreach color {0xff2020 0x2060ff} {
   if {(($color >> $i) & 1) != (($color >> $j) & 1)} {return $i}
  }
  return $j
 }
 return $i
}
proc seta_pixel_roots_from_map {} {
 global seta_pixel_root
 array unset seta_pixel_root
 array set aliases {}
 set f [open output_files/ap_core.map.rpt r]; set report [read $f]; close $f
 foreach line [split $report "\n"] {
  # Do not accept any other merged destination or malformed merge row.
  if {![regexp {^\s*;\s*core_top:ic\|seta_video_out:vid\|(pix_hold|pixel_sample)\[([0-9]+)\]\s*;\s*Merged with} $line]} {continue}
  if {![regexp {^\s*;\s*core_top:ic\|seta_video_out:vid\|(pix_hold|pixel_sample)\[([0-9]+)\]\s*;\s*Merged with core_top:ic\|seta_video_out:vid\|(pix_hold|pixel_sample)\[([0-9]+)\]\s*;} $line -> a i b j]} {
    error "PIXEL_ALIAS_MAP_ROW_UNPROVEN $line"
  }
  if {$a ne $b || $i == $j || [seta_pixel_class $i] != [seta_pixel_class $j] || [info exists aliases($a,$i)]} {
    error "PIXEL_ALIAS_MAP_ROW_INVALID $line"
  }
  set aliases($a,$i) $j
  puts "PIXEL_ALIAS_MAP $a $i -> $j class=[seta_pixel_class $i]"
 }
 foreach r {pix_hold pixel_sample} {
  # P038 checks all actual map merges; absence is allowed only when its exact retained register exists.
  # A merge count of 0..5 must agree with exact root names and all logical lane paths.
  set n 0
  for {set i 0} {$i < 30} {incr i} {
   set root $i
   set walk [list $i]
   if {[info exists aliases($r,$i)]} {incr n}
   while {[info exists aliases($r,$root)]} {
    set root $aliases($r,$root)
    if {$root in $walk} {error "PIXEL_ALIAS_MAP_CYCLE $r $i"}
    lappend walk $root
   }
   set seta_pixel_root($r,$i) $root
  }
  if {$n < 0 || $n > 5} {error "PIXEL_ALIAS_MAP_COUNT $r max=5 actual=$n"}; puts "PIXEL_ALIAS_MAP_COUNT $r proven_merges=$n expected_representatives=[expr {30-$n}]"
 }
}
proc seta_pixel_canonical_regs {scope stem} {
 global seta_pixel_root
 set logical [seta_select $scope [format {\|%s\[[0-9]+\]$} $stem]]
 set actual {}
 foreach_in_collection r $logical {lappend actual [get_register_info -name $r]}
 set expected {}
 for {set i 0} {$i<30} {incr i} {
  if {$seta_pixel_root($stem,$i)==$i} {
   lappend expected [format {core_top:ic|seta_video_out:vid|%s[%d]} $stem $i]
  }
 }
 if {[llength $expected] < 25 || [llength $expected] > 30 || [lsort $actual] ne [lsort $expected]} {
   error "PIXEL_ALIAS_REGSET $stem actual=$actual expected=$expected"
 }
 puts "PIXEL_ALIAS_ENDPOINTS $stem logical_bits=30 mapped_representatives=[llength $expected] exact_names_verified"
 return $logical
}
proc seta_pixel_bundle {scope bound} {
 global seta_postfit_src seta_postfit_dst seta_pixel_root seta_pixel_pairs
 seta_pixel_source_proof
 seta_pixel_roots_from_map
 set ls [seta_pixel_canonical_regs $scope pix_hold]
 set ld [seta_pixel_canonical_regs $scope pixel_sample]
 set src [seta_physical "pixel_payload src" $ls]
 set dst [seta_physical "pixel_payload dst" $ld]
 set seta_postfit_src(pixel_payload) $src
 set seta_postfit_dst(pixel_payload) $dst
 array unset seta_pixel_pairs
 for {set i 0} {$i < 30} {incr i} {
  set f $seta_pixel_root(pix_hold,$i)
  set t $seta_pixel_root(pixel_sample,$i)
  lappend seta_pixel_pairs($f,$t) $i
  puts "PIXEL_ALIAS_LOGICAL_LANE $i source_root=$f capture_root=$t"
 }
 if {[array size seta_pixel_pairs] < 25 || [array size seta_pixel_pairs] > 30} {error "PIXEL_ALIAS_PAIR_COUNT [array size seta_pixel_pairs]"}
 set_max_delay -from $src -to $dst $bound
 set_false_path -hold -from $src -to $dst
}
proc seta_pixel_physical_bit {name stem} {
 # Quartus replica names use ~DUPLICATE (including SynDup variants).
 if {![regexp [format {^core_top:ic\|seta_video_out:vid\|%s\[([0-9]+)\](~.*DUPLICATE.*)?$} $stem] $name -> i]} {
   error "PIXEL_ALIAS_UNQUALIFIED_PHYSICAL_NODE $stem $name"
 }
 return $i
}
proc seta_pixel_path_audit {} {
 global seta_postfit_src seta_postfit_dst seta_pixel_pairs
 set src $seta_postfit_src(pixel_payload); set dst $seta_postfit_dst(pixel_payload)
 set src_names {};set dst_names {}
 foreach_in_collection r $src {lappend src_names [get_register_info -name $r]}
 foreach_in_collection r $dst {lappend dst_names [get_register_info -name $r]}
 if {[llength $src_names] != [llength [lsort -unique $src_names]] || [llength $dst_names] != [llength [lsort -unique $dst_names]]} {
  error "PIXEL_ALIAS_DUPLICATED_HANDLE"
 }
 # Highest possible number of unique pairs covers every physical replica pair.
 set cap [expr {[llength $src_names]*[llength $dst_names]}]
 set p [get_timing_paths -setup -from $src -to $dst -pairs_only -npaths $cap -nworst $cap]
 array set reached {}
 array set pairs_seen {}
 array set source_seen {}
 array set dest_seen {}
 foreach_in_collection path $p {
  set fn [get_node_info -name [get_path_info -from $path]]
  set tn [get_node_info -name [get_path_info -to $path]]
  if {$fn ni $src_names || $tn ni $dst_names} {error "PIXEL_ALIAS_PATH_OUTSIDE_ENDPOINTS $fn $tn"}
  set f [seta_pixel_physical_bit $fn pix_hold]
  set t [seta_pixel_physical_bit $tn pixel_sample]
  if {![info exists seta_pixel_pairs($f,$t)]} {error "PIXEL_ALIAS_WRONG_CROSSING $f -> $t"}
  if {[info exists reached($fn,$tn)]} {error "PIXEL_ALIAS_DUPLICATE_PHYSICAL_PATH $fn $tn"}
  set reached($fn,$tn) 1
  set pairs_seen($f,$t) 1
  set source_seen($fn) 1
  set dest_seen($tn) 1
  foreach i $seta_pixel_pairs($f,$t) {set logical_seen($i) 1}
  puts "PIXEL_ALIAS_PHYSICAL_PATH $fn -> $tn logical_lanes=$seta_pixel_pairs($f,$t) slack=[get_path_info -slack $path]"
 }
 if {[lsort [array names pairs_seen]] ne [lsort [array names seta_pixel_pairs]] ||
     [lsort [array names source_seen]] ne [lsort $src_names] ||
     [lsort [array names dest_seen]] ne [lsort $dst_names] ||
     [array size logical_seen] != 30} {
  error "PIXEL_ALIAS_PATH_COVERAGE expected_pairs=[array names seta_pixel_pairs] seen_pairs=[array names pairs_seen] source_seen=[array names source_seen] dest_seen=[array names dest_seen] logical=[array size logical_seen]"
 }
 puts "P035_CDC pixel_payload physical=[get_collection_size $p] logical=30 expected=30 expected_pairs=[array size seta_pixel_pairs] source_endpoints=[llength $src_names] destination_endpoints=[llength $dst_names] exact_connectivity=PASS"
}
