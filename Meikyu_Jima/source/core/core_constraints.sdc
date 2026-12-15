# Related 48/96 MHz PLL clocks remain timed. Only actual asynchronous
# interface synchronizers and bundled mailbox payloads have exceptions.
derive_clock_uncertainty
set_clock_groups -asynchronous -group [get_clocks bridge_spiclk] -group [get_clocks clk_74a] -group [get_clocks clk_74b]
proc m77_select {scope re} {
 set result [get_registers -nowarn {__M77_NO_MATCH__}]
 foreach_in_collection r [get_registers -nowarn $scope] {
  if {[regexp $re [get_register_info -name $r]]} {
   set result [add_to_collection $result [get_registers [get_register_info -name $r]]]
  }
 }
 return $result
}
proc m77_first {scope re label} {
 set dst [m77_select $scope $re]
 if {[get_collection_size $dst] < 1} {post_message -type warning "M77_CDC_MISSING $label";return}
 set_false_path -to $dst
 post_message -type info "M77_CDC_FIRST $label [get_collection_size $dst]"
}
proc m77_bundle {scope sre dre bound label} {
 set src [m77_select $scope $sre]
 set dst [m77_select $scope $dre]
 if {[get_collection_size $src] < 1 || [get_collection_size $dst] < 1} {post_message -type warning "M77_CDC_MISSING $label";return}
 set_max_delay -from $src -to $dst $bound
 set_false_path -hold -from $src -to $dst
 post_message -type info "M77_CDC_BUNDLE $label [get_collection_size $src] [get_collection_size $dst] $bound"
}
set fifo {*|apf_word_loader:stream|*}
set glue {*|m77_pocket_glue:io|*}
set transport {*|m77_sdram_transport:transport|*}
m77_bundle $fifo {\|rg\[[0-9]+\]$} {\|rg1\[[0-9]+\]$} 10 fifo_read_gray
m77_bundle $fifo {\|wg\[[0-9]+\]$} {\|wg1\[[0-9]+\]$} 10 fifo_write_gray
m77_first $fifo {\|(done_h|err_h|epoch_b|commit_b|fail_b)\[0\]$} fifo_status_first
m77_first $fifo {\|(hr|br)\[[01]\]$} fifo_reset_release
foreach {scope label} [list {*|m62_pocket_mailbox:ctrl_mail|*} controls {*|m62_pocket_mailbox:audio_mail|*} audio] {
 m77_first $scope {\|(req_sync|ack_sync)\[0\]$} ${label}_handshake_first
 m77_first $scope {\|(sr|dr)\[[01]\]$} ${label}_reset_release
 m77_bundle $scope {\|held\[[0-9]+\]$} {\|dst_data\[[0-9]+\]$} 20 ${label}_payload
}
m77_first $glue {\|host_lock\[0\]$} host_lock_first
m77_first $glue {\|br\[[01]\]$} board_reset_release
m77_first $transport {\|(req_m|resp_b|ready_b|fault_b)\[0\]$} mem_handshake_first
m77_first $transport {\|(mr|br)\[[01]\]$} mem_reset_release
m77_bundle $transport {\|read_hold\[[0-9]+\]$} {\|port_addr\[[0-9]+\]$} 20 mem_address
m77_bundle $transport {\|response_hold\[[0-9]+\]$} {\|read_data\[[0-9]+\]$} 20 mem_response
# FIFO RAM output delay is explicitly bounded, rather than globally disabled.
m77_bundle $fifo {\|fifo~[0-9]+$} {\|word_data\[[0-9]+\]$} 10 fifo_payload
