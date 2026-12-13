# Candidate only: do not load into active build until seed-2 completes.
# Pocket P001: 48 MHz sys, pxl2_cen every 4 clocks, RGB toggles every enable.
# Clock q is delayed two sys rising edges (counter 3 -> pxl_90 even 2).
# Audio bit clock is PLL mclk /4. Preserve actual timing; no false paths.
set drp_game [get_nets {u_clocks|u_pll_game|altpll_component|auto_generated|wire_generic_pll1_outclk}]
set drp_audio [get_pins {u_frame|u_base|audio|u_pll|pll_audio_inst|altera_pll_i|general[0].gpll~PLL_OUTPUT_COUNTER|divclk}]
set drp_rgb [get_registers {jtframe_pocket:u_frame|jtframe_pocket_base:u_base|jtframe_pocket_video:u_video|pck_rgb_clk}]
set drp_rgbq [get_registers {jtframe_pocket:u_frame|jtframe_pocket_base:u_base|jtframe_pocket_video:u_video|pck_rgb_clkq}]
set drp_sclk [get_registers {jtframe_pocket:u_frame|jtframe_pocket_base:u_base|jtframe_pocket_audio:audio|aud_mclk_divider[1]}]
foreach name {drp_game drp_audio drp_rgb drp_rgbq drp_sclk} {
    if {[get_collection_size [set $name]] != 1} {error "Diamond Run clock object missing or ambiguous: $name"}
}
create_generated_clock -name drp_rgb -source $drp_game -edges {1 9 17} $drp_rgb
create_generated_clock -name drp_rgbq -source $drp_game -edges {5 13 21} $drp_rgbq
create_generated_clock -name drp_i2s_sclk -source $drp_audio -divide_by 4 $drp_sclk
derive_clock_uncertainty

# Audio uses independent fractional PLL and existing 3-stage synchronizer s5.
# Fitter implemented s5 as altshift_taps; constrain only asynchronous ingress,
# not the subsequent shift stages or serial output registers.
set drp_audio_src [get_keepers {*|jtframe_rcmix:u_rcmix|mixed[*]}]
set drp_audio_ingress [get_keepers {*|jtframe_pocket_audio:audio|synch_3:s5|*|ram_block*~porta_datain_reg*}]
if {[get_collection_size $drp_audio_src] != 16 || [get_collection_size $drp_audio_ingress] != 16} {error "Diamond Run audio CDC ingress did not resolve exactly 16 mono bits"}
set_false_path -from $drp_audio_src -to $drp_audio_ingress

# Native 6809 E state captures only every 32 system clocks; conservative 2-cycle setup / 1-cycle hold adjustment.
# See verification/CPU_E_TIMING_CLOSURE.md for actual ROM and fitted-netlist evidence.
# Only proven E-phase CPU data registers; no reset, CE, Q, RAM or external paths.
set drp_cpu_src [get_registers {*|diamrun_cpu_frontend:u_native_6809|mc6809i:cpu|Inst1[*]* *|diamrun_cpu_frontend:u_native_6809|mc6809i:cpu|tmp[*]* *|diamrun_cpu_frontend:u_native_6809|mc6809i:cpu|pc[*]* *|diamrun_cpu_frontend:u_native_6809|mc6809i:cpu|InstPage2* *|diamrun_cpu_frontend:u_native_6809|mc6809i:cpu|InstPage3* *|diamrun_cpu_frontend:u_native_6809|mc6809i:cpu|s[*]* *|diamrun_cpu_frontend:u_native_6809|mc6809i:cpu|CpuState.* *|diamrun_cpu_frontend:u_native_6809|mc6809i:cpu|u[*]* *|diamrun_cpu_frontend:u_native_6809|mc6809i:cpu|addr[*]*}]
set drp_cpu_dst [get_registers {*|diamrun_cpu_frontend:u_native_6809|mc6809i:cpu|cc[*]*}]
foreach coll {drp_cpu_src drp_cpu_dst} {
    if {[get_collection_size [set $coll]] == 0} {error "CPU E path endpoint collection empty: $coll"}
    foreach_in_collection node [set $coll] {
        set nm [get_node_info -name $node]
        if {![regexp {\|((Inst1|tmp|pc|cc|s|u|addr)\[[0-9]+\]|InstPage[23]|CpuState\.CPUSTATE_[A-Za-z0-9_]+)(~DUPLICATE.*)?$} $nm]} {error "Unexpected CPU E path endpoint $nm"}
        puts "DRP_E_ENDPOINT $coll $nm"
    }
}
set_multicycle_path -setup -end -from $drp_cpu_src -to $drp_cpu_dst 2
set_multicycle_path -hold -end -from $drp_cpu_src -to $drp_cpu_dst 1




