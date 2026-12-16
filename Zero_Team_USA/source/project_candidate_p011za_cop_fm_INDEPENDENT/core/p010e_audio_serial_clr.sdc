# P010D audio reset release: exactly 10 physically discovered P009B CLR pins.
# P009B/p010d manifests and disk hashes match for audio transport, mailbox,
# and supervisor source files. Each is async assert + two local release stages.
# Deliberately exclude unverified av_audio_fault, ordinary reset destinations,
# D, Q, clocks, and all other CDC/data paths.
proc zt_exact_audio_async_clr {expected} {
    set pins [get_pins -nowarn [list $expected]]
    if {[get_collection_size $pins] != 1} {
        error "AUDIO RESET SCOPE: expected exactly one pin: $expected"
    }
    foreach_in_collection obj $pins {
        set actual [get_pin_info -name $obj]
        if {$actual ne $expected} {
            error "AUDIO RESET SCOPE: wrong pin: $actual != $expected"
        }
    }
    return $pins
}
# All exact collection checks must succeed BEFORE any exception is applied.
set zt_audio_clr_names {
    ic|bus|platform|native|audio|serial_rst[0]|clrn
    ic|bus|platform|native|audio|serial_rst[1]|clrn
    ic|bus|platform|native|audio|src_rst[0]|clrn
    ic|bus|platform|native|audio|src_rst[1]|clrn
    ic|bus|platform|native|audio|snd|sr[0]|clrn
    ic|bus|platform|native|audio|snd|sr[1]|clrn
    ic|bus|platform|native|audio|snd|dr[0]|clrn
    ic|bus|platform|native|audio|snd|dr[1]|clrn
    ic|bus|platform|clocks|audio_release[0]|clrn
    ic|bus|platform|clocks|audio_release[1]|clrn
}
if {[llength [lsort -unique $zt_audio_clr_names]] != 10} {error "AUDIO RESET SCOPE: expected ten unique pins"}
set zt_audio_clr_collections {}
foreach expected $zt_audio_clr_names {
    lappend zt_audio_clr_collections [zt_exact_audio_async_clr $expected]
}
foreach clr $zt_audio_clr_collections {
    set_false_path -setup -to $clr
    set_false_path -hold -to $clr
}
# POST-FIT: Verify every exact scope, actual raw async assertion propagation,
# and local D setup/hold stage0->1 plus stage1->consumer timing remain intact.
# Cutting recovery/removal at CLR is NOT evidence of bounded raw assertion delay.
