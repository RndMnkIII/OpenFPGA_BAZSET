# Read-only fitted SRAM pin audit, no production SDC writes, external clock not invented.
project_open ap_core -revision ap_core
create_timing_netlist
create_clock -name clk_74a -period 13.468 [get_ports clk_74a]
create_clock -name clk_74b -period 13.468 [get_ports clk_74b]
create_clock -name bridge_spiclk -period 13.468 [get_ports bridge_spiclk]
derive_pll_clocks
derive_clock_uncertainty
source cdc_trial.sdc
source p029_physical_memory_trial.sdc
# Exact endpoint selectors/width verified by physical trial. Diagnostic min bounds
# generate paths for minimum propagation inspection. No virtual clock or false path.
set_min_delay -from $seta_phys_sram_regs -to $seta_phys_sram_out 0.0
set_min_delay -from $seta_phys_sram_dq -to $seta_phys_sram_r 0.0
update_timing_netlist
puts "OP_API [info commands *operating*]"
puts "OPCONDS [get_available_operating_conditions]"
proc sram_dump {suffix} {
 global seta_phys_sram_regs seta_phys_sram_out seta_phys_sram_dq seta_phys_sram_r
 report_timing -setup -from $seta_phys_sram_regs -to $seta_phys_sram_out -npaths 300 -nworst 10 -detail full_path -file ../tests/sram_raw_${suffix}_out_setup.rpt
 report_timing -hold -from $seta_phys_sram_regs -to $seta_phys_sram_out -npaths 300 -nworst 10 -detail full_path -file ../tests/sram_raw_${suffix}_out_hold.rpt
 report_timing -setup -from $seta_phys_sram_dq -to $seta_phys_sram_r -npaths 64 -nworst 4 -detail full_path -file ../tests/sram_raw_${suffix}_in_setup.rpt
 report_timing -hold -from $seta_phys_sram_dq -to $seta_phys_sram_r -npaths 64 -nworst 4 -detail full_path -file ../tests/sram_raw_${suffix}_in_hold.rpt
}
foreach corner [get_available_operating_conditions] {
 set_operating_conditions $corner
 update_timing_netlist
 sram_dump $corner
}
project_close

