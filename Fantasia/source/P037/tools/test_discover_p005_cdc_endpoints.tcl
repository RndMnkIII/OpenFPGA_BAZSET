source [file join [file dirname [info script]] discover_p005_cdc_endpoints.tcl]

proc get_registers {args} {
    set p [lindex $args end]
    if {$p eq {x|head[8]}} {return [list {x|head[8]} {x|head[8]~DUPLICATE}]}
    return {}
}
proc get_collection_size {c} {llength $c}
proc get_register_info {key id} {return $id}
proc foreach_in_collection {v c b} {uplevel 1 [list foreach $v $c $b]}
proc p005_cdc_mock {} {
    array set logical {{x|head[8]} a {other|x|head_other[8]} b}
    array set physical {{x|head[8]} a {x|head[8]~DUPLICATE} b}
    set bad 0
    p005_cdc_endpoint pos x head {8}
    if {$bad!=0} {error unexpected}
    p005_cdc_endpoint neg x head {7}
    if {$bad!=1} {error expected_missing}
    set {logical(root|x|head[8])} c
    p005_cdc_endpoint dup x head {8}
    if {$bad!=2} {error expected_ambiguous}
    puts "P005_CDC_MOCK PASS"
}
p005_cdc_mock

