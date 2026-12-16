project_open ap_core -revision ap_core
create_timing_netlist -post_map
read_sdc
source cdc_trial.sdc
update_timing_netlist
report_timing -setup -npaths 20 -file ../tests/cdc_trial_setup.rpt
report_timing -hold -npaths 20 -file ../tests/cdc_trial_hold.rpt
report_ucp -file ../tests/cdc_trial_unconstrained.rpt
project_close
