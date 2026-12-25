# Preliminary only; pin/PLL/CDC timing gate not signed off.
derive_clock_uncertainty
# All clocks remain timed. Add reviewed physical SDRAM/SRAM constraints and exact CDC endpoints before MAP/FIT.

# P015 diagnostic bounded CDC. External board I/O remains unqualified.
source cdc_trial.sdc

# P022 diagnostic physical envelope, NOT measured PCB signoff.
source p035_physical_memory_trial.sdc


# P042 exact recovery-only helper; mapped structural checks before fit.
source p040_reset_recovery.sdc

# P069: fitter-only +100ps hold margin on eight measured near-critical
# layer-0 cache write-data FF -> sole directly-connected tile RAM input FF
# paths. Keep exact endpoint graph if the fitter inserts a buffer. Positive min delay retains clock latencies; it increases the
# original same-edge (zero relationship) requirement. No false paths or
# changes to existing setup or other hold checks. Independently reanalyze
# fitted DB with exact original constraints before assembly.
proc p069_tile_hold_names {objects} {
 set names {}
 foreach_in_collection obj $objects {
  lappend names [get_node_info -name $obj]
 }
 return [lsort $names]
}
proc p069_tile_hold_exact_register {name} {
 set regs [get_registers -nowarn [list $name]]
 if {[get_collection_size $regs] != 1 ||
     [p069_tile_hold_names $regs] ne [list $name]} {
  error "P069_TILE_HOLD_GUARD invalid/duplicated register $name"
 }
 return $regs
}
proc p069_tile_hold_collect {} {
 set scope {core_top:ic|seta_pocket_game:game|seta_core:board|seta_video:u_video|x1_012:u_l0}
 set pairs {}
 set target_names {}
 foreach bit {64 65 66 67 74 75 88 89} {
  set src_name [format {%s|tc_wdata[%d]} $scope $bit]
  set src [p069_tile_hold_exact_register $src_name]
  # Query exact graph instead of assuming generated RAM bank number survives
  # remap. The previous fitted path has zero intervening logic levels, and
  # each source bit drives exactly one positive-polarity RAM input register.
  # Fitter hold repair may insert a routing buffer. Allow a buffer only
  # when exact whole-graph sole fanout and reverse fanin still hold.
  # Quartus 17 polarity filters require -no_logic. Direct paths must be
  # non-inverting; routed buffer paths still require exact data provenance.
  set direct [p069_tile_hold_names [get_fanouts -no_logic $src]]
  set all [p069_tile_hold_names [get_fanouts $src]]
  set positive [p069_tile_hold_names [get_fanouts -no_logic -non_inverting_paths $src]]
  set inverse [p069_tile_hold_names [get_fanouts -no_logic -inverting_paths $src]]
  if {[llength $all] != 1 || [llength $inverse] != 0 || $positive ne $direct || ($direct ne {} && $direct ne $all)} {
   error "P069_TILE_HOLD_GUARD not sole positive RAM input $src_name direct=$direct all=$all positive=$positive inverse=$inverse"
  }
  set dst_name [lindex $all 0]
  if {[string first "${scope}|altsyncram:tcache_rtl_0|" $dst_name] != 0 ||
      ![regexp {\|ram_block1a[0-9]+~porta_datain_reg[0-9]+$} $dst_name]} {
   error "P069_TILE_HOLD_GUARD unexpected RAM input $src_name -> $dst_name"
  }
  set dst [p069_tile_hold_exact_register $dst_name]
  set incoming [p069_tile_hold_names [get_fanins $dst]]
  # TimeQuest 17 includes clock-port ancestry in register fanin.
  # Native mapped query found exactly clk_74a plus the FF source.
  if {$incoming ne [lsort [list clk_74a $src_name]]} {
   error "P069_TILE_HOLD_GUARD unexpected RAM input source $dst_name <- $incoming"
  }
  if {[lsearch -exact $target_names $dst_name] != -1} {
   error "P069_TILE_HOLD_GUARD reused destination $dst_name"
  }
  lappend target_names $dst_name
  lappend pairs [list $src_name $dst_name $src $dst]
 }
 if {[llength $pairs] != 8 || [llength $target_names] != 8} {
  error "P069_TILE_HOLD_GUARD wrong pair count"
 }
 return $pairs
}
# Validate all eight pairs before issuing a single constraint, so a changed
# netlist fails closed rather than partially applying a routing preference.
foreach p069_tile_hold_pair [p069_tile_hold_collect] {
 lassign $p069_tile_hold_pair p069_src_name p069_dst_name p069_src p069_dst
 # No -datapath_only, no clock-latency exemption. In Quartus 17, a positive
 # set_min_delay is relative to source/destination clock network latency.
 set_min_delay -from $p069_src -to $p069_dst 0.100
 puts "P069_TILE_HOLD_GUARD_PAIR source=$p069_src_name destination=$p069_dst_name min_ns=0.100"
}
puts "P069_TILE_HOLD_GUARD_COMPLETE exact_pairs=8 margin_ns=0.100 original_sdc_reanalysis_required=1"
