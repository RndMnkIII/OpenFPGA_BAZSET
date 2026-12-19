# Diagnostic only: raw pin-to-register and register-to-pin delays of the Pocket's external memories and of the I2S audio
# pins, to compare two compiles of the same core (author's baseline vs Analogizer). Many BAZSET cores leave the SRAM,
# SDRAM and audio I/O unconstrained, so a 0 ns input/output delay on the main game clock is assumed here only to make
# STA report the paths. The numbers to compare are "Data Arrival Time" / "Data Delay", not the slack.
#   quartus_sta -t report_io_paths.tcl <revision>
# Output: ./io_dump/<model>_<group>.txt (run_quartus.sh io prints the interesting lines in the job log).
set rev ap_core
if {[info exists quartus(args)] && [llength $quartus(args)] > 0} {
    set rev [lindex $quartus(args) 0]
}
project_open $rev -revision $rev
file mkdir io_dump

set groups {
    sram_in   {in  {sram_dq[*]}}
    sram_out  {out {sram_a[*] sram_oe_n sram_we_n sram_ub_n sram_lb_n sram_dq[*]}}
    sdram_in  {in  {dram_dq[*]}}
    sdram_out {out {dram_a[*] dram_ba[*] dram_dqm[*] dram_cas_n dram_ras_n dram_we_n dram_dq[*]}}
    audio_out {out {audio_dac audio_lrck}}
}

foreach {tag model} {slow85 slow fast0 fast} {
    create_timing_netlist -model $model
    read_sdc
    update_timing_netlist
    # main clock = the first game-PLL output counter (the 48 MHz-class system clock of the BAZSET cores)
    set mainclk ""
    foreach_in_collection c [get_clocks -nowarn *] {
        set n [get_clock_info -name $c]
        if {$mainclk eq "" && [regexp {game_pll.*general\[0\].*divclk} $n]} { set mainclk $c; set mainname $n }
    }
    if {$mainclk eq ""} {
        puts "IO_DIAG model=$tag: no game_pll clock found, clocks are:"
        foreach_in_collection c [get_clocks -nowarn *] { puts "IO_DIAG   [get_clock_info -name $c]" }
        delete_timing_netlist
        continue
    }
    puts "IO_DIAG model=$tag main clock=$mainname"
    foreach {g spec} $groups {
        set dir [lindex $spec 0]
        set ports [get_ports -nowarn [lindex $spec 1]]
        if {[get_collection_size $ports] == 0} { puts "IO_DIAG $g: no such ports"; continue }
        if {$dir eq "in"} {
            set_input_delay -clock $mainclk 0 $ports
            report_timing -setup -from $ports -npaths 2 -detail full_path -file io_dump/${tag}_${g}.txt
        } else {
            set_output_delay -clock $mainclk 0 $ports
            report_timing -setup -to $ports -npaths 2 -detail full_path -file io_dump/${tag}_${g}.txt
        }
    }
    delete_timing_netlist
}
project_close
puts "Done: [file normalize io_dump]"
