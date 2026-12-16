# P011Y REVIEW: intentional asynchronous assertion only, exact CLR pins.
# Local synchronous reset-release data paths remain timed.
# Fail closed if any physical endpoint changes; do not broaden wildcard scope.
set p011y_clr_names [list \
    {ic|bus|platform|begin_cross|srst[0]|clrn} \
    {ic|bus|platform|begin_cross|srst[1]|clrn} \
    {ic|bus|platform|clocks|audio_watch|obs_reset|rst[0]|clrn} \
    {ic|bus|platform|clocks|audio_watch|obs_reset|rst[1]|clrn} \
    {ic|bus|platform|clocks|epoch_sys|rst[0]|clrn} \
    {ic|bus|platform|clocks|epoch_sys|rst[1]|clrn} \
    {ic|bus|platform|clocks|epoch_video|rst[0]|clrn} \
    {ic|bus|platform|clocks|epoch_video|rst[1]|clrn} \
    {ic|bus|platform|clocks|fault_sys_cold_release|rst[0]|clrn} \
    {ic|bus|platform|clocks|fault_sys_cold_release|rst[1]|clrn} \
    {ic|bus|platform|clocks|sys_watch|obs_reset|rst[0]|clrn} \
    {ic|bus|platform|clocks|sys_watch|obs_reset|rst[1]|clrn} \
    {ic|bus|platform|clocks|video_watch|obs_reset|rst[0]|clrn} \
    {ic|bus|platform|clocks|video_watch|obs_reset|rst[1]|clrn} \
    {ic|bus|platform|control_cdc|srst[0]|clrn} \
    {ic|bus|platform|control_cdc|srst[1]|clrn} \
    {ic|bus|platform|finish_cross|srst[0]|clrn} \
    {ic|bus|platform|finish_cross|srst[1]|clrn} \
    {ic|bus|platform|ingress|sys_release[0]|clrn} \
    {ic|bus|platform|ingress|sys_release[1]|clrn} \
    {ic|bus|platform|native|memory_link|fault_hold[0]|clrn} \
    {ic|bus|platform|native|memory_link|fault_hold[1]|clrn} \
    {ic|bus|platform|native|video|dst_reset[0]|clrn} \
    {ic|bus|platform|native|video|dst_reset[1]|clrn} \
    {ic|bus|platform|native|video|src_reset[0]|clrn} \
    {ic|bus|platform|native|video|src_reset[1]|clrn} \
    {ic|bus|platform|status_cdc|status_mailbox|hrst[0]|clrn} \
    {ic|bus|platform|status_cdc|status_mailbox|hrst[1]|clrn} \
    {ic|bus|platform|status_cdc|status_mailbox|srst[0]|clrn} \
    {ic|bus|platform|status_cdc|status_mailbox|srst[1]|clrn} \
]
set p011y_clr_pins {}
foreach p011y_name $p011y_clr_names {
    set p011y_pin [get_pins -nowarn [list $p011y_name]]
    if {[get_collection_size $p011y_pin] != 1} {error "P011Y CLR endpoint missing or ambiguous: $p011y_name"}
    foreach_in_collection p011y_obj $p011y_pin {
        if {[get_pin_info -name $p011y_obj] ne $p011y_name} {error "P011Y CLR endpoint identity mismatch: $p011y_name"}
    }
    lappend p011y_clr_pins $p011y_pin
}
foreach p011y_pin $p011y_clr_pins {
    set_false_path -setup -to $p011y_pin
    set_false_path -hold -to $p011y_pin
}
puts "P011Y exact asynchronous CLR endpoints: [llength $p011y_clr_pins]"
