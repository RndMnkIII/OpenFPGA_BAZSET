# P001 ISOLATED PRELIMINARY CONSTRAINED FIT CANDIDATE - NOT HARDWARE/TIMING SIGNOFF.
# Replace ONLY the isolated fitter copy of core/core_constraints.sdc, never map-only baseline.
# APF source defines exact clk74 and SPI and derives PLL clocks. Fresh phase PLL and noninverting DDIO SDRAM forwarding.
# Receiver and board flight timing assumptions are conservative stress envelopes, not measured.
# Actual root-run post-map read_sdc, zero bad matches, all four fitted corners required.
# 199 fresh reviewed exact protocol SDC max/min0 + Gray skew, remaining reset paths timed.
derive_clock_uncertainty
# P001 PRELIMINARY IO STRESS MODEL - FIT CANDIDATE, NOT SIGNOFF.
# IO-only diagnostic subset: no CDC bounds activated; not signoff.
# Base APF and generated PLL clocks are read before these constraints. No timing closure claim; PCB flight/receiver timing are not measured.
# Every exact endpoint must exist and be connected; failures stop audit, never skip.
# Base/generated PLL clocks and uncertainties already derived in actual project SDC.
# P001 SOURCE-ONLY physical I/O constraint procedure, not executed pre-map.
# Call exactly once AFTER derive_pll_clocks with exact mapped PLL output node
# collections (pins or nets), confirmed board/component timing and trace bounds.
# No blanket multicycle or asynchronous cuts. Missing/ambiguous objects fatal.
proc p001_one {collection label} {
    if {[get_collection_size $collection] != 1} {error "P001 expected exactly one $label"}
    return $collection
}
proc p001_ports {pattern expected} {
    set ports [get_ports $pattern]
    if {[get_collection_size $ports] != $expected} {error "P001 unexpected port collection size: $pattern"}
    return $ports
}
# Board outputs: delta = data-lane flight time - forwarded-clock flight time.
# Board inputs: roundtrip = FPGA-clock-pad->SDRAM + SDRAM-DQ->FPGA-data-pad.
# Alliance Pocket AS4C32M16MSA-6BIN Rev1.0 Dec2017 p16, CL2: setup 2.0 ns,
# hold 1.0 ns, DQ min 2.5 ns (tOH), max 6.0 ns (tAC). These are chip,
# NOT trace bounds. Require actual trace terms explicitly; no zero-skew default.
# Reference: https://www.alliancememory.com/wp-content/uploads/20180115_AllianceMemory_512M_LPSDRAM_AS4C32M16MSA-6BINTR_rev1.0_Dec2017.pdf
proc p001_sdram_io {mapped_memclk ods odh idqmin idqmax delta_min delta_max rt_min rt_max} {
    set src [p001_one $mapped_memclk "40MHz phase-shifted SDRAM forwarded PLL output source"]
    if {$ods <= 0 || $odh <= 0 || $idqmin < 0 || $idqmax < $idqmin ||
        $delta_max < $delta_min || $rt_min < 0 || $rt_max < $rt_min} {
        error "P001 invalid SDRAM component/trace bounds"
    }
    set forward [p001_ports {dram_clk} 1]
    set dq [p001_ports {dram_dq[*]} 16]
    set driven [p001_ports {dram_a[*] dram_ba[*] dram_cke dram_dqm[*] dram_dq[*] dram_ras_n dram_cas_n dram_we_n} 37]
    # New P001 phase PLL -> noninverting constant-input DDIO -> dram_clk. 1:1 rising edges; phase inherited, not applied twice.
    create_generated_clock -name dram_clk -source $src -divide_by 1 $forward
    set clk [p001_one [get_clocks {dram_clk}] "SDRAM forwarded clock"]
    set_output_delay -clock $clk -max [expr {$ods+$delta_max}] $driven
    set_output_delay -clock $clk -min [expr {-$odh+$delta_min}] -add_delay $driven
    set_input_delay -clock $clk -min [expr {$idqmin+$rt_min}] $dq
    set_input_delay -clock $clk -max [expr {$idqmax+$rt_max}] -add_delay $dq
    # Same-edge output hold and following-edge setup by default. No donor
    # -hold 2 transfer: that hides single-cycle output/DQ turnaround checks.
}
# APF scaler uses unshifted 40 MHz DDR launch and quarter-cycle shifted
# forwarded DDR clock. Capture setup/hold must cover BOTH clock edges.
# Supply actual receiver timing and data-clock external flight-time bounds.
proc p001_scaler_io {mapped_vid90 setup hold delta_min delta_max} {
    set src [p001_one $mapped_vid90 "40MHz +90deg PLL output source"]
    if {$setup < 0 || $hold < 0 || $delta_max < $delta_min} {
        error "P001 invalid scaler timing bounds"
    }
    set forward [p001_ports {scal_clk} 1]
    set driven [p001_ports {scal_vid[*] scal_vs scal_hs scal_de scal_skip} 16]
    create_generated_clock -name scal_clk -source $src -divide_by 1 $forward
    set clk [p001_one [get_clocks {scal_clk}] "scaler forwarded clock"]
    set hi [expr {$setup+$delta_max}]
    set lo [expr {-$hold+$delta_min}]
    set_output_delay -clock $clk -max $hi $driven
    set_output_delay -clock $clk -min $lo -add_delay $driven
    set_output_delay -clock $clk -clock_fall -max $hi -add_delay $driven
    set_output_delay -clock $clk -clock_fall -min $lo -add_delay $driven
}
# Audio: scal_audmclk is the direct 12.288MHz PLL output.
# scal_audlrck and scal_auddac launch on that clock with internal BCLK /4
# (BCLK not exported by APF). Receiving edge/codec decimation timing needs
# documented platform spec. Only define forwarded clock, no guessed I/O delays.
proc p001_audio_forward_clock {mapped_audio} {
    set src [p001_one $mapped_audio "12.288MHz audio PLL output source"]
    create_generated_clock -name scal_audmclk -source $src -divide_by 1 [p001_ports {scal_audmclk} 1]
}
# Stage-only: intentionally no calls here. Obtain exact mapped source node and
# validate clock waveform and external board data, then call from reviewed SDC.


proc p001_exact_pin {name} {
    set coll [p001_one [get_pins -no_duplicates -nowarn [list $name]] "mapped pin $name"]
    foreach_in_collection n $coll {
        if {[get_node_info -name $n] ne $name} {error "P001 wrong mapped pin $name"}
    }
    return $coll
}
proc p001_other_exact_register {name} {
    set coll [p001_one [get_registers -no_duplicates -nowarn [list $name]] "mapped register $name"]
    foreach_in_collection n $coll {
        if {[get_node_info -name $n] ne $name} {error "P001 wrong mapped register $name"}
    }
    return $coll
}
# Verify the returned port names as well as counts. Bus wildcards match only
# explicit numerical bit names of the selected interface, no extra ports.
proc p001_ports {patterns expected} {
    set coll [get_ports $patterns]
    if {[get_collection_size $coll] != $expected} {error "P001 unexpected port collection size: $patterns"}
    set unique {}
    foreach_in_collection n $coll {
        set name [get_node_info -name $n]
        if {[lsearch -exact $unique $name] >= 0} {error "P001 duplicate port $name"}
        lappend unique $name
        set found 0
        foreach pattern $patterns {
            if {$name eq $pattern} {set found 1; break}
            if {[string range $pattern end-2 end] eq {[*]}} {
                set prefix [string range $pattern 0 end-3]
                if {[string first "${prefix}\[" $name] == 0 && [regexp {\[[0-9]+\]$} $name]} {
                    set found 1
                    break
                }
            }
        }
        if {!$found} {error "P001 unexpected port $name in $patterns"}
    }
    return $coll
}
# PRELIMINARY PLACE/ROUTE STRESS MODEL ONLY. No physical signoff claim.
# Source AFTER derive_pll_clocks and physical_io_constraints.sdc.draft.
# Values below are design stress envelopes, not published receiver or PCB specs.
# See docs/P001_OTHER_IO_PRELIMINARY_20261211.md for what is not modeled.
# No automatic invocation and no production changes.
proc p001_other_io_stress {} {
    # Published source-synchronous DDR; reserve +/-3ns combined hypothetical
    # receiver + trace window. Actual external budget is unknown.
    set vsrc [p001_exact_pin {ic|clocks|main_pll|general[1].gpll~PLL_OUTPUT_COUNTER|divclk}]
    p001_scaler_io $vsrc 2.0 2.0 -1.0 1.0
    # Audio official I2S SCLK regenerated in System FPGA, not a pin.
    # Use MCLK falling-edge proxy, more restrictive than normal 2 MCLK
    # launch-to-SCLK-rise spacing; NOT actual receiver min/max timing.
    set asrc [p001_exact_pin {ic|clocks|audio_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk}]
    p001_audio_forward_clock $asrc
    set aud [p001_ports {scal_auddac scal_audlrck} 2]
    set ac [p001_one [get_clocks {scal_audmclk}] "audio forwarded clock"]
    set_output_delay -clock $ac -clock_fall -max 3.0 $aud
    set_output_delay -clock $ac -clock_fall -min -3.0 -add_delay $aud
    # SPI incoming mode: sampled on rise. For first fit only, assume host
    # launches on falling 74.25MHz clock with combined 0.5..3ns delay.
    # This is not proven host timing. No clock group/cut to bridge_spiclk.
    set spi [p001_one [get_clocks bridge_spiclk] "external SPI input clock"]
    set rx [p001_ports {bridge_spimosi bridge_spimiso} 2]
    set_input_delay -clock $spi -clock_fall -min 0.5 $rx
    set_input_delay -clock $spi -clock_fall -max 3.0 -add_delay $rx
    # Return mode: clock and data/OE emitted by host-clock FSM.
    # Return clock 37.125 MHz, but phase can start on either host cycle.
    # Bound FPGA-only path to each pad as placement proxy, not receiver STA.
    # Return data changes with falling bridge clock; next host edge (13.468 ns)
    # launches the rising sample clock. Dedicated output registers include clock
    # network latency in TimeQuest absolute arrival (8.470 ns fitted worst).
    # Exact FPGA-only 0..10 ns paths (all data, clock and output enables) bound
    # worst cross-path differential to 10 ns, preserving >=3.468 ns at FPGA pins
    # assuming all exact bounds pass. PCB/host input aperture still unverified.
    foreach {reg port} {
        {io_bridge_peripheral:ibs|phy_spiclk~en} bridge_spiclk
        {io_bridge_peripheral:ibs|phy_spiclk~reg0} bridge_spiclk
        {io_bridge_peripheral:ibs|phy_spimiso~en} bridge_spimiso
        {io_bridge_peripheral:ibs|phy_spimiso~reg0} bridge_spimiso
        {io_bridge_peripheral:ibs|phy_spimosi~en} bridge_spimosi
        {io_bridge_peripheral:ibs|phy_spimosi~reg0} bridge_spimosi
    } {
        set rr [p001_other_exact_register $reg]
        set pp [p001_ports $port 1]
        set_max_delay -from $rr -to $pp 10.0
        set_min_delay -from $rr -to $pp 0.0
    }
    # PAD input truly asynchronous; pulse protocol instead of periodic clock.
    # Bound only pad -> first synchronizer route and output data/OE.
    # No false path on any other chain stage, no invented input hold.
    set pad [p001_ports bridge_1wire 1]
    set pre [p001_other_exact_register {io_pad_controller_p001_candidate:ipm|synch_3:s01|stage_1[0]}]
    set_max_delay -from $pad -to $pre 8.0
    foreach reg {{io_pad_controller_p001_candidate:ipm|pad_drive} {io_pad_controller_p001_candidate:ipm|pad_drive~en}} {
        set rr [p001_other_exact_register $reg]
        # PAD data pulses change at 20-cycle minimum spacing (~269.36 ns);
        # dedicated pad OE measured 8.156 ns worst including clock latency.
        # Keep the independent pad input 8 ns bound unchanged.
        set_max_delay -from $rr -to $pad 10.0
        set_min_delay -from $rr -to $pad 0.0
    }
    # SS asynchronous assertion/reset into SPI receive and synchronization
    # into clk_74a. No speculative setup/hold/false path on SS. Leave
    # recovery/removal and controller min SS to CLK timing unclosed.
}

# PROVISIONAL only: source physical_io_constraints.sdc.draft after derive_pll_clocks.
# Exact source and actual graph trace verified by fresh V10 map; not old aligned data-memory PLL.
# A pessimistic 8 ps/mm FR4 flight assumption (250mm per signal <=2ns).
# PCB lengths/stackup remain unverified: cannot be described as timing signoff.
# Thus data-clock delta [-2,+2]ns; clock-out+DQ-return [0,4]ns.
# Exact fit constraints: output max +4ns/min -3ns; input max 10ns/min 2.5ns.
# Fresh V10 mapped phase proof and exact runtime guard. Require one matching clock,
# actual source pin target and same 40MHz +6.8ns rise. Generated clock inherits phase.
set p001_ddio_phase_pin_name {ic|clocks|main_pll|general[2].gpll~PLL_OUTPUT_COUNTER|divclk}
set p001_ddio_phase_clk_name {ic|clocks|main_pll|general[2].gpll~PLL_OUTPUT_COUNTER|divclk}
set p001_ddio_phase_pin [p001_exact_pin $p001_ddio_phase_pin_name]
set p001_ddio_phase_clock [p001_one [get_clocks [list $p001_ddio_phase_clk_name]] "SDRAM phase clock"]
foreach_in_collection ck $p001_ddio_phase_clock {
    if {[get_clock_info -name $ck] ne $p001_ddio_phase_clk_name} {error "Wrong SDRAM phase clock"}
    set pp [get_clock_info -period $ck]
    set ww [get_clock_info -waveform $ck]
    if {abs($pp-24.994)>0.03 || [llength $ww]!=2 ||
        abs(fmod([lindex $ww 0]+$pp,$pp)-6.798)>0.03} {error "SDRAM forwarded PLL phase/period changed"}
    set ct [p001_one [get_clock_info -targets $ck] "SDRAM phase target"]
    foreach_in_collection n $ct {
        if {[get_node_info -name $n] ne $p001_ddio_phase_pin_name} {error "Unexpected SDRAM phase target"}
    }
}
p001_sdram_io $p001_ddio_phase_pin 2.0 1.0 2.5 6.0 -2.0 2.0 0.0 4.0
puts "P001_DDIO_SDRAM_PHASE_IO exact mapped source and phase checked"

p001_other_io_stress


# Fresh V10 common 40MHz registered status/DDIO frozen map, exact protocol CDC candidate only.
# MAX12/20 and MIN0.000; no clock-group/false-path/recovery removal exemption.
# Generated from fresh explicitly supplied V10 discovery; verify exact families after fit.
# P001 protocol-bounded CDC exact mapped family helper, after structural reset hardening.
# Quartus get_registers default expands compiler-created duplicates from the exact
# original filter; NO broad hierarchy/clock wildcard. Every matched alias comes from
# the tool's acknowledged duplicate family. Inspect ALL actual data and async fanins.
# 0ns min replaces unrealistic nominal cross-clock edge not a guessed negative waiver.
# Verify actual clock latency/uncertainty/min reports with post-map/postfit STA.
proc p001_exact_family {name} {
    set primary [get_registers -no_duplicates -nowarn [list $name]]
    if {[get_collection_size $primary]!=1} {error "Missing/ambiguous CDC primary: $name"}
    foreach_in_collection n $primary {if {[get_node_info -name $n] ne $name} {error "Wrong CDC primary: $name"}}
    set family [get_registers -nowarn [list $name]]
    if {[get_collection_size $family]<1} {error "Empty CDC family: $name"}
    set seen 0
    set names {}
    foreach_in_collection n $family {
        set actual [get_node_info -name $n]
        if {$actual eq $name} {set seen 1}
        if {[lsearch -exact $names $actual]>=0} {error "Duplicate CDC collection object: $actual"}
        if {$actual ne $name && ![string equal -length [string length "${name}~DUPLICATE"] $actual "${name}~DUPLICATE"]} {
            error "Unexpected CDC duplicate alias of $name: $actual"
        }
        lappend names $actual
    }
    if {!$seen} {error "Missing original CDC member: $name"}
    return [list $family $names]
}
proc p001_exact_cdc_pair {src dst max_ns} {
    lassign [p001_exact_family $src] ss src_names
    lassign [p001_exact_family $dst] dd dst_names
    set connected {}
    # Canonical destination queries are exact. For a fitter-created destination
    # alias query by exact physical name; never hide duplicates using -no_duplicates.
    foreach dn $dst_names {
        set before [llength $connected]
        if {$dn eq $dst} {set dc [get_registers -no_duplicates -nowarn [list $dn]]} else {set dc [get_registers -nowarn [list $dn]]}
        if {[get_collection_size $dc]!=1} {error "Ambiguous physical target $dn"}
        foreach_in_collection n $dc {if {[get_node_info -name $n] ne $dn} {error "Wrong physical target $dn"}}
        foreach_in_collection n [get_fanins -asynch $dc] {
            set an [get_node_info -name $n]
            if {[lsearch -exact $src_names $an]>=0} {error "CDC family ALSO reaches async reset: $an -> $dn; review reset removal/recovery separately"}
        }
        foreach_in_collection n [get_fanins -synch $dc] {
            set sn [get_node_info -name $n]
            if {[lsearch -exact $src_names $sn]>=0} {lappend connected [list $sn $dn]}
        }
        if {[llength $connected]==$before} {error "CDC physical destination has no actual family data path: $src -> $dn"}
    }
    if {![llength $connected]} {error "CDC family has no actual data path: $src -> $dst"}
    # Whole exact family collections include only the named original and its
    # tool-created physical copies; all physically connected pairs were just
    # inspected. No async arc from the source family to the sink family allowed.
    set_max_delay -from $ss -to $dd $max_ns
    set_min_delay -from $ss -to $dd 0.000
    puts "P001_CDC_PROTOCOL $max_ns 0.000 $src -> $dst connected=$connected"
}

proc p001_mem40_common_protocol_cdc {} {
    # AUDIO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|held_data[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|dst_right[0]} 20.0
    # AUDIO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|held_data[10]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|dst_right[10]} 20.0
    # AUDIO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|held_data[11]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|dst_right[11]} 20.0
    # AUDIO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|held_data[12]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|dst_right[12]} 20.0
    # AUDIO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|held_data[13]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|dst_right[13]} 20.0
    # AUDIO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|held_data[14]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|dst_right[14]} 20.0
    # AUDIO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|held_data[15]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|dst_right[15]} 20.0
    # AUDIO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|held_data[16]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|dst_left[0]} 20.0
    # AUDIO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|held_data[17]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|dst_left[1]} 20.0
    # AUDIO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|held_data[18]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|dst_left[2]} 20.0
    # AUDIO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|held_data[19]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|dst_left[3]} 20.0
    # AUDIO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|held_data[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|dst_right[1]} 20.0
    # AUDIO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|held_data[20]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|dst_left[4]} 20.0
    # AUDIO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|held_data[21]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|dst_left[5]} 20.0
    # AUDIO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|held_data[22]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|dst_left[6]} 20.0
    # AUDIO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|held_data[23]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|dst_left[7]} 20.0
    # AUDIO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|held_data[24]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|dst_left[8]} 20.0
    # AUDIO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|held_data[25]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|dst_left[9]} 20.0
    # AUDIO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|held_data[26]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|dst_left[10]} 20.0
    # AUDIO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|held_data[27]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|dst_left[11]} 20.0
    # AUDIO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|held_data[28]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|dst_left[12]} 20.0
    # AUDIO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|held_data[29]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|dst_left[13]} 20.0
    # AUDIO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|held_data[2]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|dst_right[2]} 20.0
    # AUDIO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|held_data[30]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|dst_left[14]} 20.0
    # AUDIO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|held_data[31]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|dst_left[15]} 20.0
    # AUDIO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|held_data[3]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|dst_right[3]} 20.0
    # AUDIO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|held_data[4]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|dst_right[4]} 20.0
    # AUDIO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|held_data[5]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|dst_right[5]} 20.0
    # AUDIO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|held_data[6]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|dst_right[6]} 20.0
    # AUDIO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|held_data[7]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|dst_right[7]} 20.0
    # AUDIO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|held_data[8]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|dst_right[8]} 20.0
    # AUDIO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|held_data[9]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|dst_right[9]} 20.0
    # AUDIO_TOGGLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|ack_toggle} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|ack_meta} 20.0
    # AUDIO_TOGGLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|req_toggle} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_stereo_mailbox:samples|req_meta} 20.0
    # CHEAT_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_stereo_mailbox:mask_mailbox|held_data[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_stereo_mailbox:mask_mailbox|dst_right[0]} 12.0
    # CHEAT_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_stereo_mailbox:mask_mailbox|held_data[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_stereo_mailbox:mask_mailbox|dst_right[1]} 12.0
    # CHEAT_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_stereo_mailbox:mask_mailbox|held_data[2]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_stereo_mailbox:mask_mailbox|dst_right[2]} 12.0
    # CHEAT_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_stereo_mailbox:mask_mailbox|held_data[3]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_stereo_mailbox:mask_mailbox|dst_right[3]} 12.0
    # CHEAT_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_stereo_mailbox:mask_mailbox|held_data[4]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_stereo_mailbox:mask_mailbox|dst_right[4]} 12.0
    # CHEAT_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_stereo_mailbox:mask_mailbox|held_data[5]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_stereo_mailbox:mask_mailbox|dst_right[5]} 12.0
    # CHEAT_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_stereo_mailbox:mask_mailbox|held_data[6]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_stereo_mailbox:mask_mailbox|dst_right[6]} 12.0
    # CHEAT_TOGGLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_stereo_mailbox:mask_mailbox|ack_toggle} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_stereo_mailbox:mask_mailbox|ack_meta} 12.0
    # CHEAT_TOGGLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_stereo_mailbox:mask_mailbox|req_toggle} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_stereo_mailbox:mask_mailbox|req_meta} 12.0
    # DAKKO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|held_data[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|dst_right[0]} 12.0
    # DAKKO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|held_data[10]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|dst_right[10]} 12.0
    # DAKKO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|held_data[11]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|dst_right[11]} 12.0
    # DAKKO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|held_data[12]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|dst_right[12]} 12.0
    # DAKKO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|held_data[13]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|dst_right[13]} 12.0
    # DAKKO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|held_data[14]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|dst_right[14]} 12.0
    # DAKKO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|held_data[15]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|dst_right[15]} 12.0
    # DAKKO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|held_data[16]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|dst_left[0]} 12.0
    # DAKKO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|held_data[17]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|dst_left[1]} 12.0
    # DAKKO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|held_data[18]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|dst_left[2]} 12.0
    # DAKKO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|held_data[19]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|dst_left[3]} 12.0
    # DAKKO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|held_data[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|dst_right[1]} 12.0
    # DAKKO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|held_data[20]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|dst_left[4]} 12.0
    # DAKKO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|held_data[21]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|dst_left[5]} 12.0
    # DAKKO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|held_data[22]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|dst_left[6]} 12.0
    # DAKKO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|held_data[23]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|dst_left[7]} 12.0
    # DAKKO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|held_data[24]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|dst_left[8]} 12.0
    # DAKKO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|held_data[25]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|dst_left[9]} 12.0
    # DAKKO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|held_data[26]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|dst_left[10]} 12.0
    # DAKKO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|held_data[27]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|dst_left[11]} 12.0
    # DAKKO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|held_data[28]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|dst_left[12]} 12.0
    # DAKKO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|held_data[29]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|dst_left[13]} 12.0
    # DAKKO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|held_data[2]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|dst_right[2]} 12.0
    # DAKKO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|held_data[30]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|dst_left[14]} 12.0
    # DAKKO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|held_data[31]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|dst_left[15]} 12.0
    # DAKKO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|held_data[3]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|dst_right[3]} 12.0
    # DAKKO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|held_data[4]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|dst_right[4]} 12.0
    # DAKKO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|held_data[5]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|dst_right[5]} 12.0
    # DAKKO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|held_data[6]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|dst_right[6]} 12.0
    # DAKKO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|held_data[7]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|dst_right[7]} 12.0
    # DAKKO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|held_data[8]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|dst_right[8]} 12.0
    # DAKKO_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|held_data[9]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|dst_right[9]} 12.0
    # DAKKO_TOGGLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|ack_toggle} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|ack_meta} 12.0
    # DAKKO_TOGGLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|req_toggle} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|req_meta} 12.0
    # DIP_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_stereo_mailbox:tx|held_data[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_stereo_mailbox:tx|dst_right[0]} 12.0
    # DIP_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_stereo_mailbox:tx|held_data[10]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_stereo_mailbox:tx|dst_right[10]} 12.0
    # DIP_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_stereo_mailbox:tx|held_data[11]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_stereo_mailbox:tx|dst_right[11]} 12.0
    # DIP_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_stereo_mailbox:tx|held_data[12]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_stereo_mailbox:tx|dst_right[12]} 12.0
    # DIP_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_stereo_mailbox:tx|held_data[13]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_stereo_mailbox:tx|dst_right[13]} 12.0
    # DIP_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_stereo_mailbox:tx|held_data[14]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_stereo_mailbox:tx|dst_right[14]} 12.0
    # DIP_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_stereo_mailbox:tx|held_data[15]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_stereo_mailbox:tx|dst_right[15]} 12.0
    # DIP_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_stereo_mailbox:tx|held_data[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_stereo_mailbox:tx|dst_right[1]} 12.0
    # DIP_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_stereo_mailbox:tx|held_data[2]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_stereo_mailbox:tx|dst_right[2]} 12.0
    # DIP_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_stereo_mailbox:tx|held_data[3]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_stereo_mailbox:tx|dst_right[3]} 12.0
    # DIP_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_stereo_mailbox:tx|held_data[4]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_stereo_mailbox:tx|dst_right[4]} 12.0
    # DIP_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_stereo_mailbox:tx|held_data[5]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_stereo_mailbox:tx|dst_right[5]} 12.0
    # DIP_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_stereo_mailbox:tx|held_data[6]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_stereo_mailbox:tx|dst_right[6]} 12.0
    # DIP_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_stereo_mailbox:tx|held_data[7]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_stereo_mailbox:tx|dst_right[7]} 12.0
    # DIP_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_stereo_mailbox:tx|held_data[8]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_stereo_mailbox:tx|dst_right[8]} 12.0
    # DIP_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_stereo_mailbox:tx|held_data[9]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_stereo_mailbox:tx|dst_right[9]} 12.0
    # DIP_DEFAULT_HEADER
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|sega_pocket_slot_router:route|staged_dip0[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|shadow[0]} 12.0
    # DIP_DEFAULT_HEADER
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|sega_pocket_slot_router:route|staged_dip0[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|shadow[1]} 12.0
    # DIP_DEFAULT_HEADER
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|sega_pocket_slot_router:route|staged_dip0[2]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|shadow[2]} 12.0
    # DIP_DEFAULT_HEADER
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|sega_pocket_slot_router:route|staged_dip0[3]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|shadow[3]} 12.0
    # DIP_DEFAULT_HEADER
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|sega_pocket_slot_router:route|staged_dip0[4]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|shadow[4]} 12.0
    # DIP_DEFAULT_HEADER
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|sega_pocket_slot_router:route|staged_dip0[5]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|shadow[5]} 12.0
    # DIP_DEFAULT_HEADER
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|sega_pocket_slot_router:route|staged_dip0[6]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|shadow[6]} 12.0
    # DIP_DEFAULT_HEADER
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|sega_pocket_slot_router:route|staged_dip0[7]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|shadow[7]} 12.0
    # DIP_DEFAULT_HEADER
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|sega_pocket_slot_router:route|staged_dip1[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|shadow[8]} 12.0
    # DIP_DEFAULT_HEADER
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|sega_pocket_slot_router:route|staged_dip1[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|shadow[9]} 12.0
    # DIP_DEFAULT_HEADER
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|sega_pocket_slot_router:route|staged_dip1[2]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|shadow[10]} 12.0
    # DIP_DEFAULT_HEADER
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|sega_pocket_slot_router:route|staged_dip1[3]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|shadow[11]} 12.0
    # DIP_DEFAULT_HEADER
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|sega_pocket_slot_router:route|staged_dip1[4]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|shadow[12]} 12.0
    # DIP_DEFAULT_HEADER
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|sega_pocket_slot_router:route|staged_dip1[5]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|shadow[13]} 12.0
    # DIP_DEFAULT_HEADER
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|sega_pocket_slot_router:route|staged_dip1[6]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|shadow[14]} 12.0
    # DIP_DEFAULT_HEADER
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|sega_pocket_slot_router:route|staged_dip1[7]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|shadow[15]} 12.0
    # DIP_TOGGLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_stereo_mailbox:tx|ack_toggle} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_stereo_mailbox:tx|ack_meta} 12.0
    # DIP_TOGGLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_stereo_mailbox:tx|req_toggle} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_stereo_mailbox:tx|req_meta} 12.0
    # FIFO_RG1
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg1[0]} 12.0
    # FIFO_RG1
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg[10]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg1[10]} 12.0
    # FIFO_RG1
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg1[1]} 12.0
    # FIFO_RG1
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg[2]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg1[2]} 12.0
    # FIFO_RG1
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg[3]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg1[3]} 12.0
    # FIFO_RG1
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg[4]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg1[4]} 12.0
    # FIFO_RG1
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg[5]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg1[5]} 12.0
    # FIFO_RG1
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg[6]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg1[6]} 12.0
    # FIFO_RG1
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg[7]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg1[7]} 12.0
    # FIFO_RG1
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg[8]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg1[8]} 12.0
    # FIFO_RG1
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg[9]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg1[9]} 12.0
    # FIFO_STATUS
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|host_fault} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|fault1} 12.0
    # FIFO_STATUS
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|hsuccess} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|done1} 12.0
    # FIFO_WG1
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg1[0]} 12.0
    # FIFO_WG1
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg1[1]} 12.0
    # FIFO_WG1
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg[2]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg1[2]} 12.0
    # FIFO_WG1
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg[3]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg1[3]} 12.0
    # FIFO_WG1
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg[4]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg1[4]} 12.0
    # FIFO_WG1
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg[5]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg1[5]} 12.0
    # FIFO_WG1
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg[6]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg1[6]} 12.0
    # FIFO_WG1
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg[7]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg1[7]} 12.0
    # FIFO_WG1
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg[8]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg1[8]} 12.0
    # FIFO_WG1
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg[9]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg1[9]} 12.0
    # FIFO_WG1
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wp[10]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg1[10]} 12.0
    # LOAD_RUN
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|run_source_h} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|run_pipe[0]} 12.0
    # PAD_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|held_data[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|dst_right[0]} 12.0
    # PAD_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|held_data[10]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|dst_right[10]} 12.0
    # PAD_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|held_data[11]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|dst_right[11]} 12.0
    # PAD_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|held_data[12]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|dst_right[12]} 12.0
    # PAD_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|held_data[14]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|dst_right[14]} 12.0
    # PAD_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|held_data[15]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|dst_right[15]} 12.0
    # PAD_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|held_data[16]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|dst_left[0]} 12.0
    # PAD_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|held_data[17]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|dst_left[1]} 12.0
    # PAD_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|held_data[18]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|dst_left[2]} 12.0
    # PAD_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|held_data[19]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|dst_left[3]} 12.0
    # PAD_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|held_data[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|dst_right[1]} 12.0
    # PAD_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|held_data[20]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|dst_left[4]} 12.0
    # PAD_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|held_data[23]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|dst_left[7]} 12.0
    # PAD_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|held_data[24]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|dst_left[8]} 12.0
    # PAD_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|held_data[25]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|dst_left[9]} 12.0
    # PAD_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|held_data[26]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|dst_left[10]} 12.0
    # PAD_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|held_data[28]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|dst_left[12]} 12.0
    # PAD_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|held_data[29]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|dst_left[13]} 12.0
    # PAD_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|held_data[2]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|dst_right[2]} 12.0
    # PAD_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|held_data[3]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|dst_right[3]} 12.0
    # PAD_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|held_data[4]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|dst_right[4]} 12.0
    # PAD_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|held_data[5]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|dst_right[5]} 12.0
    # PAD_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|held_data[6]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|dst_right[6]} 12.0
    # PAD_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|held_data[9]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|dst_right[9]} 12.0
    # PAD_TOGGLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|ack_toggle} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|ack_meta} 12.0
    # PAD_TOGGLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|req_toggle} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|req_meta} 12.0
    # SPI_RX_BUNDLE
    p001_exact_cdc_pair {io_bridge_peripheral:ibs|rx_byte[0]} {io_bridge_peripheral:ibs|rx_byte_1[0]} 12.0
    # SPI_RX_BUNDLE
    p001_exact_cdc_pair {io_bridge_peripheral:ibs|rx_byte[1]} {io_bridge_peripheral:ibs|rx_byte_1[1]} 12.0
    # SPI_RX_BUNDLE
    p001_exact_cdc_pair {io_bridge_peripheral:ibs|rx_byte[2]} {io_bridge_peripheral:ibs|rx_byte_1[2]} 12.0
    # SPI_RX_BUNDLE
    p001_exact_cdc_pair {io_bridge_peripheral:ibs|rx_byte[3]} {io_bridge_peripheral:ibs|rx_byte_1[3]} 12.0
    # SPI_RX_BUNDLE
    p001_exact_cdc_pair {io_bridge_peripheral:ibs|rx_byte[4]} {io_bridge_peripheral:ibs|rx_byte_1[4]} 12.0
    # SPI_RX_BUNDLE
    p001_exact_cdc_pair {io_bridge_peripheral:ibs|rx_byte[5]} {io_bridge_peripheral:ibs|rx_byte_1[5]} 12.0
    # SPI_RX_BUNDLE
    p001_exact_cdc_pair {io_bridge_peripheral:ibs|rx_byte[6]} {io_bridge_peripheral:ibs|rx_byte_1[6]} 12.0
    # SPI_RX_BUNDLE
    p001_exact_cdc_pair {io_bridge_peripheral:ibs|rx_byte[7]} {io_bridge_peripheral:ibs|rx_byte_1[7]} 12.0
    # SPI_RX_DONE
    p001_exact_cdc_pair {io_bridge_peripheral:ibs|rx_byte_done} {io_bridge_peripheral:ibs|synch_3:s03|stage_1[0]} 12.0
    # STATUS_BOARD
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|board_ready_status_s} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|board_h[0]} 12.0
    # STATUS_BOOT
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_graphics_memory_frontend:memory|boot_seen} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|boot_h[0]} 12.0
    # STATUS_LOADED
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|loaded_status_s} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|loaded_h[0]} 12.0
    # STATUS_READY
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:epoch_sys_reset|pipe[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|ready_h[0]} 12.0
    # STATUS_RUNNING
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|running_status_s} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|running_h[0]} 12.0
    # STATUS_STICKY_FAULT
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_load_admission:admission|protocol_fault} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|host_fault_s[0]} 12.0
    # STATUS_STICKY_FAULT
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|host_fault} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|host_fault_s[0]} 12.0
    # STATUS_STICKY_FAULT
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|supervisor_fault} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|host_fault_s[0]} 12.0
    # STATUS_STORE_FAULT
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|store_fault_status_s} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|store_fault_h[0]} 12.0
    # WATER_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_water_match_candidate:special_controls.water|pocket_stereo_mailbox:pads|held_data[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_water_match_candidate:special_controls.water|pocket_stereo_mailbox:pads|dst_right[0]} 12.0
    # WATER_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_water_match_candidate:special_controls.water|pocket_stereo_mailbox:pads|held_data[10]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_water_match_candidate:special_controls.water|pocket_stereo_mailbox:pads|dst_right[10]} 12.0
    # WATER_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_water_match_candidate:special_controls.water|pocket_stereo_mailbox:pads|held_data[11]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_water_match_candidate:special_controls.water|pocket_stereo_mailbox:pads|dst_right[11]} 12.0
    # WATER_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_water_match_candidate:special_controls.water|pocket_stereo_mailbox:pads|held_data[12]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_water_match_candidate:special_controls.water|pocket_stereo_mailbox:pads|dst_right[12]} 12.0
    # WATER_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_water_match_candidate:special_controls.water|pocket_stereo_mailbox:pads|held_data[13]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_water_match_candidate:special_controls.water|pocket_stereo_mailbox:pads|dst_right[13]} 12.0
    # WATER_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_water_match_candidate:special_controls.water|pocket_stereo_mailbox:pads|held_data[14]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_water_match_candidate:special_controls.water|pocket_stereo_mailbox:pads|dst_right[14]} 12.0
    # WATER_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_water_match_candidate:special_controls.water|pocket_stereo_mailbox:pads|held_data[15]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_water_match_candidate:special_controls.water|pocket_stereo_mailbox:pads|dst_right[15]} 12.0
    # WATER_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_water_match_candidate:special_controls.water|pocket_stereo_mailbox:pads|held_data[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_water_match_candidate:special_controls.water|pocket_stereo_mailbox:pads|dst_right[1]} 12.0
    # WATER_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_water_match_candidate:special_controls.water|pocket_stereo_mailbox:pads|held_data[21]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_water_match_candidate:special_controls.water|pocket_stereo_mailbox:pads|dst_left[5]} 12.0
    # WATER_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_water_match_candidate:special_controls.water|pocket_stereo_mailbox:pads|held_data[22]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_water_match_candidate:special_controls.water|pocket_stereo_mailbox:pads|dst_left[6]} 12.0
    # WATER_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_water_match_candidate:special_controls.water|pocket_stereo_mailbox:pads|held_data[23]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_water_match_candidate:special_controls.water|pocket_stereo_mailbox:pads|dst_left[7]} 12.0
    # WATER_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_water_match_candidate:special_controls.water|pocket_stereo_mailbox:pads|held_data[2]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_water_match_candidate:special_controls.water|pocket_stereo_mailbox:pads|dst_right[2]} 12.0
    # WATER_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_water_match_candidate:special_controls.water|pocket_stereo_mailbox:pads|held_data[3]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_water_match_candidate:special_controls.water|pocket_stereo_mailbox:pads|dst_right[3]} 12.0
    # WATER_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_water_match_candidate:special_controls.water|pocket_stereo_mailbox:pads|held_data[4]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_water_match_candidate:special_controls.water|pocket_stereo_mailbox:pads|dst_right[4]} 12.0
    # WATER_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_water_match_candidate:special_controls.water|pocket_stereo_mailbox:pads|held_data[5]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_water_match_candidate:special_controls.water|pocket_stereo_mailbox:pads|dst_right[5]} 12.0
    # WATER_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_water_match_candidate:special_controls.water|pocket_stereo_mailbox:pads|held_data[6]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_water_match_candidate:special_controls.water|pocket_stereo_mailbox:pads|dst_right[6]} 12.0
    # WATER_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_water_match_candidate:special_controls.water|pocket_stereo_mailbox:pads|held_data[7]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_water_match_candidate:special_controls.water|pocket_stereo_mailbox:pads|dst_right[7]} 12.0
    # WATER_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_water_match_candidate:special_controls.water|pocket_stereo_mailbox:pads|held_data[8]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_water_match_candidate:special_controls.water|pocket_stereo_mailbox:pads|dst_right[8]} 12.0
    # WATER_BUNDLE
    p001_exact_cdc_pair {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_water_match_candidate:special_controls.water|pocket_stereo_mailbox:pads|held_data[9]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_water_match_candidate:special_controls.water|pocket_stereo_mailbox:pads|dst_right[9]} 12.0
    # FIFO_WG1 exact primary groups; include compiler duplicate families after fit.
    set gs0 [get_registers -no_duplicates -nowarn [list {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg[2]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg[3]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg[4]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg[5]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg[6]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg[7]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg[8]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg[9]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wp[10]}]]
    set gd0 [get_registers -no_duplicates -nowarn [list {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg1[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg1[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg1[2]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg1[3]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg1[4]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg1[5]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg1[6]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg1[7]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg1[8]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg1[9]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg1[10]}]]
    if {[get_collection_size $gs0]!=11 || [get_collection_size $gd0]!=11} {error "Gray primary cardinality changed"}
    set gs [get_registers -nowarn [list {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg[2]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg[3]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg[4]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg[5]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg[6]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg[7]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg[8]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg[9]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wp[10]}]]
    set gd [get_registers -nowarn [list {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg1[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg1[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg1[2]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg1[3]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg1[4]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg1[5]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg1[6]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg1[7]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg1[8]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg1[9]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|wg1[10]}]]
    if {[get_collection_size $gs]<11 || [get_collection_size $gd]<11} {error "Gray alias cardinality changed"}
    set_max_skew -from $gs -to $gd 8.0
    # FIFO_RG1 exact primary groups; include compiler duplicate families after fit.
    set gs0 [get_registers -no_duplicates -nowarn [list {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg[10]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg[2]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg[3]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg[4]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg[5]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg[6]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg[7]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg[8]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg[9]}]]
    set gd0 [get_registers -no_duplicates -nowarn [list {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg1[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg1[10]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg1[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg1[2]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg1[3]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg1[4]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg1[5]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg1[6]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg1[7]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg1[8]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg1[9]}]]
    if {[get_collection_size $gs0]!=11 || [get_collection_size $gd0]!=11} {error "Gray primary cardinality changed"}
    set gs [get_registers -nowarn [list {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg[10]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg[2]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg[3]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg[4]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg[5]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg[6]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg[7]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg[8]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg[9]}]]
    set gd [get_registers -nowarn [list {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg1[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg1[10]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg1[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg1[2]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg1[3]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg1[4]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg1[5]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg1[6]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg1[7]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg1[8]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|rg1[9]}]]
    if {[get_collection_size $gs]<11 || [get_collection_size $gd]<11} {error "Gray alias cardinality changed"}
    set_max_skew -from $gs -to $gd 8.0
}
# No automatic calls; root must explicitly approve fresh pair ledger SHA before prefit.

# Explicit activation of fresh V10 reviewed 199 exact protocol pairs.
p001_mem40_common_protocol_cdc


# V10b review-only exact cross-domain asynchronous reset-input candidate.
# Existing actual V10 map/fitted graph proves no ordinary setup or hold path
# for each exact pair; synchronous release-Q consumers remain timed.
# Stage1 raw reset input is separately proved: its local D remains asserted
# through first release edge (stage0 changes first). Do not cut stage0->stage1 D.
proc p001_reset_exact_names_v10b {coll} {
    set names {}
    foreach_in_collection n $coll {lappend names [get_node_info -name $n]}
    return [lsort -unique $names]
}
proc p001_reset_exact_register_v10b {name} {
    set c [get_registers -no_duplicates -nowarn [list $name]]
    if {[get_collection_size $c]!=1 || [p001_reset_exact_names_v10b $c] ne [list $name]} {
        error "V10b missing/ambiguous exact reset register $name"
    }
    set family [get_registers -nowarn [list $name]]
    if {[p001_reset_exact_names_v10b $family] ne [list $name]} {
        error "V10b NEW reset-path alias review required $name"
    }
    return $c
}
proc p001_reset_exact_input_guard_v10b {source destination a b} {
    set ss [p001_reset_exact_register_v10b $source]
    set dd [p001_reset_exact_register_v10b $destination]
    set aa [p001_reset_exact_register_v10b $a]
    set bb [p001_reset_exact_register_v10b $b]
    if {$destination ne $a && $destination ne $b} {error "V10b raw sink not local reset chain stage"}
    if {[llength [p001_reset_exact_names_v10b [get_fanins -synch $aa]]]!=0 ||
        [p001_reset_exact_names_v10b [get_fanins -synch $bb]] ne [list $a] ||
        [p001_reset_exact_names_v10b [get_fanouts $aa]] ne [list $b] ||
        [p001_reset_exact_names_v10b [get_fanins -asynch $aa]] ne [p001_reset_exact_names_v10b [get_fanins -asynch $bb]]} {
        error "V10b changed local reset release topology $a -> $b"
    }
    set as [p001_reset_exact_names_v10b [get_fanins -asynch $dd]]
    set sy [p001_reset_exact_names_v10b [get_fanins -synch $dd]]
    if {[lsearch -exact $as $source]<0 || [lsearch -exact $sy $source]>=0} {
        error "V10b source not raw async-only on exact sink $source -> $destination"
    }
    return [list $ss $dd]
}
proc p001_exact_reset_inputs_v10b {} {
    # Validate every source and sink before installing any exception.
    set verified {}
    foreach {src dst a b launch latch} {
        {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|src_rst_pipe[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:sr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:sr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:sr|pipe[1]} {clk_74a} {ic|clocks|main_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk}
        {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|src_rst_pipe[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:sr|pipe[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:sr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:sr|pipe[1]} {clk_74a} {ic|clocks|main_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk}
        {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|src_rst_pipe[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:sr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:sr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:sr|pipe[1]} {clk_74a} {ic|clocks|main_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk}
        {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_pad_binding:pad_binding|pocket_stereo_mailbox:pads|src_rst_pipe[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:sr|pipe[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:sr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:sr|pipe[1]} {clk_74a} {ic|clocks|main_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk}
        {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_graphics_memory_frontend:memory|mem_fault_s[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:hr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:hr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:hr|pipe[1]} {ic|clocks|main_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk} {clk_74a}
        {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_graphics_memory_frontend:memory|mem_fault_s[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:hr|pipe[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:hr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:hr|pipe[1]} {ic|clocks|main_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk} {clk_74a}
        {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_graphics_memory_frontend:memory|pocket_reset_release:hold_tx|pipe[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:hr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:hr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:hr|pipe[1]} {ic|clocks|main_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk} {clk_74a}
        {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_graphics_memory_frontend:memory|pocket_reset_release:hold_tx|pipe[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:hr|pipe[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:hr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:hr|pipe[1]} {ic|clocks|main_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk} {clk_74a}
        {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_graphics_memory_frontend:memory|pocket_rom_write_coalescer:combine|fault} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:hr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:hr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:hr|pipe[1]} {ic|clocks|main_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk} {clk_74a}
        {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_graphics_memory_frontend:memory|pocket_rom_write_coalescer:combine|fault} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:hr|pipe[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:hr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:hr|pipe[1]} {ic|clocks|main_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk} {clk_74a}
        {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_graphics_memory_frontend:memory|pocket_wordpair_cache:sprite|fault} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:hr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:hr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:hr|pipe[1]} {ic|clocks|main_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk} {clk_74a}
        {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_graphics_memory_frontend:memory|pocket_wordpair_cache:sprite|fault} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:hr|pipe[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:hr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:hr|pipe[1]} {ic|clocks|main_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk} {clk_74a}
        {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_graphics_memory_frontend:memory|pocket_wordpair_cache:tile|fault} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:hr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:hr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:hr|pipe[1]} {ic|clocks|main_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk} {clk_74a}
        {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_graphics_memory_frontend:memory|pocket_wordpair_cache:tile|fault} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:hr|pipe[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:hr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:hr|pipe[1]} {ic|clocks|main_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk} {clk_74a}
        {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:epoch_sys_reset|pipe[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:hr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:hr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:hr|pipe[1]} {ic|clocks|main_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk} {clk_74a}
        {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:epoch_sys_reset|pipe[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:hr|pipe[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:hr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:hr|pipe[1]} {ic|clocks|main_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk} {clk_74a}
        {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|host_block} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:sr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:sr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:sr|pipe[1]} {clk_74a} {ic|clocks|main_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk}
        {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|host_block} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:sr|pipe[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:sr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:sr|pipe[1]} {clk_74a} {ic|clocks|main_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk}
        {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_load_admission:admission|protocol_fault} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:sr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:sr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:sr|pipe[1]} {clk_74a} {ic|clocks|main_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk}
        {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_load_admission:admission|protocol_fault} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:sr|pipe[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:sr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:sr|pipe[1]} {clk_74a} {ic|clocks|main_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk}
        {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|closed} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:hr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:hr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:hr|pipe[1]} {ic|clocks|main_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk} {clk_74a}
        {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|closed} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:hr|pipe[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:hr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:hr|pipe[1]} {ic|clocks|main_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk} {clk_74a}
        {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|host_fault} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:sr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:sr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:sr|pipe[1]} {clk_74a} {ic|clocks|main_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk}
        {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|host_fault} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:sr|pipe[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:sr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:sr|pipe[1]} {clk_74a} {ic|clocks|main_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk}
        {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|host_fault} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:sr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:sr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:sr|pipe[1]} {clk_74a} {ic|clocks|main_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk}
        {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|pocket_word_ingress:ingress|host_fault} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:sr|pipe[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:sr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:sr|pipe[1]} {clk_74a} {ic|clocks|main_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk}
        {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|sega_pocket_slot_router:route|ready} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|src_rst_pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|src_rst_pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|src_rst_pipe[1]} {ic|clocks|main_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk} {clk_74a}
        {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|pocket_loader_store_session:store|sega_pocket_slot_router:route|ready} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|src_rst_pipe[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|src_rst_pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_apf_dakko_keyboard_candidate:special_controls.dakko|pocket_stereo_mailbox:mailbox|src_rst_pipe[1]} {ic|clocks|main_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk} {clk_74a}
        {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|transaction_reset} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_graphics_memory_frontend:memory|pocket_reset_release:hold_tx|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_graphics_memory_frontend:memory|pocket_reset_release:hold_tx|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_graphics_memory_frontend:memory|pocket_reset_release:hold_tx|pipe[1]} {clk_74a} {ic|clocks|main_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk}
        {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|transaction_reset} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_graphics_memory_frontend:memory|pocket_reset_release:hold_tx|pipe[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_graphics_memory_frontend:memory|pocket_reset_release:hold_tx|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_graphics_memory_frontend:memory|pocket_reset_release:hold_tx|pipe[1]} {clk_74a} {ic|clocks|main_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk}
        {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|transaction_reset} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:epoch_sys_reset|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:epoch_sys_reset|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:epoch_sys_reset|pipe[1]} {clk_74a} {ic|clocks|main_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk}
        {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|transaction_reset} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:epoch_sys_reset|pipe[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:epoch_sys_reset|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:epoch_sys_reset|pipe[1]} {clk_74a} {ic|clocks|main_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk}
        {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|transaction_reset} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:sr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:sr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:sr|pipe[1]} {clk_74a} {ic|clocks|main_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk}
        {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_load_supervisor_external:loader|transaction_reset} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:sr|pipe[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:sr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_live_dips_candidate:live_dip_cfg.dip_register|pocket_reset_release:sr|pipe[1]} {clk_74a} {ic|clocks|main_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk}
        {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_reset_release:game_release|pipe[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_reset_release:release_audio|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_reset_release:release_audio|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_reset_release:release_audio|pipe[1]} {ic|clocks|main_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk} {ic|clocks|audio_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk}
        {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_reset_release:game_release|pipe[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_reset_release:release_audio|pipe[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_reset_release:release_audio|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|pocket_audio_stream:audio|pocket_reset_release:release_audio|pipe[1]} {ic|clocks|main_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk} {ic|clocks|audio_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk}
        {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|runtime_graphics_fault} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:hr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:hr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:hr|pipe[1]} {ic|clocks|main_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk} {clk_74a}
        {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|runtime_graphics_fault} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:hr|pipe[1]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:hr|pipe[0]} {core_top_p001_pad_candidate:ic|sega_pocket_apf_memory_candidate:game|sega_pocket_external_integrated_candidate:board|pocket_apf_wbml_cheat_bridge:wbml_cheats.cheat_register|pocket_reset_release:hr|pipe[1]} {ic|clocks|main_pll|general[0].gpll~PLL_OUTPUT_COUNTER|divclk} {clk_74a}

    } {
        if {$launch eq $latch} {error "V10b same-clock reset cut forbidden"}
        lappend verified [p001_reset_exact_input_guard_v10b $src $dst $a $b]
        puts "V10B_RESET_ASYNC_ONLY_REVIEWED $src -> $dst $launch -> $latch"
    }
    # No source-wide, destination-wide, clock-domain or ordinary data exception.
    foreach exact_pair $verified {
        lassign $exact_pair ss dd
        set_false_path -from $ss -to $dd
    }
    puts "V10B_RESET_INPUT_EXACT_PAIRS [llength $verified]"
}
# No call here; root independently reviews draft and selects only after actual check.

# Candidate explicitly scoped invocation, only root may select after actual map check.
p001_exact_reset_inputs_v10b
