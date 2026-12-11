# BAZSET common Analogizer layer - clock-domain crossing constraints.
# Loaded through analogizer.qip after the APF/core constraints.
#
# BAZSET cores time clk_74a and the game PLL outputs as related clocks, so
# only the Analogizer synchronizer first stages and one quasi-static
# configuration read-back are cut here. Everything else remains timed.
# The synchronizers are bazset_sync instances (bazset_analogizer.sv), which keep
# their stages as plain registers; see the note there on altshift_taps.

set ana_sync1 [get_registers -nowarn {*|bazset_analogizer:*|bazset_sync:*|stage_1*}]
set ana_cfg1  [get_registers -nowarn {*|bazset_analogizer:*|openFPGA_Pocket_Analogizer:analogizer|bazset_sync:analogizer_sync|stage_1*}]
set ana_cfgo  [get_registers -nowarn {*|bazset_analogizer:*|openFPGA_Pocket_Analogizer:analogizer|bazset_sync:analogizer_sync|o*}]
set ana_rd    [get_registers -nowarn {*|bazset_analogizer:*|openFPGA_Pocket_Analogizer:analogizer|analogizer_bridge_rd_data*}]

puts "BAZSET Analogizer CDC: wrapper sync=[get_collection_size $ana_sync1] cfg sync=[get_collection_size $ana_cfg1] cfg readback=[get_collection_size $ana_cfgo]->[get_collection_size $ana_rd]"

if {[get_collection_size $ana_sync1] > 0} { set_false_path -to $ana_sync1 }
if {[get_collection_size $ana_cfg1]  > 0} { set_false_path -to $ana_cfg1 }
if {[get_collection_size $ana_cfgo] > 0 && [get_collection_size $ana_rd] > 0} {
    set_false_path -from $ana_cfgo -to $ana_rd
}
