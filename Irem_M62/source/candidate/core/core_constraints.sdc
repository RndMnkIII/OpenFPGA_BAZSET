# P012: exact endpoint CDC exceptions. No blanket generated-clock exceptions.
create_generated_clock -name m62_sound_div2 -source [get_pins {ic|io|sound_clk|clk}] -divide_by 2 [get_pins {ic|io|sound_clk|q}]
derive_clock_uncertainty
set_clock_groups -asynchronous -group [get_clocks bridge_spiclk] -group [get_clocks clk_74a] -group [get_clocks clk_74b]

# TimeQuest 17.0 get_registers has no -regexp; select from a hierarchy,
# then use Tcl regex against the exact register name.
proc m62_select {scope re} {
 set result [get_registers -nowarn {__M62_NO_MATCH__}]
 foreach_in_collection r [get_registers -nowarn $scope] {
  if {[regexp $re [get_register_info -name $r]]} {
   set result [add_to_collection $result [get_registers [get_register_info -name $r]]]
  }
 }
 return $result
}
proc m62_first {scope re label} {
 set dst [m62_select $scope $re]
 if {[get_collection_size $dst] < 1} {post_message -type warning "M62_CDC_MISSING $label";return}
 set_false_path -to $dst
 post_message -type info "M62_CDC_FIRST $label [get_collection_size $dst]"
}
proc m62_bundle {scope sre dre bound label} {
 set src [m62_select $scope $sre]
 set dst [m62_select $scope $dre]
 if {[get_collection_size $src] < 1 || [get_collection_size $dst] < 1} {post_message -type warning "M62_CDC_MISSING $label";return}
 # Bounded data propagation; destination waits for synchronized request
 # and an additional settling edge. Async hold has no edge relationship.
 set_max_delay -from $src -to $dst $bound
 set_false_path -hold -from $src -to $dst
 post_message -type info "M62_CDC_BUNDLE $label [get_collection_size $src] [get_collection_size $dst] $bound"
}
set fifo {*|m62_apf_stream:stream|*}
set audio {*|m62_pocket_mailbox:audio_mail|*}
set pads {*|m62_pocket_mailbox:pad_mail|*}
set arcade {*|target_top:arcade|*}
set glue {*|m62_pocket_glue:io|*}
# Gray pointer data delay bounded below the shortest clock period, not ignored.
m62_bundle $fifo {\|rg\[[0-9]+\]$} {\|rg1\[[0-9]+\]$} 10 fifo_read_gray
m62_bundle $fifo {\|wg\[[0-9]+\]$} {\|wg1\[[0-9]+\]$} 10 fifo_write_gray
m62_first $fifo {\|(done_h|err_h|epoch_s|commit_s|fail_s)\[0\]$} fifo_status_first
m62_first $fifo {\|board_reset_pipe\[[01]\]$} fifo_async_reset_release
# Two-stage bit synchronizers and local reset pipes, not their downstream logic.
foreach {scope label} [list $audio audio $pads pads] {
 m62_first $scope {\|(req_sync|ack_sync)\[0\]$} ${label}_handshake_first
 m62_first $scope {\|(sr|dr)\[[01]\]$} ${label}_async_reset_release
 m62_bundle $scope {\|held\[[0-9]+\]$} {\|dst_data\[[0-9]+\]$} 20 ${label}_payload
}
m62_first $glue {\|host_lock\[0\]$} host_ready_first
m62_first $glue {\|audio_run_sync\[0\]$} audio_run_first
m62_first $arcade {\|cmd_(req|ack)_sync\[0\]$} command_handshake_first
m62_first $arcade {\|snd_rst_pipe\[[012]\]$} sound_async_reset_release
m62_bundle $arcade {\|cmd_held\[[0-9]+\]$} {\|cmd_dst\[[0-9]+\]$} 20 sound_command_payload

# Dual-clock FIFO RAM payload: read pointer is in board domain; a written
# address cannot be selected until its Gray write pointer traverses wg1/wg2.
# Time the specific memory output -> hold data path within 10ns; the read
# address/enable paths and all host writes remain synchronous and timed.
m62_bundle $fifo {\|storage~[0-9]+$} {\|hold\[[0-9]+\]$} 10 fifo_ram_payload
