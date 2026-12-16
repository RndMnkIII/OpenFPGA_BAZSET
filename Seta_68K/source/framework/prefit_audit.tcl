project_open ap_core -revision ap_core
create_timing_netlist -post_map
read_sdc
update_timing_netlist
report_clocks -file ../tests/prefit_clocks.rpt
report_clock_transfers -file ../tests/prefit_clock_transfers.rpt
report_ucp -file ../tests/prefit_unconstrained.rpt
report_timing -setup -npaths 20 -file ../tests/prefit_setup.rpt
report_timing -hold -npaths 20 -file ../tests/prefit_hold.rpt
project_close
