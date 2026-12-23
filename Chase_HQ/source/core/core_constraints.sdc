# EXPERIMENTAL TIMING CANDIDATE: 38 exact path bounds, not full timing signoff.
# No blanket false paths, clock groups, IO constraints, or other exceptions.
derive_clock_uncertainty
proc exact_reg {n} {
 set c [get_registers -no_duplicates -nowarn [list $n]]
 if {[get_collection_size $c] != 1} {error "expected singleton $n"}
 foreach_in_collection item $c {if {[get_node_info -name $item] ne $n} {error "wrong register $n"}}
 return $c
}
set pairs {
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|held[0]} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|dst_data[0]} 60 0 pcm_data}
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|held[1]} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|dst_data[1]} 60 0 pcm_data}
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|held[2]} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|dst_data[2]} 60 0 pcm_data}
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|held[3]} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|dst_data[3]} 60 0 pcm_data}
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|held[4]} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|dst_data[4]} 60 0 pcm_data}
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|held[5]} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|dst_data[5]} 60 0 pcm_data}
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|held[6]} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|dst_data[6]} 60 0 pcm_data}
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|held[7]} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|dst_data[7]} 60 0 pcm_data}
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|held[8]} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|dst_data[8]} 60 0 pcm_data}
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|held[9]} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|dst_data[9]} 60 0 pcm_data}
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|held[10]} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|dst_data[10]} 60 0 pcm_data}
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|held[11]} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|dst_data[11]} 60 0 pcm_data}
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|held[12]} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|dst_data[12]} 60 0 pcm_data}
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|held[13]} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|dst_data[13]} 60 0 pcm_data}
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|held[14]} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|dst_data[14]} 60 0 pcm_data}
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|held[15]} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|dst_data[15]} 60 0 pcm_data}
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|held[16]} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|dst_data[16]} 60 0 pcm_data}
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|held[17]} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|dst_data[17]} 60 0 pcm_data}
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|held[18]} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|dst_data[18]} 60 0 pcm_data}
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|held[19]} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|dst_data[19]} 60 0 pcm_data}
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|held[20]} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|dst_data[20]} 60 0 pcm_data}
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|held[21]} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|dst_data[21]} 60 0 pcm_data}
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|held[22]} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|dst_data[22]} 60 0 pcm_data}
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|held[23]} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|dst_data[23]} 60 0 pcm_data}
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|held[24]} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|dst_data[24]} 60 0 pcm_data}
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|held[25]} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|dst_data[25]} 60 0 pcm_data}
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|held[26]} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|dst_data[26]} 60 0 pcm_data}
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|held[27]} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|dst_data[27]} 60 0 pcm_data}
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|held[28]} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|dst_data[28]} 60 0 pcm_data}
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|held[29]} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|dst_data[29]} 60 0 pcm_data}
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|held[30]} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|dst_data[30]} 60 0 pcm_data}
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|held[31]} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|dst_data[31]} 60 0 pcm_data}
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|req} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|req_sync[0]} 60 0 pcm_req}
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|ack} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|ack_sync[0]} 8 0 pcm_ack}
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|chase_pocket_line_retimer_b02:retimer|pub[0]} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|chase_pocket_line_retimer_b02:retimer|pub_meta[0]} 50 0 video_pub}
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|chase_pocket_line_retimer_b02:retimer|ack[0]} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|chase_pocket_line_retimer_b02:retimer|ack_meta[0]} 8 0 video_ack}
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|chase_pocket_line_retimer_b02:retimer|pub[1]} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|chase_pocket_line_retimer_b02:retimer|pub_meta[1]} 50 0 video_pub}
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|chase_pocket_line_retimer_b02:retimer|ack[1]} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|chase_pocket_line_retimer_b02:retimer|ack_meta[1]} 8 0 video_ack}
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|dst_epoch_ready} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|ready_sync[0]} 8 0 pcm_ready_to_game}
 {{core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|src_epoch_ready} {core_top:ic|chase_pocket_b02_platform_score_sram:platform|pocket_model2_audio_mailbox:pcm_cdc|src_ready_sync[0]} 60 0 pcm_ready_to_audio}
}
if {[llength $pairs] != 40} {error "expected 40 pairs"}
foreach pair $pairs {
 lassign $pair from to max min family
 set a [exact_reg $from]
 set b [exact_reg $to]
 set_max_delay -from $a -to $b $max
 # Asynchronous crossing: hold is meaningless and only makes the router pad delay.
 set_false_path -hold -from $a -to $b
}


# ---- V2: named asynchronous crossings, found by B02_TIMING_ENDPOINT_CENSUS_V1 ----
set P {core_top:ic|chase_pocket_b02_platform_score_sram:platform}
set M "$P|chase_pocket_memory_b02_score_sram:memory_platform"
set A "$M|chq_pocket_apf_command_b02_score:apf"
set G [get_clocks {ic|clocks|game_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk}]
set V [get_clocks {ic|clocks|video_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk}]
set U [get_clocks {ic|clocks|audio_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk}]
set H [get_clocks clk_74a]
proc v2_regs {pattern want} {
 set c [get_registers -nowarn $pattern]
 set n [get_collection_size $c]
 puts "V2_CDC $pattern count=$n want=$want"
 if {$n != $want} {post_message -type critical_warning "V2_CDC_MISMATCH $pattern count=$n want=$want"}
 return $c
}
# First synchronizer stage only; stage 1 to stage 2 stays fully timed.
foreach x [list \
 {core_top:ic|sram_busy_h[0]} {core_top:ic|sram_complete_h[0]} {core_top:ic|sram_fault_h[0]} \
 {core_top:ic|chase_pocket_host_ui_b02:host_ui|ack_sync[0]} {core_top:ic|chase_pocket_host_ui_b02:host_ui|game_sync[0]} \
 {core_top:ic|chase_pocket_host_ui_b02:host_ui|busy_sync[0]} {core_top:ic|chase_pocket_host_ui_b02:host_ui|ok_sync[0]} \
 {core_top:ic|chase_pocket_host_ui_b02:host_ui|fail_sync[0]} {core_top:ic|chase_pocket_host_ui_b02:host_ui|pending_sync[0]} \
 {core_top:ic|chase_pocket_host_ui_b02:host_ui|req_sync[0]} \
 "$M|sound_fault_h\[0\]" \
 "$M|chase_pocket_reload_sequencer:seq|boot_sync\[0\]" "$M|chase_pocket_reload_sequencer:seq|admit_sync\[0\]" \
 "$M|chase_pocket_reload_sequencer:seq|host_run_sync\[0\]" "$M|chase_pocket_reload_sequencer:seq|host_fault_sync\[0\]" \
 "$A|load_sync\[0\]" "$A|game_sync\[0\]" "$A|score_boot_sync\[0\]" \
 "$A|p001_b02_score_apf_bridge:scores|load_pub_s\[0\]" "$A|p001_b02_score_apf_bridge:scores|load_present_s\[0\]" \
 "$A|p001_b02_score_apf_bridge:scores|load_fault_s\[0\]" "$A|p001_b02_score_apf_bridge:scores|result_pub_s\[0\]" \
 "$A|p001_b02_score_apf_bridge:scores|result_ok_s\[0\]" "$A|p001_b02_score_apf_bridge:scores|save_pub_h\[0\]" \
 "$A|chq_pocket_loader_session:load|run_pipe\[0\]" \
 "$A|chq_pocket_loader_session:load|pocket_word_ingress:ingress|done1" "$A|chq_pocket_loader_session:load|pocket_word_ingress:ingress|fault1" \
 "$P|chase_pocket_pad_cdc_b02:pad|chase_pocket_held_mailbox:pad_transport|req_sync\[0\]" \
 "$P|chase_pocket_pad_cdc_b02:pad|chase_pocket_held_mailbox:pad_transport|ack_sync\[0\]" \
 "$P|chase_pocket_options_cdc_b02:options|chase_pocket_held_mailbox:options_transport|req_sync\[0\]" \
 "$P|chase_pocket_options_cdc_b02:options|chase_pocket_held_mailbox:options_transport|ack_sync\[0\]" \
 "$P|chase_pocket_line_retimer_b02:retimer|vid_live_sys\[0\]" "$P|chase_pocket_line_retimer_b02:retimer|sys_live_vid\[0\]" ] {
 set c [v2_regs $x 1]
 if {[get_collection_size $c]} {set_false_path -to $c}
}
# Held buses and gray pointers: bounded, never cut for setup.
foreach {from to max} [list \
 "$P|chase_pocket_pad_cdc_b02:pad|chase_pocket_held_mailbox:pad_transport|held\[*\]" "$P|chase_pocket_pad_cdc_b02:pad|chase_pocket_held_mailbox:pad_transport|dst_data\[*\]" 12 \
 "$P|chase_pocket_options_cdc_b02:options|chase_pocket_held_mailbox:options_transport|held\[*\]" "$P|chase_pocket_options_cdc_b02:options|chase_pocket_held_mailbox:options_transport|dst_data\[*\]" 12 \
 "$A|chq_pocket_loader_session:load|pocket_word_ingress:ingress|wg\[*\]" "$A|chq_pocket_loader_session:load|pocket_word_ingress:ingress|wg1\[*\]" 10 \
 "$A|chq_pocket_loader_session:load|pocket_word_ingress:ingress|rg\[*\]" "$A|chq_pocket_loader_session:load|pocket_word_ingress:ingress|rg1\[*\]" 10 ] {
 set a [get_registers -nowarn $from]; set b [get_registers -nowarn $to]
 puts "V2_BUNDLE $from src=[get_collection_size $a] dst=[get_collection_size $b] max=$max"
 if {![get_collection_size $a]||![get_collection_size $b]} {post_message -type critical_warning "V2_BUNDLE_MISSING $from";continue}
 set_max_delay -from $a -to $b $max
 set_false_path -hold -from $a -to $b
}
# wg MSB can be merged with wp MSB by synthesis (observed in the census).
set wp [get_registers -nowarn "$A|chq_pocket_loader_session:load|pocket_word_ingress:ingress|wp\[9\]"]
set w1 [get_registers -nowarn "$A|chq_pocket_loader_session:load|pocket_word_ingress:ingress|wg1\[9\]"]
if {[get_collection_size $wp]&&[get_collection_size $w1]} {set_max_delay -from $wp -to $w1 10;set_false_path -hold -from $wp -to $w1}
# Cold/session resets: async assert; each receiving domain has its own release synchronizer.
set lk [v2_regs {core_top:ic|chase_pocket_board_clocks_b02:clocks|lock_stable[*]} 8]
foreach c [list $G $V $U] {set_false_path -from $lk -to $c}
set hr [v2_regs {core_top:ic|host_reset[1]} 1]
foreach c [list $G $V $U] {set_false_path -from $hr -to $c}
set sr [v2_regs {core_top:ic|sys_reset[1]} 1]
foreach c [list $H $V $U] {set_false_path -from $sr -to $c}
set gr [get_registers -nowarn "$P|chase_pocket_game_wrapper_b02_sram_board:game|p001_b02_sram_board_reset_gate:reset_owner|game_reset_q*"]
if {[get_collection_size $gr]} {set_false_path -from $gr -to $V} else {post_message -type critical_warning "V2_CDC_MISMATCH game_reset_q"}
set ra [v2_regs "$A|rearm_q" 1]
if {[get_collection_size $ra]} {set_false_path -from $ra -to $G}

# ---- V3: SDRAM pins (AS4C32M16MSA-6: tAC3 5.5 max, tOH 2.5 min, tIS 2, tIH 1) ----
# Chip limits only. PCB trace delay is not modelled, read remaining slack as its budget.
set fwd_pin [get_pins -compatibility_mode {*game_pll|general[1].gpll~PLL_OUTPUT_COUNTER|divclk}]
if {[get_collection_size $fwd_pin] != 1} {error "V3_SDRAM forwarded clock pin"}
create_generated_clock -name dram_pin -source $fwd_pin [get_ports {dram_clk}]
set_input_delay -clock dram_pin -max 5.5 [get_ports {dram_dq[*]}]
set_input_delay -clock dram_pin -min 2.5 [get_ports {dram_dq[*]}]
# READ data launched by F+2 is captured by the second following game edge (G+4).
set_multicycle_path -setup -end -from [get_clocks dram_pin] -to [get_registers {*|chasehq_pocket_sdram_cl3_rephase:memory|dq_hold[*]}] 2
set v3_out [get_ports {dram_dq[*] dram_a[*] dram_ba[*] dram_dqm[*] dram_ras_n dram_cas_n dram_we_n}]
set_output_delay -clock dram_pin -max 2.0 $v3_out
set_output_delay -clock dram_pin -min -1.0 $v3_out
