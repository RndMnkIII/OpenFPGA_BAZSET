# EXPRO02 Pocket P002 -- physical SDRAM timing CANDIDATE, not signoff.
# Analogue identifies Pocket SDRAM as Alliance AS4C32M16MSA-6BIN.
# Datasheet p16-17, CL2: tAC<=6, tOH>=2.5, setup>=2, hold>=1 ns.
# Conservative UNMEASURED PCB trial: 0..1ns per trace, round trip 0..2ns,
# differential datum vs clock +/-1ns. Same trial envelope as Seta P058.
# This procedure requires actual derived PLL clocks, and fails closed on
# ambiguous endpoints/phase. No asynchronous/false/multicycle exceptions.
# Call only AFTER derive_pll_clocks with exact mapped sys/mem/cap clock names:
# expro02_sdram_timing {<sysPLLoutput>} {<memPLLoutput>} {<capPLLoutput>}
proc expro02_sdram_count {label col expected} {
    set n [get_collection_size $col]
    puts "EXPRO02_SDRAM $label count=$n expected=$expected"
    if {$n != $expected} {error "EXPRO02_SDRAM endpoint mismatch $label"}
    return $col
}
proc expro02_sdram_phase {sys other period} {
    set sr [lindex [get_clock_info -waveform $sys] 0]
    set or [lindex [get_clock_info -waveform $other] 0]
    set ph [expr {$or-$sr}]
    while {$ph<0} {set ph [expr {$ph+$period}]}
    while {$ph>=$period} {set ph [expr {$ph-$period}]}
    return $ph
}
proc expro02_sdram_timing {sys_name mem_name cap_name} {
    set sys [expro02_sdram_count sys_pll [get_clocks -nowarn $sys_name] 1]
    set mem [expro02_sdram_count mem_pll [get_clocks -nowarn $mem_name] 1]
    set cap [expro02_sdram_count cap_pll [get_clocks -nowarn $cap_name] 1]
    set period [get_clock_info -period $sys]
    set mm [get_clock_info -period $mem]
    set cc [get_clock_info -period $cap]
    set mp [expro02_sdram_phase $sys $mem $period]
    set cp [expro02_sdram_phase $sys $cap $period]
    if {abs($period-20.833)>0.10 || abs($mm-$period)>0.01 || abs($cc-$period)>0.01 || abs($mp-$period/2)>0.25 || abs($cp-$period/4)>0.25} {
        error "EXPRO02_SDRAM expected related 48MHz phases 0/180/90: sys=$period mem=$mm cap=$cc mem_phase=$mp cap_phase=$cp"
    }
    puts "EXPRO02_SDRAM PLL period=$period phases sys=0 mem=$mp cap=$cp expected launch-to-capture=15.625ns"
    set clkpin [expro02_sdram_count dram_clk [get_ports -nowarn {dram_clk}] 1]
    set dq [expro02_sdram_count dram_dq [get_ports -nowarn {dram_dq[*]}] 16]
    set outs [expro02_sdram_count dram_out [get_ports -nowarn {dram_a[*] dram_ba[*] dram_dqm[*] dram_dq[*] dram_cke dram_ras_n dram_cas_n dram_we_n}] 37]
    set memsrc [expro02_sdram_count mem_pll_target [get_clock_info -targets $mem] 1]
    if {[get_collection_size [get_clocks -nowarn {expro02_sdram_pin}]]!=0} {error "EXPRO02 SDRAM timing source twice"}
    # actual PLL generated clock -> physical output, never invent virtual clock
    create_generated_clock -name expro02_sdram_pin -master_clock $mem_name -source $memsrc -divide_by 1 $clkpin
    set ext [expro02_sdram_count forwarded_clock [get_clocks -nowarn {expro02_sdram_pin}] 1]
    set_input_delay -clock $ext -max 8.0 $dq
    set_input_delay -clock $ext -min 2.5 $dq
    set_output_delay -clock $ext -max 3.0 $outs
    set_output_delay -clock $ext -min -2.0 $outs
    # At postfit audit, match all 16 dq_cap bits; verify their source clock is CAP,
    # then 16 dq_in bits and exact related SYS re-register. Check input max/min
    # setup/hold and output max/min setup/hold across all relevant corners.
    # Check DQ tri-state enable/deassert, generated clock path/phase and output
    # pin placement in netlist separately. No timing exception is authorized.
}

