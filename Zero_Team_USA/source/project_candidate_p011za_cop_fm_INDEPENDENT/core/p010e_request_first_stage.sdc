# P010D narrow command-request CDC bound; keep original admission RTL.
# Both commands are held until actual destination acknowledgement; 8 ns max,
# 0 ns min matching original P010B first-stage data bounds. No false path.
# Local Quartus 17.0 help (::quartus::sdc 1.5 set_max_delay) explicitly
# supports collections of clocks, registers, ports, pins or cells in -from/-to.
# clk_74a source captures all real host Q->safe/WAIT decode->r_sync[0] D paths
# and no other endpoint, avoiding unsafe source staging (paired audit).
# Cold-reset assertion paths from raw async controls, reset synchronizer pins,
# destination second stage and all regular same-domain paths remain timed.
set p010d_req_host_ck [get_clocks {clk_74a}]
if {[get_collection_size $p010d_req_host_ck] != 1} {
    error "P010D request source host clock endpoint mismatch"
}
foreach request_inst {begin_cross finish_cross} {
    set reqpat "*|zt_p005_command_cdc:${request_inst}|r_sync\[0\]"
    set reqdst [get_registers -nowarn $reqpat]
    set reqcopies [get_registers -nowarn "${reqpat}~DUPLICATE*"]
    if {[get_collection_size $reqdst] != 1 ||
        [get_collection_size $reqcopies] != 0} {
        error "P010D exact request first-stage endpoint mismatch: $reqpat"
    }
    post_message "P010D request CDC: clk_74a -> $reqpat max=8.0 min=0.0 ns"
    set_max_delay -from $p010d_req_host_ck -to $reqdst 8.0
    set_min_delay -from $p010d_req_host_ck -to $reqdst 0.0
}
# Postfit mandatory: report all incoming paths to each r_sync[0] without
# -from filter; check any non-clk_74a/raw async endpoint remains safe and
# verify actual clock-launched D path count nonzero, setup/hold closure;
# verify r_sync[0]->r_sync[1] still normally timed. Not physical signoff.
