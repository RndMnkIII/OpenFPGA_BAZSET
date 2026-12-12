# P007 candidate - verified against a post-map timing netlist before activation.
# No false paths. Remaining native derived clocks and CDC paths require review.
proc p007_one {label nodes} {
    if {[get_collection_size $nodes] != 1} {error "$label: expected exactly one binding"}
    return $nodes
}
set master_pin [p007_one master [get_pins {ic|clocks|sys_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk}]]
foreach {reg_name clock_name edge_list} {
    c0 native_c0 {9 19 29}
    c1 native_c1 {19 39 59}
    c2 native_c2 {11 23 35}
    c3 native_c3 {23 47 71}
} {
    set target [p007_one $reg_name [get_registers *clkdiv|$reg_name]]
    create_generated_clock -name $clock_name -source $master_pin -edges $edge_list $target
}
set phase_target [p007_one forwarded_pixel [get_registers {*video_io|delayed[4]}]]
create_generated_clock -name pocket_pixel_90 -source $master_pin -edges {29 49 69} $phase_target
derive_clock_uncertainty
