project_open ap_core -revision ap_core
create_timing_netlist -post_map
read_sdc
source p022_physical_memory_trial.sdc
update_timing_netlist
report_clocks -file ../tests/physical_trial_clocks.rpt
puts "GRAY_SKEW_RESULT [report_max_skew -npaths 12 -detail path_only -file ../tests/physical_trial_skew.rpt]"
report_ucp -file ../tests/physical_trial_unconstrained.rpt
report_timing -setup -npaths 20 -file ../tests/physical_trial_setup.rpt
report_timing -hold -npaths 20 -file ../tests/physical_trial_hold.rpt
project_close
