# EXPRO02 Pocket: candidate timing procedures to bind to actual mapped nodes.
# Related SYS, CLK90, MEM clocks MUST remain timed against one another.
# Do not globally set_clock_groups -asynchronous; it would hide Gray and
# bundled-data max/min constraints. Validate all mapped endpoint counts.
proc expro02_bound_cdc {from_pattern to_pattern expected_from expected_to budget} {
    set from [get_registers -nowarn $from_pattern]
    set to [get_registers -nowarn $to_pattern]
    set nf [get_collection_size $from]
    set nt [get_collection_size $to]
    puts "EXPRO02_CDC $from_pattern ($nf) -> $to_pattern ($nt) budget=$budget"
    if {$nf != $expected_from || $nt != $expected_to} {
        error "EXPRO02_CDC endpoint count mismatch; inspect actual MAP hierarchy"
    }
    set_max_delay -from $from -to $to $budget
    set_min_delay -from $from -to $to 0.0
}
# Proposed binding list; actual mapped names and sizes not verified yet.
# Host -> sys: 9-bit head_gray to head_m <=12ns. Sys -> host: 9-bit
# tail_gray to tail_m <=12ns (both comfortably below source periods).
# Use count 9 each and enforce range/skew by max/min; check actual
# first-stage paths separately from synchronizer stage1->stage2.
# Host held DIP[7:0]/[23:16], mask -> sys DIP data/write pulse; 12ns,
# and controls pad_mail payload -> dst_data <=12ns; select retained bits
# only. Request/ack tokens have 2FF sync, plus 1-3 extra settle edges.
# AV audio_payload[*] -> latest_pcm[*] 12ns, req_tgl -> req_meta,
# ack_tgl -> ack_meta, mute -> mute_meta; exact endpoints post-MAP.
# APF start_seq/end_seq, start_ack/end_ack, run_request, session/error,
# memory/setup/start readiness, and DIP req/ack synchronizer first
# stages need individual audited relationships. Reset/POR and PLL lock
# use independent local release stages; inspect async control recovery/removal.
# The vendor bridge SPI CDC is separate; preserve APF constraints and
# review actual SPI clocks/pins/paths. Physical APF output video and I2S
# timing and forwarded external memory clocks need final mapped IO checks.
