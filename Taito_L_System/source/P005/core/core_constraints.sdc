# P001: preserve BAZSET M62 APF transport endpoints and adapt hierarchy.
# No blanket false paths between system and raster.
derive_clock_uncertainty
set_clock_groups -asynchronous -group [get_clocks bridge_spiclk] -group [get_clocks clk_74a] -group [get_clocks clk_74b]
proc tl_select {scope re} {
 set result [get_registers -nowarn {__TL_NO_MATCH__}]
 foreach_in_collection r [get_registers -nowarn $scope] {
  if {[regexp $re [get_register_info -name $r]]} {
   set result [add_to_collection $result [get_registers [get_register_info -name $r]]]
  }
 }
 return $result
}
proc tl_first {scope re label} {
 set dst [tl_select $scope $re]
 if {[get_collection_size $dst] < 1} {post_message -type warning "TL_CDC_MISSING $label";return}
 set_false_path -to $dst
}
proc tl_bundle {scope sre dre bound label} {
 set src [tl_select $scope $sre]
 set dst [tl_select $scope $dre]
 if {[get_collection_size $src] < 1 || [get_collection_size $dst] < 1} {post_message -type warning "TL_CDC_MISSING $label";return}
 set_max_delay -from $src -to $dst $bound
 set_false_path -hold -from $src -to $dst
}
set fifo {*|m62_apf_stream:stream|*}
set glue {*|taitol_pocket_glue:io|*}
tl_bundle $fifo {\|rg\[[0-9]+\]$} {\|rg1\[[0-9]+\]$} 10 fifo_rgray
tl_bundle $fifo {\|wg\[[0-9]+\]$} {\|wg1\[[0-9]+\]$} 10 fifo_wgray
tl_first $fifo {\|(done_h|err_h|epoch_s|commit_s|fail_s)\[0\]$} fifo_status
tl_first $fifo {\|board_reset_pipe\[[01]\]$} fifo_reset
tl_bundle $fifo {\|storage~[0-9]+$} {\|hold\[[0-9]+\]$} 10 fifo_ram_payload
foreach n {audio_mail pad_mail rot_mail} {
 set scope "*|m62_pocket_mailbox:$n|*"
 tl_first $scope {\|(req_sync|ack_sync)\[0\]$} mailbox_sync
 tl_first $scope {\|(sr|dr)\[[01]\]$} mailbox_reset
 tl_bundle $scope {\|held\[[0-9]+\]$} {\|dst_data\[[0-9]+\]$} 20 mailbox_payload
}
tl_first $glue {\|host_lock\[0\]$} host_ready
tl_first $glue {\|vid_reset\[0\]$} video_reset
# SDRAM I/O and upstream native-video CDC need post-map endpoint audit
# before any fit/STA acceptance; do not mark this file as timing-qualified.

# Native video event and control synchronizers; constrain only first-stage endpoints.
set tv {*|taitol_video:u_video|*}
tl_first $tv {\|(s_ls|s_en|s_pri|s_bm)\[0\]$} native_video_sync
tl_bundle $tv {\|ln_hold\[[0-9]+\]$} {\|ln_q1\[[0-9]+\]$} 10 native_line_number
# Upstream TaitoL.sdc clock-enable timing assumptions. Internal paths only.
set Z80 [get_keepers {*|tv80s_cen:*|*}]
set_multicycle_path -setup 4 -from $Z80 -to $Z80
set_multicycle_path -hold 3 -from $Z80 -to $Z80
foreach chip {jt03 jt10} {
    set ALL [get_registers "*|${chip}:*|*"]
    set EN [get_registers -nowarn [list "*|${chip}:*|*jt12_div:*|clk_en*" "*|${chip}:*|*jt12_rst:*|rst_n" "*|${chip}:*|*jt12_top:*|cen_reg"]]
    set DATA [remove_from_collection $ALL $EN]
    if {[get_collection_size $ALL] == 0 || [get_collection_size $EN] == 0} {post_message -type warning "TL_CDC_MISSING ${chip}_enable_group"}
    set_multicycle_path -setup 4 -from $DATA -to $ALL
    set_multicycle_path -hold 3 -from $DATA -to $ALL
}
# The cache samples a changing ADPCM address again before declaring it stable,
# matching upstream's hold-only exception. Setup remains checked.
set adpcm_src [get_registers {*|jt10:*|*}]
set adpcm_dst [get_registers {*|taitol_cache:u_mcache|a_q[*] *|taitol_cache:u_bcache|a_q[*]}]
set_false_path -hold -from $adpcm_src -to $adpcm_dst
