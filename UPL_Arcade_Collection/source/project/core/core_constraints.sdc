# P002 APF clocks. Only exact CDC endpoints are relaxed. SDRAM I/O delay
# constraints remain a physical signoff item; no fake timing closure.
derive_clock_uncertainty
set_clock_groups -asynchronous -group [get_clocks bridge_spiclk] -group [get_clocks clk_74a] -group [get_clocks clk_74b]
proc upl_select {scope re} {
 set result [get_registers -nowarn {__UPL_NO_MATCH__}]
 foreach_in_collection r [get_registers -nowarn $scope] {
  if {[regexp $re [get_register_info -name $r]]} {
   set result [add_to_collection $result [get_registers [get_register_info -name $r]]]
  }
 }
 return $result
}
proc upl_first {scope re label} {
 set dst [upl_select $scope $re]
 if {[get_collection_size $dst] < 1} {post_message -type warning "UPL_CDC_MISSING $label";return}
 set_false_path -to $dst
}
proc upl_bundle {scope sre dre bound label} {
 set src [upl_select $scope $sre]
 set dst [upl_select $scope $dre]
 if {[get_collection_size $src] < 1 || [get_collection_size $dst] < 1} {post_message -type warning "UPL_CDC_MISSING $label";return}
 set_max_delay -from $src -to $dst $bound
 set_false_path -hold -from $src -to $dst
}
set fifo {*|licensed_upl_pocket_rom_ingress:ingress|*}
set memory {*|licensed_upl_pocket_mem_cdc:cdc|*}
set audio {*|m62_pocket_mailbox:audio_mail|*}
set glue {*|licensed_upl_pocket_glue:io|*}
set front {*|licensed_upl_robokid_pocket_frontend:frontend|*}
upl_bundle $fifo {\|rg\[[0-9]+\]$} {\|rg1\[[0-9]+\]$} 10 fifo_read_gray
upl_bundle $fifo {\|wg\[[0-9]+\]$} {\|wg1\[[0-9]+\]$} 10 fifo_write_gray
upl_first $fifo {\|(commit_sync|fail_sync|run_sync|done_sync)\[0\]$} fifo_status
upl_first $memory {\|(req_sync|reply_sync)\[0\]$} mem_handshake
# Request payload is held until reply returns. Fast-domain command accept
# is at least two synchronizer edges after source writes the payload.
upl_first $audio {\|(req_sync|ack_sync)\[0\]$} audio_handshake
upl_bundle $audio {\|held\[[0-9]+\]$} {\|dst_data\[[0-9]+\]$} 20 audio_payload
upl_first $glue {\|(ready_h|audio_h)\[0\]$} boot_ready
upl_first $front {\|reset_sync\[0\]$} frontend_reset
# Retimed request payload is captured in memory-domain registers only after
# the request toggle has crossed two destination synchronizer stages.
upl_bundle $memory {\|(req_write|req_addr\[[0-9]+\]|req_data\[[0-9]+\])$} {\|(mem_write|mem_addr\[[0-9]+\]|mem_data\[[0-9]+\])$} 18 mem_request_payload
upl_bundle $memory {\|reply_data\[[0-9]+\]$} {\|read_data\[[0-9]+\]$} 65 mem_reply_payload
upl_first $front {\|(mode1|controls1)\[[0-9]+\]$} frontend_mode_controls

# Async assertion into dedicated reset synchronizers only. Deassertion
# propagates through two local clock edges; downstream recovery is timed.
# Source-qualified exceptions preserve timing of synchronizer stage 0 -> 1.
proc upl_reset_entry {srcscope sre dstscope dre label} {
 set src [upl_select $srcscope $sre]
 set dst [upl_select $dstscope $dre]
 if {[get_collection_size $src] < 1 || [get_collection_size $dst] < 1} {post_message -type warning "UPL_CDC_MISSING $label";return}
 set_false_path -from $src -to $dst
}
set bootre {\|(host_reset|ready_h|audio_h)\[1\]$}
upl_reset_entry $glue $bootre $fifo {\|load_reset_sync\[[01]\]$} fifo_reset_entry
upl_reset_entry $glue $bootre $front {\|board_reset_sync\[[01]\]$} frontend_reset_entry
upl_reset_entry $glue $bootre $audio {\|(sr|dr)\[[01]\]$} audio_reset_entry
upl_reset_entry $glue {\|mem_reset\[1\]$} $memory {\|board_reset_sync\[[01]\]$} mem_cdc_reset_entry
