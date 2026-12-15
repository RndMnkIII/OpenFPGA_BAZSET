# Initial integration constraints. PLL-related sys/video outputs remain timed.
set_clock_groups -asynchronous -group [get_clocks bridge_spiclk] -group [get_clocks clk_74a] -group [get_clocks clk_74b]
derive_clock_uncertainty
# First-stage synchronizer controls only. Mailbox held data must settle before capture.
set_false_path -to [get_registers {*|req_sync[0]}]
set_false_path -to [get_registers {*|ack_sync[0]}]
set_false_path -to [get_registers {*|permit_c1}]
set_false_path -to [get_registers {*|active_b1}]
set_max_delay -from [get_registers {*|held[*]}] -to [get_registers {*|dst_data[*]}] 20.0
set_min_delay -from [get_registers {*|held[*]}] -to [get_registers {*|dst_data[*]}] -5.0

# Only the asynchronous input stage of the new status synchronizers is excluded.
set_false_path -from [get_registers {*|permit_c2}] -to [get_registers {*|debug_active_sync[0]}]
set_false_path -from [get_registers {*|core_valid}] -to [get_registers {*|debug_valid_sync[0]}]
# Host lock asserts reset asynchronously; release is synchronized locally.
set_false_path -from [get_registers {*|host_lock[1]}] -to [get_registers {*|core_reset_sync[*]}]
