# Namco NB-2 (The Outfoxies) P001. Quartus 17.0. Each exception names one crossing; no clock groups.
create_clock -name clk_74a -period 13.468 [get_ports clk_74a]
create_clock -name clk_74b -period 13.468 [get_ports clk_74b]
create_clock -name bridge_spiclk -period 13.468 [get_ports bridge_spiclk]
derive_pll_clocks
set D_GAME [get_clocks {*video_pll*general[0]*divclk}]
set D_PIX  [get_clocks {*video_pll*general[1]*divclk}]
set D_AUD  [get_clocks {*audio_pll*divclk}]
set D_SYS  [get_clocks clk_74a]
foreach {n c} [list game $D_GAME pixel $D_PIX audio $D_AUD] { if {[get_collection_size $c] != 1} { error "DB_SDC clock $n: [get_collection_size $c]" } }

# SDRAM: clock is forwarded inverted through a DDR output cell. CL3; data launched by a chip clock edge is
# captured on the second game clock edge after it (setup multicycle 2, as the MiSTer core).
create_generated_clock -name dram_clk_pin -source [get_pins -compatibility_mode {*video_pll*general[0]*divclk}] -invert [get_ports dram_clk]
derive_clock_uncertainty
# AS4C32M16MSA-6 at CL3: tAC 5.5, tOH 2.5, setup 1.5, hold 1.0; 0.4 ns board allowance.
set_input_delay  -clock dram_clk_pin -max 5.9 [get_ports {dram_dq[*]}]
set_input_delay  -clock dram_clk_pin -min 2.1 [get_ports {dram_dq[*]}]
set D_OUT [get_ports {dram_a[*] dram_ba[*] dram_dqm[*] dram_dq[*] dram_ras_n dram_cas_n dram_we_n}]
set_output_delay -clock dram_clk_pin -max 1.9 $D_OUT
set_output_delay -clock dram_clk_pin -min -1.4 $D_OUT
set_multicycle_path -setup 2 -from [get_clocks dram_clk_pin] -to $D_GAME
set_false_path -to [get_ports dram_cke]

# 1. First flop of each two-flop synchronizer, from the named foreign clock only.
proc db_sync {src dst} {
    set d [get_registers -nowarn $dst]
    post_message -type info "DB_SDC sync -> $dst : [get_collection_size $d]"
    if {[get_collection_size $d] > 0} { set_false_path -from $src -to $d }
}
foreach {s d} {req_dst1 AUD src_up_dst1 AUD ack_src1 GAME dst_up_src1 GAME} { db_sync [expr {$d eq "AUD" ? $D_GAME : $D_AUD}] "*bf_cdc_mailbox:sample_mailbox|$s*" }
foreach {s d} {req_dst1 GAME src_up_dst1 GAME ack_src1 SYS dst_up_src1 SYS} { db_sync [expr {$d eq "GAME" ? $D_SYS : $D_GAME}] "*bf_cdc_mailbox:writes|$s*" }
db_sync $D_AUD  {*bf_pcm_cdc:audio_cross|g_session.live_ack1*}
db_sync $D_GAME {*bf_pcm_cdc:audio_cross|mute1*}
db_sync $D_GAME {*bf_nb2_word_loader:loader|settled1*}
db_sync $D_SYS  {*bf_nb2_guest:game|p1_meta*}
db_sync $D_SYS  {*bf_nb2_guest:game|p2_meta*}
db_sync $D_SYS  {*bf_nb2_guest:game|svc_meta*}
db_sync $D_SYS  {*bf_nb2_guest:game|restart_sync[0]*}

# 2. Held buses, captured only after a two-flop request.
proc db_bus {mb ns} {
    set s [get_registers -nowarn "$mb|src_hold*"]; set d [get_registers -nowarn "$mb|dst_data*"]
    post_message -type info "DB_SDC bus $mb : [get_collection_size $s]/[get_collection_size $d]"
    if {[get_collection_size $s] > 0 && [get_collection_size $d] > 0} { set_max_delay -from $s -to $d $ns; set_false_path -hold -from $s -to $d }
}
db_bus {*bf_cdc_mailbox:sample_mailbox} 60.0
db_bus {*bf_cdc_mailbox:writes} 9.0

# 3. Asynchronous clears of reset synchronizers asserted from clk_74a.
foreach r {*bf_reset_sync:gr|* *bf_reset_sync:ar|* *bf_reset_sync:pr|* *bf_reset_sync:board_release|* *bf_reset_sync:run_release|*
           *bf_reset_sync:dreset|* *bf_pcm_cdc:audio_cross|bf_reset_sync:* *bf_cdc_mailbox:sample_mailbox|bf_reset_sync:*
           *bf_cdc_mailbox:writes|bf_reset_sync:dst_release|*} {
    set d [get_registers -nowarn $r]
    post_message -type info "DB_SDC reset $r : [get_collection_size $d]"
    if {[get_collection_size $d] > 0} { set_false_path -from $D_SYS -to $d }
}

# 4. Asynchronous SRAM: seven game clocks (72.3 ns) per access, 55 ns part. Bound pad delays: 10 out + 55 + 6 in.
set_max_delay -to [get_ports {sram_a[*] sram_dq[*] sram_oe_n sram_we_n sram_ub_n sram_lb_n}] 10.0
set_min_delay -to [get_ports {sram_a[*] sram_dq[*] sram_oe_n sram_we_n sram_ub_n sram_lb_n}] 0.0
set_max_delay -from [get_ports {sram_dq[*]}] 6.0
set_min_delay -from [get_ports {sram_dq[*]}] 0.0

# 5. TG68K kernel: nb1_cpu never enables it on edges closer than 3 clocks (from the NB-2 core's NB2.sdc).
set nb2_tg68k [get_keepers -nocase {*|nb1_cpu:cpu|tg68kdotc_kernel:cpu|*}]
set nb2_kcap  [get_keepers -nocase {*|nb1_cpu:cpu|kcap_*}]
set nb2_kin   [get_keepers -nocase {*|nb1_cpu:cpu|kin_*}]
set nb2_pd    [get_keepers -nocase {*|nb2_main_bus:main_bus|kcap_*}]
set_multicycle_path -setup 3 -from $nb2_tg68k -to $nb2_tg68k
set_multicycle_path -hold  2 -from $nb2_tg68k -to $nb2_tg68k
set_multicycle_path -setup 3 -from $nb2_kin -to $nb2_tg68k
set_multicycle_path -hold  2 -from $nb2_kin -to $nb2_tg68k
set_multicycle_path -setup 2 -from $nb2_tg68k -to $nb2_kcap
set_multicycle_path -hold  1 -from $nb2_tg68k -to $nb2_kcap
set_multicycle_path -setup 2 -from $nb2_tg68k -to $nb2_pd
set_multicycle_path -hold  1 -from $nb2_tg68k -to $nb2_pd

# 5b. C75 SFR read mux: the address is held from the request, and rd_q is used two clocks after it.
set nb2_sfra [get_keepers -nocase {*|na1_m37702:cpu|bus_addr*}]
set nb2_sfrq [get_keepers -nocase {*|na1_c69_sfr:sfr|rd_q*}]
set_multicycle_path -setup 2 -from $nb2_sfra -to $nb2_sfrq
set_multicycle_path -hold  1 -from $nb2_sfra -to $nb2_sfrq
