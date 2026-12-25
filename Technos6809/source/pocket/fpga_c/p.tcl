project_open ap_core
create_timing_netlist -model slow
read_sdc
update_timing_netlist
set_operating_conditions 8_slow_1100mv_0c
update_timing_netlist
foreach_in_collection p [get_timing_paths -setup -npaths 12 -less_than_slack 0] { puts "PATH [get_path_info $p -slack] | [get_node_info -name [get_path_info $p -from]] -> [get_node_info -name [get_path_info $p -to]]" }
project_close
