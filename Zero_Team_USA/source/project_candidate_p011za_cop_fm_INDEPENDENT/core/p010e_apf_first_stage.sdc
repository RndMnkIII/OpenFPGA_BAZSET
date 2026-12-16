# P010 APF first-stage timing budget candidate (not imported, no Quartus).
# Provenance: project_candidate_p010c/apf/io_bridge_peripheral.v and
# apf/common.v synch_3, io_pad_controller.v. P009B STA "Clock Transfers"
# records exactly nine bridge_spiclk -> clk_74a setup/hold paths:
# 8 RX byte bundle bits and one byte-done strobe. Stock receive fixture
# verification/tb_zt_pocket_apf_spi_p005.sv uses 32ns SPI period, 14ns host
# period; APF physical clock declarations alone do not certify max SPI rate.
# rx_byte held until another group of four PHY clock edges; byte-done has a
# 3-stage synchronizer and two additional host delays before consume.
# Limit first-stage route to 8ns, comfortably below the 13.468ns host period.
# Async pad/SS first stage budget 5ns propagation. No external receiver
# setup/hold values are assumed; no group cuts or reset-recovery waivers.
# NOTE: Fitted endpoint names must be unique; fail closed if renamed/pruned.
proc p010_apf_select_exact {scope re expected label} {
    set matched [list]
    foreach_in_collection rr [get_registers -nowarn $scope] {
        set n [get_register_info -name $rr]
        if {[regexp $re $n]} {
            lappend matched $n
        }
    }
    if {[llength $matched] != $expected} {error "P010E APF name count mismatch: $label"}
    set result [get_registers -nowarn $matched]
    set count [get_collection_size $result]
    post_message "P010 APF first-stage $label count=$count expected=$expected"
    if {$count != $expected} {
        error "P010 APF endpoint mismatch: $label"
    }
    return $result
}
set p010_apf_rx_src [p010_apf_select_exact {*io_bridge_peripheral:ibs|*} {io_bridge_peripheral:ibs\|rx_byte\[[0-7]\]$} 8 RX_BUNDLE_SRC]
set p010_apf_rx_dst [p010_apf_select_exact {*io_bridge_peripheral:ibs|*} {io_bridge_peripheral:ibs\|rx_byte_1\[[0-7]\]$} 8 RX_BUNDLE_DST]
set p010_apf_done_src [p010_apf_select_exact {*io_bridge_peripheral:ibs|*} {io_bridge_peripheral:ibs\|rx_byte_done$} 1 RX_DONE_SRC]
set p010_apf_done_dst [p010_apf_select_exact {*io_bridge_peripheral:ibs|synch_3:s03|*} {io_bridge_peripheral:ibs\|synch_3:s03\|stage_1(\[0\])?$} 1 RX_DONE_DST]
foreach {from to} [list $p010_apf_rx_src $p010_apf_rx_dst $p010_apf_done_src $p010_apf_done_dst] {
    set_max_delay -from $from -to $to 8.0
    set_min_delay -from $from -to $to 0.0
}
set p010_apf_ss [get_ports {bridge_spiss}]
set p010_apf_pad [get_ports {bridge_1wire}]
if {[get_collection_size $p010_apf_ss] != 1 || [get_collection_size $p010_apf_pad] != 1} {
    error "P010 APF async input pin count mismatch"
}
set p010_apf_ss_dst [p010_apf_select_exact {*io_bridge_peripheral:ibs|synch_3:s02|*} {io_bridge_peripheral:ibs\|synch_3:s02\|stage_1(\[0\])?$} 1 SPI_SS_FIRST]
set p010_apf_pad_dst [p010_apf_select_exact {*io_pad_controller:ipm|synch_3:s01|*} {io_pad_controller:ipm\|synch_3:s01\|stage_1(\[0\])?$} 1 PAD_1WIRE_FIRST]
foreach {from to} [list $p010_apf_ss $p010_apf_ss_dst $p010_apf_pad $p010_apf_pad_dst] {
    set_max_delay -from $from -to $to 5.0
    set_min_delay -from $from -to $to 0.0
}
# All actual MOSI/MISO RX pin setup/hold, raw SPI SS reset recovery/removal,
# downstream synch_3 stages, pad FSM, DDR video, audio and normal host paths
# remain timed/unmodified. External delay budgets require hardware contract.
