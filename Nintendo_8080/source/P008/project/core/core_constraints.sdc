# Asynchronous mailbox crossings: source holds bundled payload until ack;
# destination waits for two synchronizer stages and a settle edge, captures
# data and command, then decodes strictly in the destination domain.
proc family_bound_col {label s d max_ns} {
 set sc [get_collection_size $s]
 set dc [get_collection_size $d]
 puts "FAMILY_CDC $label sources=$sc destinations=$dc max=$max_ns"
 if {$sc == 0 || $dc == 0} {
   error "FAMILY CDC endpoint missing: $label"
 }
 set_max_delay -from $s -to $d $max_ns
 set_min_delay -from $s -to $d 0
}
proc family_bound {src dst max_ns} {
 family_bound_col "$src -> $dst" [get_registers $src] [get_registers $dst] $max_ns
}
family_bound {*|stream|held*} {*|stream|word*} 20
set kindsrc [remove_from_collection [get_registers {*|stream|kind*}] [get_registers {*|stream|kind_game*}]]
family_bound_col {host command -> registered game command} $kindsrc [get_registers {*|stream|kind_game*}] 20
family_bound {*|stream|req} {*|stream|req_sync[0]} 20
family_bound {*|stream|ack} {*|stream|ack_sync[0]} 13
family_bound {*|board|ready} {*|stream|ready_sync[0]} 13
family_bound {*|ingress|fault} {*|stream|fault_sync[0]} 13
family_bound {*|io|run_host} {*|io|run_sync[0]} 20
family_bound {*|controls|held*} {*|controls|dst_data*} 20
family_bound {*|controls|req} {*|controls|req_sync[0]} 20
family_bound {*|controls|ack} {*|controls|ack_sync[0]} 13
family_bound {*|snd|held*} {*|snd|dst_data*} 80
family_bound {*|snd|req} {*|snd|req_sync[0]} 80
family_bound {*|snd|ack} {*|snd|ack_sync[0]} 20
