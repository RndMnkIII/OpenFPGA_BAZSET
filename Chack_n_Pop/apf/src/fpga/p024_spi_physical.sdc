create_clock -name clk_74a -period 13.468 [get_ports clk_74a]
create_clock -name clk_74b -period 13.468 [get_ports clk_74b]
create_clock -name bridge_spiclk -period 13.468 [get_ports bridge_spiclk]
derive_pll_clocks
# P024: keep the related system/video PLL outputs timed. Preserve APF donor SPI grouping.
derive_clock_uncertainty
# All bounded async data paths must meet these physical budgets; no global sys/audio cut.
proc chack_regs {pattern} {
    set nodes [get_registers $pattern]
    if {[get_collection_size $nodes] == 0} {post_message -type error "CDC empty collection: $pattern"}
    return $nodes
}
proc chack_bound {src dst budget} {
    set s [chack_regs $src]
    set d [chack_regs $dst]
    set_max_delay -from $s -to $d $budget
    # No phase-dependent hold requirement on asynchronous inputs.
    set_min_delay -from $s -to $d -5.0
}
foreach {box budget} {pads 12.0 dip_mail 12.0 audio_mail 20.0} {
    set prefix "*|chack_pocket_mailbox:$box|"
    chack_bound "${prefix}held\[*\]" "${prefix}dst_data\[*\]" $budget
}
 # Identical pad/DIP mailbox control registers may merge; wildcard only these exact stage types.
chack_bound {*|chack_pocket_mailbox:*|req} {*|chack_pocket_mailbox:*|req_sync[0]} 12.0
chack_bound {*|chack_pocket_mailbox:*|ack} {*|chack_pocket_mailbox:*|ack_sync[0]} 12.0
chack_bound {*|chack_pocket_loader:loader|wg[*]} {*|chack_pocket_loader:loader|w1[*]} 12.0
chack_bound {*|chack_pocket_loader:loader|rg[*]} {*|chack_pocket_loader:loader|r1[*]} 12.0
set_max_skew -from [chack_regs {*|chack_pocket_loader:loader|wg[*]}] -to [chack_regs {*|chack_pocket_loader:loader|w1[*]}] 8.0
set_max_skew -from [chack_regs {*|chack_pocket_loader:loader|rg[*]}] -to [chack_regs {*|chack_pocket_loader:loader|r1[*]}] 8.0
chack_bound {*|chack_pocket_loader:loader|finish} {*|chack_pocket_loader:loader|fin1} 12.0
chack_bound {*|chack_pocket_loader:loader|host_error} {*|chack_pocket_loader:loader|err1} 12.0
set sysclk [get_clocks {*|sys_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk}]
foreach endpoint {{*|chack_pocket_glue:io|board_por_h[0]} {*|chack_pocket_glue:io|ready_h[0]} {*|chack_pocket_glue:io|reject_h[0]}} {
    set d [chack_regs $endpoint]
    set_max_delay -from $sysclk -to $d 12.0
    set_min_delay -from $sysclk -to $d -5.0
}
# Async assertion into reset pipes only; local pipe stage-to-stage and fanout remain timed.
# The explicit host-clock source excludes all local sys/audio paths.
set hostclk [get_clocks clk_74a]
foreach endpoint {{*|chack_pocket_glue:io|host_run[*]} {*|chack_pocket_glue:io|audio_run[*]} {*|chack_pocket_mailbox:audio_mail|sr[*]} {*|chack_pocket_mailbox:*|dr[*]}} {
    set_false_path -from $hostclk -to [chack_regs $endpoint]
}

# Audit-only: replace donor clock group with bounded exact SPI receive endpoints.
chack_bound {*|rx_byte[*]} {*|rx_byte_1[*]} 12.0
chack_bound {*|rx_byte_done} {*|synch_3:s03|stage_1[0]} 12.0

