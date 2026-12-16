# P008 provisional post-fit-qualified endpoint scopes; not timing signoff.
source core/candidate_cop_ce.sdc
source core/candidate_tv80_ce.sdc
source core/candidate_cdc_bundles_v2.sdc
set source_name {ic|clocks|candidate|game_pll|general[1].gpll~PLL_OUTPUT_COUNTER|divclk}
set fwd_clk [get_clocks $source_name]
if {[get_collection_size $fwd_clk] != 1} {error "missing forwarded PLL clock"}
set clock_src [get_clock_info -targets $fwd_clk]
set clock_pin [get_ports {dram_clk}]
set dq_in [get_ports {dram_dq[*]}]
set dram_out [get_ports {dram_a[*] dram_ba[*] dram_dq[*] dram_dqm[*] dram_ras_n dram_cas_n dram_we_n dram_cke}]
puts "SDRAM endpoints source=[get_collection_size $clock_src] clock=[get_collection_size $clock_pin] input=[get_collection_size $dq_in] output=[get_collection_size $dram_out]"
if {[get_collection_size $clock_src] != 1 || [get_collection_size $clock_pin] != 1 || [get_collection_size $dq_in] != 16 || [get_collection_size $dram_out] != 37} {error "Missing physical SDRAM timing endpoints"}
create_generated_clock -name zt_sdram_pin -source $clock_src -divide_by 1 $clock_pin
set_input_delay -clock zt_sdram_pin -max 6.25 $dq_in
set_input_delay -clock zt_sdram_pin -min 1.75 $dq_in
set_output_delay -clock zt_sdram_pin -max 2.75 $dram_out
set_output_delay -clock zt_sdram_pin -min -1.75 $dram_out
source core/p010b_exact_cdc.sdc
source core/p010c_io_and_status.sdc
source core/p010d_host_cdc.sdc
source core/p010e_request_first_stage.sdc
source core/p010e_apf_first_stage.sdc
source core/p010e_audio_serial_clr.sdc
source core/p011d_fault_cdc.sdc
source core/p011_capture_edge.sdc
source core/p011y_exact_recovery_clr.sdc
derive_clock_uncertainty
