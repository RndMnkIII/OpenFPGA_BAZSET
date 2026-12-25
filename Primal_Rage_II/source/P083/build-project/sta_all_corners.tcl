load_package report
load_package sta
project_open -revision ap_core ap_core
create_timing_netlist
read_sdc
set ops [get_available_operating_conditions]
puts "PR2_AVAILABLE_OPERATING_CONDITIONS=[get_collection_size $ops]"
foreach_in_collection op $ops {
    set_operating_conditions $op
    update_timing_netlist
    set model [get_operating_conditions_info -model $op]
    set voltage [get_operating_conditions_info -voltage $op]
    set temperature [get_operating_conditions_info -temperature $op]
    set suffix [format "%s_%smV_%sC" $model $voltage $temperature]
    set setup_file [format "P079_%s_setup.rpt" $suffix]
    set hold_file [format "P079_%s_hold.rpt" $suffix]
    puts "PR2_CORNER_BEGIN $suffix"
    report_timing -setup -npaths 20 -detail full_path -file $setup_file
    report_timing -hold -npaths 20 -detail full_path -file $hold_file
    puts "PR2_CORNER_COMPLETE $suffix"
}
delete_timing_netlist
project_close
puts "PR2_GTEFAST_HOLDGUARD_ALL_CORNERS_COMPLETE"
exit 0
