# P011 Isolated proposal, NOT admitted into production or fitted.
# 96 MHz pin stream, every cycle valid. Candidate CAP=8355ps, nominal FWD=4991ps.
# To preserve actual v4 read-word identity after one-period retime, intended
# setup FWD 4.991ns -> CAP 18.771ns (13.780ns); next-word HOLD must be
# FWD 15.407ns -> CAP 18.771ns (3.364ns).
# The later phase crosses the ideal forwarded edge. DO NOT allow STA to
# select the earlier CAP 8.355ns as the capture, or to skip next-word hold.
# TimeQuest 17 local set_multicycle_path docs state HOLD multicycles are
# computed relative to setup, default hold0. Here full-rate data means HOLD0,
# unlike hold1 for a genuinely data-held multi-cycle CE path.
# Scope only actual same-bit DQ input pin -> packed capture register.
# DO NOT use without inspecting both all-corner full_path reports: if edge
# relationship differs from intended or a path is not packed, stop.
for {set b 0} {$b < 16} {incr b} {
    set pin [get_ports [format {dram_dq[%d]} $b]]
    set dst [get_registers -nowarn [format {*|zt_sdram_toki_p024_cl3_96_safe_p005:controller|t264_native_negedge_data[%d]} $b]]
    if {[get_collection_size $pin] != 1 || [get_collection_size $dst] != 1} {
        error "P011 capture edge endpoint mismatch bit $b"
    }
    set_multicycle_path -setup -end -from $pin -to $dst 2
    set_multicycle_path -hold  -end -from $pin -to $dst 0
}
# Keep existing 6.25 ns input max / 1.75 ns input min; no changes to
# output setup/hold, CAP->negedge SYS->posedge SYS, or any other timing path.
