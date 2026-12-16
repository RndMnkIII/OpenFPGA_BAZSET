# P010C: asynchronous SRAM has no external clock. Constrain actual
# pin-path propagation, not a fictitious relationship to a clocked device.
# Budget: 8ns address/data, 55ns tAA, 5ns input + 1ns board skew = 69ns
# vs 8x10.4167ns = 83.333 ns read window. Controller unit regression retained.
set sram_i [get_ports {sram_dq[*]}]
set sram_o [get_ports {sram_a[*] sram_dq[*] sram_oe_n sram_we_n sram_ub_n sram_lb_n}]
set sram_src [get_registers -nowarn {*|zt_pocket_sram16:ctrl|address_q[*] *|zt_pocket_sram16:ctrl|data_q[*] *|zt_pocket_sram16:ctrl|oe_n_q* *|zt_pocket_sram16:ctrl|we_n_q* *|zt_pocket_sram16:ctrl|ub_n_q* *|zt_pocket_sram16:ctrl|lb_n_q* *|zt_pocket_sram16:ctrl|drive_q*}]
set sram_dst [get_registers -nowarn {*|zt_pocket_sram16:ctrl|dq_capture[*]}]
if {[get_collection_size $sram_i] != 16 || [get_collection_size $sram_o] != 37 || [get_collection_size $sram_src] < 30 || [get_collection_size $sram_src] > 60 || [get_collection_size $sram_dst] != 16} {error "P010C SRAM endpoint count not qualified"}
set_max_delay -from $sram_src -to $sram_o 8.0
set_min_delay -from $sram_src -to $sram_o 0.0
set_max_delay -from $sram_i -to $sram_dst 5.0
set_min_delay -from $sram_i -to $sram_dst 0.0
# Stable status bundle is held until synchronized ACK. Only actual source
# payload-to-capture and first-stage synchronizers receive bounded delays.
# P011X mailbox production constraint: exact fitter-observed bit1 and bit3 replicas are independently optional.
# Require exact four logical endpoints; reject all unknown sources, captures or replica identities.
# Preserve same-bit 16.0ns / 0.0ns limits. Fresh post-fit path/exception audit remains mandatory.
proc p011d_status_names {collection label} {
    set names [list]
    foreach_in_collection obj $collection {
        lappend names [get_register_info $obj -name]
    }
    set n [get_collection_size $collection]
    if {$n != [llength $names] || $n != [llength [lsort -unique $names]]} {
        error "P011D status [list $label]: incomplete or repeated register identities"
    }
    return [lsort $names]
}
proc p011d_status_require {collection expected label} {
    set actual [p011d_status_names $collection $label]
    set expected [lsort $expected]
    if {$actual ne $expected} {
        error "P011D status [list $label]: expected [list $expected], got [list $actual]"
    }
    puts [list P011D_STATUS_SCOPE $label $actual]
    return $collection
}
proc p011d_status_constraints {} {
    set prefix {core_top:ic|zt_pocket_apf_bus_p005:bus|zt_pocket_platform_p005:platform|zt_p010c_status_cdc:status_cdc|zt_p005_control_mailbox:status_mailbox}
    set held_originals [list]
    set control_originals [list]
    for {set bit 0} {$bit < 4} {incr bit} {
        lappend held_originals [format {%s|held[%d]} $prefix $bit]
        lappend control_originals [format {%s|sys_control[%d]} $prefix $bit]
    }
    # Scope-wide inventories: no hidden extra hierarchy, bits or aliases.
    set held_scope {*|zt_p005_control_mailbox:status_mailbox|held*}
    set control_scope {*|zt_p005_control_mailbox:status_mailbox|sys_control*}
    p011d_status_require [get_registers -no_duplicates -nowarn $held_scope] $held_originals held_logical
    p011d_status_require [get_registers -no_duplicates -nowarn {*|zt_p005_control_mailbox:status_mailbox|sys_control[*]}] $control_originals control_logical
    p011d_status_require [get_registers -nowarn $held_scope] $held_originals held_physical
    set control_collection [get_registers -nowarn $control_scope]
    set control_names [p011d_status_names $control_collection control_physical_precheck]
    set physical_control $control_originals
    array set replica_by_bit {}
    # Exact aliases are observed in P011W fitter report, not arbitrary wildcard waivers.
    foreach bit {1 3} {
        set r [format {%s|sys_control[%d]~DUPLICATE} $prefix $bit]
        if {[lsearch -exact $control_names $r] >= 0} {
            set replica_by_bit($bit) $r
            lappend physical_control $r
        }
    }
    p011d_status_require $control_collection $physical_control control_physical
    # As a cross-check, validate legacy bus scopes using measured semantics.
    # -no_duplicates with broad suffix wildcard still explicitly matches the alias,
    # so use the measured [*] scope for the original-only destination inventory.
    p011d_status_require [get_registers -nowarn {*|zt_p005_control_mailbox:status_mailbox|held[*]}] $held_originals held_legacy
    p011d_status_require [get_registers -nowarn {*|zt_p005_control_mailbox:status_mailbox|sys_control[*]}] $physical_control control_legacy
    # Construct and validate all collections before applying any mailbox constraints.
    for {set bit 0} {$bit < 4} {incr bit} {
        set hs [lindex $held_originals $bit]
        set cs [lindex $control_originals $bit]
        set expected_src [list $hs]
        set expected_dst [list $cs]
        if {[info exists replica_by_bit($bit)]} {lappend expected_dst $replica_by_bit($bit)}
        set hp [format {*|zt_p005_control_mailbox:status_mailbox|held[%d]} $bit]
        set cp [format {*|zt_p005_control_mailbox:status_mailbox|sys_control[%d]} $bit]
        p011d_status_require [get_registers -no_duplicates -nowarn $hp] $expected_src src_logical_$bit
        p011d_status_require [get_registers -no_duplicates -nowarn $cp] [list $cs] dst_logical_$bit
        # These exact query forms were measured by the endpoint inventory.
        # Full physical name comparisons below reject any wildcard extras.
        set sources($bit) [p011d_status_require [get_registers -nowarn [list $hp $hp~DUPLICATE*]] $expected_src src_physical_$bit]
        set dests($bit) [p011d_status_require [get_registers -nowarn [list $cp $cp~DUPLICATE*]] $expected_dst dst_physical_$bit]
    }
    for {set bit 0} {$bit < 4} {incr bit} {
        set_max_delay -from $sources($bit) -to $dests($bit) 16.0
        set_min_delay -from $sources($bit) -to $dests($bit) 0.0
    }
    puts [format {P011D_STATUS_CONSTRAINTS_APPLIED 4 logical bits %d physical captures: same-bit MAX16 MIN0; post-update connectivity audit still required} [llength $physical_control]]
}
p011d_status_constraints
p010b_exact_cdc {*|zt_p005_control_mailbox:status_mailbox|req} {*|zt_p005_control_mailbox:status_mailbox|req_sync[0]} 8.0
p010b_exact_cdc {*|zt_p005_control_mailbox:status_mailbox|ack} {*|zt_p005_control_mailbox:status_mailbox|ack_sync[0]} 8.0
p010b_exact_cdc {*|zt_p010c_status_cdc:status_cdc|fault_src} {*|zt_p010c_status_cdc:status_cdc|fault_h[0]} 8.0
p010b_exact_cdc {*|zt_pocket_platform_p005:platform|host_fault_registered} {*|zt_pocket_platform_p005:platform|host_fault_s[0]} 8.0
p010b_exact_cdc {*|zt_pocket_platform_p005:platform|audio_ready_registered} {*|zt_pocket_platform_p005:platform|audio_ready_s[0]} 8.0
