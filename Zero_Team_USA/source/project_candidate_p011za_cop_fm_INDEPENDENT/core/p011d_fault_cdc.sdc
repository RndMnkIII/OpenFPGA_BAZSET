# P011D proposed diagnostic/release-source addendum; NOT ACTIVE.
# Actual P011C corrected corner1 setup shows the host-domain sys_watch|fault
# and video_watch|fault as the two D-path drivers of fault_sys_sync[0].
# Source: ../rtl/zt_p005_clock_supervisor.sv, SHA c5d0e99b1ba2f3dc35956c85c695f5d68bfdc2a9c0b8d64375e699888d135a82.
# Each fault is sticky while host_cold=0; both clear only at host_cold.
# Therefore their monotonic OR is suitable for bounded exact first-stage CDC
# without adding a host cycle. Raw epoch isolation remains unchanged.
# Current physical names, no duplication permitted without fresh review.
proc p011d_fault_exact_reg {expected} {
    set base [get_registers -no_duplicates -nowarn [list $expected]]
    set all [get_registers -nowarn [list $expected ${expected}~DUPLICATE*]]
    if {[get_collection_size $base] != 1 || [get_collection_size $all] != 1} {
        error "P011D FAULT CDC: unexpected register count/alias $expected"
    }
    foreach_in_collection obj $base {
        if {[get_register_info $obj -name] ne $expected} {error "P011D FAULT CDC: wrong base $expected"}
    }
    foreach_in_collection obj $all {
        if {[get_register_info $obj -name] ne $expected} {error "P011D FAULT CDC: wrong register $expected"}
    }
    return $all
}
proc p011d_fault_exact_clr {expected} {
    set pins [get_pins -nowarn [list $expected]]
    if {[get_collection_size $pins] != 1} {error "P011D FAULT CLR: unexpected count $expected"}
    foreach_in_collection pin $pins {
        if {[get_pin_info -name $pin] ne $expected} {error "P011D FAULT CLR: wrong pin $expected"}
    }
    return $pins
}
set p011d_fault_src_names {
  core_top:ic|zt_pocket_apf_bus_p005:bus|zt_pocket_platform_p005:platform|zt_p005_clock_supervisor:clocks|zt_p005_clock_watch:sys_watch|fault
  core_top:ic|zt_pocket_apf_bus_p005:bus|zt_pocket_platform_p005:platform|zt_p005_clock_supervisor:clocks|zt_p005_clock_watch:video_watch|fault
}
set p011d_fault_dst_name {core_top:ic|zt_pocket_apf_bus_p005:bus|zt_pocket_platform_p005:platform|zt_p005_clock_supervisor:clocks|fault_sys_sync[0]}
# Actual P011C corrected recovery full paths terminate at these six CLR pins.
# Each module asynchronously asserts and shifts zeros on local release edges.
# Never waive D/Q, stage0->stage1, downstream reset consumers, or other paths.
set p011d_fault_clr_names {
  ic|bus|platform|av_video_fault|rst[0]|clrn
  ic|bus|platform|av_video_fault|rst[1]|clrn
  ic|bus|platform|native|sound_epoch_release|rst[0]|clrn
  ic|bus|platform|native|sound_epoch_release|rst[1]|clrn
  ic|bus|platform|av_audio_fault[0]|clrn
  ic|bus|platform|av_audio_fault[1]|clrn
}
if {[llength [lsort -unique $p011d_fault_src_names]] != 2 ||
    [llength [lsort -unique $p011d_fault_clr_names]] != 6} {error "P011D FAULT SCOPE: wrong reviewed name count"}
set p011d_fault_src_cols {}
foreach name $p011d_fault_src_names {lappend p011d_fault_src_cols [p011d_fault_exact_reg $name]}
set p011d_fault_dst [p011d_fault_exact_reg $p011d_fault_dst_name]
set p011d_fault_clr_cols {}
foreach name $p011d_fault_clr_names {lappend p011d_fault_clr_cols [p011d_fault_exact_clr $name]}
# All 3 register + 6 CLR collections provably exact BEFORE any exception.
foreach src $p011d_fault_src_cols {
    set_max_delay -from $src -to $p011d_fault_dst 8.0
    set_min_delay -from $src -to $p011d_fault_dst 0.0
}
foreach clr $p011d_fault_clr_cols {
    set_false_path -setup -to $clr
    set_false_path -hold -to $clr
}
post_message "P011D FAULT SCOPE: two exact sticky host sources -> first-stage D MAX8 MIN0; six exact synchronizer CLR pins only"
# Required before signoff: post-fit actual exception/path checks per corner and
# unmodified local stage1 consumer release checks; bound raw async assertion
# propagation independently and simulate both faults, reset and stopped clocks.
