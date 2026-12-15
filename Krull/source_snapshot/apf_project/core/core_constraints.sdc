set v40 {ic|io|game_pll|general[1].gpll~PLL_OUTPUT_COUNTER|divclk}
set s50 {ic|io|game_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk}
set v10 [get_registers {*|board|video_div*1*}]
set v5 [get_registers {*|board|vclk}]
set snd [get_registers {*|board|sound_ce}]
set cpu5 [get_registers {*|board|cpu_sq}]
foreach c [list $v10 $v5 $snd $cpu5] {
 if {[get_collection_size $c]!=1} {error "Clock register mismatch"}
 foreach_in_collection id $c {puts "TARGET: [get_node_info -name $id]"}
}
# Divider initial state: second vidclk rising edge sets bit1; vclk toggles at that edge.
# Sound CE rises at the 56th sys edge, falls on the next. CPU sq rises at rollover.
# These phase models are hypotheses until physical PLL and reset phase qualification.
create_generated_clock -name krull_video10 -source $v40 -edges {3 7 11} $v10
create_generated_clock -name krull_video5 -source $v10 -divide_by 2 $v5
create_generated_clock -name krull_sound -source $s50 -edges {111 113 223} $snd
create_generated_clock -name krull_cpu5 -source $s50 -edges {19 29 39} $cpu5
derive_clock_uncertainty
foreach {mail width forward backward} {audio_mail 16 40 10 pad_mail 20 20 13} {
 set rq [get_registers "*$mail|req"]
 set rq0 [get_registers "*$mail|req_sync*0*"]
 set held [get_registers "*$mail|held*"]
 set dst [get_registers "*$mail|dst_data*"]
 set ack [get_registers "*$mail|ack"]
 set ack0 [get_registers "*$mail|ack_sync*0*"]
 foreach {obj size} [list $rq 1 $rq0 1 $held $width $dst $width $ack 1 $ack0 1] {
  if {[get_collection_size $obj]!=$size} {error "$mail endpoint mismatch"}
 }
 # Payload held until ack traverses two stages; no phase-alignment assumption.
 set_max_delay -from $rq -to $rq0 $forward
 set_max_delay -from $held -to $dst $forward
 set_max_delay -from $ack -to $ack0 $backward
 # No false paths; analyze independent physical minimum for asynchronous first stage and stable payload.
 set_min_delay -from $rq -to $rq0 0
 set_min_delay -from $held -to $dst 0
 set_min_delay -from $ack -to $ack0 0
}

# ROM loader bundled-data crossing: capture on existing settle->active edge.
# Source and destination always hold until acknowledgment; low address bits 0..1 tied off.
set ingress_rq [get_registers {*ingress|req}]
set ingress_rq0 [get_registers {*ingress|req_sync*0*}]
set ingress_ack [get_registers {*ingress|ack}]
set ingress_ack0 [get_registers {*ingress|ack_sync*0*}]
set ingress_word [get_registers {*ingress|held*}]
# Do not include held_addr bits with payload bits: use matched suffixes individually.

set ingress_addr [get_registers {*ingress|held_addr*}]
set ingress_data [remove_from_collection $ingress_word $ingress_addr]
set game_word [get_registers {*ingress|game_word*}]
set game_addr [get_registers {*ingress|game_addr*}]
foreach {obj size} [list $ingress_rq 1 $ingress_rq0 1 $ingress_ack 1 $ingress_ack0 1 $ingress_data 32 $ingress_addr 16 $game_word 32 $game_addr 16] {
 if {[get_collection_size $obj]!=$size} {error "ROM CDC endpoint mismatch: [get_collection_size $obj] expected $size"}
}
foreach {src dst bound} [list $ingress_rq $ingress_rq0 20 $ingress_data $game_word 20 $ingress_addr $game_addr 20 $ingress_ack $ingress_ack0 13] {
 set_max_delay -from $src -to $dst $bound
 set_min_delay -from $src -to $dst 0
}

