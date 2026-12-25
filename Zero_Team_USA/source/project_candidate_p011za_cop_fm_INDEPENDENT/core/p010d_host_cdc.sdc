# P010C independent host CDC addendum, SOURCE REVIEW ONLY; DO NOT SOURCE IN RELEASE YET.
# No broad asynchronous clock groups, no path through second synchronizer stage,
# no reset-pin waivers, no source-composite CDC exemptions.
# For registered single-bit sources only, same 8 ns / 0 ns bound as P010B.
# Original P009B physical fit contains "~DUPLICATE" replicas of several sources.
# Require one base source and one first-stage destination; allow zero to three
# explicitly named source replicas; reject all destination replicas.
proc p010d_host_cdc_first_stage {logical first {limit 8.0}} {
    # Use the same exact alias-qualified helper already sourced by core_constraints.sdc.
    p010b_exact_cdc $logical $first $limit
}
# Payload already constrained by candidate_cdc_bundles_v2.sdc. Mailbox toggles
# stay stable until ack crosses back; downstream synchronous logic NOT cut.
p010d_host_cdc_first_stage {*|zt_p005_control_mailbox:control_cdc|req} {*|zt_p005_control_mailbox:control_cdc|req_sync[0]}
p010d_host_cdc_first_stage {*|zt_p005_control_mailbox:control_cdc|ack} {*|zt_p005_control_mailbox:control_cdc|ack_sync[0]}
# Level handshake: actual destination commit drives sys_ack; remains until
# host request deassertion crosses back. Sticky sys_fault persists to cold.
foreach cmd {begin_cross finish_cross} {
    p010d_host_cdc_first_stage "*|zt_p005_command_cdc:$cmd|sys_ack" "*|zt_p005_command_cdc:$cmd|a_sync\[0\]"
    p010d_host_cdc_first_stage "*|zt_p005_command_cdc:$cmd|sys_fault" "*|zt_p005_command_cdc:$cmd|f_sync\[0\]"
}
# Parser reset_n is a registered slow level; first data-stage only.
p010d_host_cdc_first_stage {*|zt_core_bridge_cmd_guarded_p005:commands|reset_n} {*|zt_pocket_platform_p005:platform|host_reset_s[0]}
# HB_BITS=4, MSB transition period >= 8/96MHz = 83.333ns; source max
# delay 8ns is much less than minimum transition spacing.
foreach watch {sys_watch video_watch audio_watch} {
    p010d_host_cdc_first_stage "*|zt_p005_clock_watch:$watch|hb_count\[3\]" "*|zt_p005_clock_watch:$watch|hb_sync\[0\]"
}
# NOT ACTIVE: begin_req/finish_req currently decode safe && WAIT state.
# Stage in host registers before crossing, preserving asynchronous quiescent
# fault assertion via existing independent clamp and common epoch reset.
# Following two paths become eligible only AFTER RTL staging + regression:
# p010d_host_cdc_first_stage {*|zt_pocket_platform_p005:platform|begin_req_registered} {*|zt_p005_command_cdc:begin_cross|r_sync[0]}
# p010d_host_cdc_first_stage {*|zt_pocket_platform_p005:platform|finish_req_registered} {*|zt_p005_command_cdc:finish_cross|r_sync[0]}
# main_fault_host uses sys/video fault OR. Do not constrain an arbitrary
# subset of drivers to fault_sys_sync[0]; stage a source bit if needed.
# ISSUE NOT REPRODUCED IN SIMULATION - PROPOSED FIX IS UNVERIFIED.
