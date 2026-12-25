project_open pacman_p002 -revision pacman_p002
create_timing_netlist
read_sdc fit_constraints.sdc
foreach_in_collection oc [get_available_operating_conditions] {
  set_operating_conditions $oc
  update_timing_netlist
  set n [get_operating_conditions_info $oc -display_name]
  puts "P004_CORNER $n"
  foreach t {setup hold recovery removal} {
    foreach_in_collection lc [all_clocks] {
      set cn [get_clock_info -name $lc]
      foreach_in_collection fc [all_clocks] {
        set fn [get_clock_info -name $fc]
        if {[catch {get_timing_paths -$t -from_clock $fc -to_clock $lc -npaths 3} ps]} {continue}
        foreach_in_collection p $ps {
          set f [get_path_info $p -from]; set d [get_path_info $p -to]
          catch {set f [get_node_info -name $f]}
          catch {set d [get_node_info -name $d]}
          puts "P004_PATH|$n|$t|$fn|$cn|[get_path_info $p -slack]|$f|$d"
        }
      }
    }
  }
}
report_ucp -summary
puts P004_STA_DONE
delete_timing_netlist
project_close
