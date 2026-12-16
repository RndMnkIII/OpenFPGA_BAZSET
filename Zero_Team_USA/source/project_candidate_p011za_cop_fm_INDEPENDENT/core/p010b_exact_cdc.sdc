# Bounded first-stage CDC paths only. Proven prior exact fitted audio endpoints.
# Source toggles remain stable until acknowledged; no second-stage timing cut.
proc p010b_exact_cdc {a b limit} {
    # TimeQuest 17 get_registers returns duplicated registers by default.
    # Count the source/destination logical bases independently, then retain
    # only the bounded explicit copies of the single exact source register.
    set original [get_registers -no_duplicates -nowarn $a]
    set dst_original [get_registers -no_duplicates -nowarn $b]
    set src [get_registers -nowarn [list $a ${a}~DUPLICATE*]]
    set dst [get_registers -nowarn [list $b ${b}~DUPLICATE*]]
    set sn [get_collection_size $src]
    if {[get_collection_size $original] != 1 ||
        [get_collection_size $dst_original] != 1 ||
        [get_collection_size $dst] != 1 || $sn < 1 || $sn > 4} {
        error "P011A exact bounded first-stage CDC scope mismatch: $a -> $b"
    }
    foreach_in_collection obj $original {set exact_src_name [get_register_info $obj -name]}
    foreach_in_collection obj $dst_original {set exact_dst_name [get_register_info $obj -name]}
    set seen_base 0
    foreach_in_collection obj $src {
        set name [get_register_info $obj -name]
        if {$name eq $exact_src_name} {
            incr seen_base
        } elseif {[string first "${exact_src_name}~DUPLICATE" $name] != 0} {
            error "P011A unexpected CDC source alias: $name"
        }
    }
    if {$seen_base != 1} {error "P011A missing or repeated exact source base"}
    foreach_in_collection obj $dst {
        if {[get_register_info $obj -name] ne $exact_dst_name} {
            error "P011A unexpected CDC destination alias"
        }
    }
    post_message "P011A bounded CDC $a -> $b source-count=$sn, $limit ns"
    set_max_delay -from $src -to $dst $limit
    set_min_delay -from $src -to $dst 0.0
}
p010b_exact_cdc {*|family_pocket_mailbox:snd|req} {*|family_pocket_mailbox:snd|req_sync[0]} 8.0
p010b_exact_cdc {*|family_pocket_mailbox:snd|ack} {*|family_pocket_mailbox:snd|ack_sync[0]} 8.0
