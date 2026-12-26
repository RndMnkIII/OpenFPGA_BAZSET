project_open ap_core
create_timing_netlist -model slow
read_sdc
update_timing_netlist
report_path -from [get_ports {dram_dq[*]}] -npaths 40 -file in.rpt
report_path -to [get_ports {dram_*}] -npaths 60 -file out.rpt
project_close
