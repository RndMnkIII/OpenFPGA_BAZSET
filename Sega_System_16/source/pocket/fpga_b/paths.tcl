project_open ap_core
create_timing_netlist -model slow
read_sdc
set_operating_conditions 8_slow_1100mv_0c
update_timing_netlist
report_timing -setup -npaths 30 -detail summary -file worst.rpt
project_close
