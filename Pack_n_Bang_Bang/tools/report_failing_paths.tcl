# report_failing_paths.tcl
#
# Dumps the worst setup, hold, recovery and removal paths of an already compiled
# Quartus project into text files, without recompiling. Written 2026-12-11 for the
# Analogizer timing work on Pack 'n Bang Bang. See TIMING.md in this folder.
#
# Run it from the folder that holds ap_core.qpf and the db/ folder of the finished
# compile (Pack_n_Bang_Bang/source), either from a command line:
#
#     quartus_sta -t ../tools/report_failing_paths.tcl            (revision ap_core)
#     quartus_sta -t ../tools/report_failing_paths.tcl my_rev     (another revision)
#
# or from the Console of the Timing Analyzer window inside the Quartus GUI, where the
# project is already open:
#
#     source C:/path/to/Pack_n_Bang_Bang/tools/report_failing_paths.tcl
#
# Output goes to ./timing_dump/ (relative to the current Tcl directory; the final
# message prints the full path). The project is never saved.

set rev ap_core
if {[info exists quartus(args)] && [llength $quartus(args)] > 0} {
    set rev [lindex $quartus(args) 0]
}

# Inside the GUI the project is already open; only open it when running standalone.
set opened_here 0
if {![is_project_open]} {
    project_open $rev -revision $rev
    set opened_here 1
}
file mkdir timing_dump

# Clock names as printed in ap_core.sta.rpt for this core.
set N74  {clk_74a}
set NSYS {ic|clocks|game_pll|general[1].gpll~PLL_OUTPUT_COUNTER|divclk}

proc dump {tag model} {
    global N74 NSYS
    # A netlist created earlier in the GUI session may exist; drop it first.
    catch {delete_timing_netlist}
    create_timing_netlist -model $model
    read_sdc
    update_timing_netlist

    set clk74 [get_clocks $N74]
    set sys   [get_clocks $NSYS]
    if {[get_collection_size $clk74] == 0 || [get_collection_size $sys] == 0} {
        puts "ERROR: clock not found (clk_74a: [get_collection_size $clk74], game clock: [get_collection_size $sys]). Check the names in ap_core.sta.rpt."
        delete_timing_netlist
        return
    }

    set d timing_dump/$tag

    # Setup: what ends in clk_74a, what ends in the 49.22 MHz game clock, and the two directions
    report_timing -setup -to_clock $clk74 -npaths 80 -detail summary   -file ${d}_setup_to_clk74a_summary.txt
    report_timing -setup -to_clock $clk74 -npaths 8  -detail full_path -file ${d}_setup_to_clk74a_full.txt
    report_timing -setup -to_clock $sys   -npaths 80 -detail summary   -file ${d}_setup_to_sys_summary.txt
    report_timing -setup -to_clock $sys   -npaths 8  -detail full_path -file ${d}_setup_to_sys_full.txt
    report_timing -setup -from_clock $clk74 -to_clock $sys   -npaths 20 -detail full_path -file ${d}_setup_74a_to_sys_full.txt
    report_timing -setup -from_clock $sys   -to_clock $clk74 -npaths 20 -detail full_path -file ${d}_setup_sys_to_74a_full.txt

    # Asynchronous resets
    report_timing -recovery -to_clock $sys -npaths 10 -detail full_path -file ${d}_recovery_full.txt
    report_timing -removal  -to_clock $sys -npaths 10 -detail full_path -file ${d}_removal_full.txt

    # Hold
    report_timing -hold -to_clock $clk74 -npaths 10 -detail full_path -file ${d}_hold_to_clk74a_full.txt
    report_timing -hold -to_clock $sys   -npaths 10 -detail full_path -file ${d}_hold_to_sys_full.txt

    # Paths with no constraint at all
    report_ucp -file ${d}_unconstrained.txt

    delete_timing_netlist
}

# Setup and recovery are worst in the slow model (85 C), hold in the fast model (0 C).
dump slow85 slow
dump fast0  fast

if {$opened_here} {
    project_close
}
puts "Done. Zip and send this folder: [file normalize timing_dump]"
