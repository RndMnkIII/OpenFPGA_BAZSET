project_open ap_core -revision ap_core
create_timing_netlist
read_sdc
update_timing_netlist
report_clocks -file ../tests/postfit_clocks.rpt
puts "GRAY_SKEW_RESULT [report_max_skew -npaths 12 -detail path_only -file ../tests/postfit_skew.rpt]"
report_ucp -file ../tests/postfit_unconstrained.rpt
report_timing -setup -npaths 20 -file ../tests/postfit_setup.rpt
report_timing -hold -npaths 20 -file ../tests/postfit_hold.rpt
report_timing -from [get_ports {dram_dq[*]}] -setup -npaths 16 -file ../tests/postfit_dram_in_setup.rpt
report_timing -from [get_ports {dram_dq[*]}] -hold -npaths 16 -file ../tests/postfit_dram_in_hold.rpt
report_timing -to [get_ports {dram_dq[*] dram_a[*] dram_ba[*] dram_dqm[*] dram_we_n dram_ras_n dram_cas_n dram_cke}] -setup -npaths 40 -file ../tests/postfit_dram_out_setup.rpt
report_timing -to [get_ports {dram_dq[*] dram_a[*] dram_ba[*] dram_dqm[*] dram_we_n dram_ras_n dram_cas_n dram_cke}] -hold -npaths 40 -file ../tests/postfit_dram_out_hold.rpt
project_close
