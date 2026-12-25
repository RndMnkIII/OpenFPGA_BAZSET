# P008 provisional CDC: only exact held-data and FIFO Gray register boundaries.
# No blanket clock-group cuts, no reset/related-clock waivers.
proc zt_p008_reg_scope {pattern min_count max_count} {
    set c [get_registers -nowarn $pattern]
    set n [get_collection_size $c]
    post_message "ZT P008 CDC scope $pattern count=$n"
    if {$n < $min_count || $n > $max_count} {error "CDC register endpoint count not qualified: $pattern"}
    return $c
}
foreach {srcpat dstpat} {
    {*|zt_pocket_async_ingress_p005:ingress|wgray[*] *|zt_pocket_async_ingress_p005:ingress|wbin[4]*} {*|zt_pocket_async_ingress_p005:ingress|wgray_sys_m[*]}
    {*|zt_pocket_async_ingress_p005:ingress|rgray[*] *|zt_pocket_async_ingress_p005:ingress|rbin[4]*} {*|zt_pocket_async_ingress_p005:ingress|rgray_host_m[*]}
} {
    set src [zt_p008_reg_scope $srcpat 5 15]
    set dst [zt_p008_reg_scope $dstpat 5 5]
    set_max_delay -from $src -to $dst 8.0
    set_min_delay -from $src -to $dst 0.0
}
foreach {srcpat dstpat min_count max_count limit} {
    {*|zt_p005_control_mailbox:control_cdc|held[*]} {*|zt_p005_control_mailbox:control_cdc|sys_control[*]} 32 163 16.0
    {*|family_pocket_mailbox:snd|held[*]} {*|family_pocket_mailbox:snd|dst_data[*]} 16 16 35.0
} {
    set src [zt_p008_reg_scope $srcpat $min_count $max_count]
    set dst [zt_p008_reg_scope $dstpat $min_count $max_count]
    set_max_delay -from $src -to $dst $limit
    set_min_delay -from $src -to $dst 0.0
}
