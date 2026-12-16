# P022 fitted-netlist audit only. No production SDC changes.
# Logical cardinality remains exact; physical duplication expands constraints.
proc seta_select {scope re} {
 set result [get_registers -no_duplicates -nowarn {__SETA_NO_MATCH__}]
 foreach_in_collection r [get_registers -no_duplicates -nowarn $scope] {
  set rn [get_register_info -name $r]
  if {[regexp $re $rn]} {
   set result [add_to_collection $result [get_registers -no_duplicates $rn]]
  }
 }
 return $result
}
proc seta_expect {label c expected} {
 set actual [get_collection_size $c]
 if {$actual != $expected} {error "CDC_ENDPOINT_COUNT_MISMATCH $label expected=$expected actual=$actual"}
 puts "CDC_COUNT $label $actual"
 puts "CDC_COUNT_LOGICAL $label $actual"
}
proc seta_physical {label logical} {
 set physical [get_registers -nowarn {__SETA_NO_MATCH__}]
 foreach_in_collection r $logical {
  set rn [get_register_info -name $r]
  set phys [get_registers $rn]
  if {[get_collection_size $phys] > 1} {
   foreach_in_collection p $phys {puts "CDC_EXPANDED $label $rn -> [get_register_info -name $p]"}
  }
  set physical [add_to_collection $physical $phys]
 }
 puts "CDC_COUNT_PHYSICAL $label [get_collection_size $physical]"
 return $physical
}
proc seta_first {scope re label expected} {
 set logical [seta_select $scope $re]
 seta_expect "$label first" $logical $expected
 set dst [seta_physical "$label first" $logical]
 set_false_path -to $dst
}
proc seta_bundle {scope sre dre bound label expected {skew 0}} {
 global seta_postfit_src seta_postfit_dst
 set ls [seta_select $scope $sre]
 set ld [seta_select $scope $dre]
 seta_expect "$label src" $ls $expected
 seta_expect "$label dst" $ld $expected
 set src [seta_physical "$label src" $ls]
 set dst [seta_physical "$label dst" $ld]
 set seta_postfit_src($label) $src
 set seta_postfit_dst($label) $dst
 set_max_delay -from $src -to $dst $bound
 if {$skew} {
  set_min_delay -from $src -to $dst 0.0
  set_max_skew -from $src -to $dst $bound
 } else {set_false_path -hold -from $src -to $dst}
}
proc seta_second_audit {scope re label expected} {
 set logical [seta_select $scope $re]
 seta_expect $label $logical $expected
 seta_physical $label $logical
}
set fifo {*|seta_apf_ingress:ingress|*}
seta_first $fifo {\|(readys|done_sync|sys_fault_sync|fault_sync)\[0\]$} ingress_status 4
seta_second_audit $fifo {\|(readys|done_sync|sys_fault_sync|fault_sync)\[1\]$} ingress_status_second 4
seta_bundle $fifo {\|wg\[[0-9]+\]$} {\|w1\[[0-9]+\]$} 10.0 ingress_wgray 12 1
seta_bundle $fifo {\|rg\[[0-9]+\]$} {\|r1\[[0-9]+\]$} 10.0 ingress_rgray 12 1
seta_second_audit $fifo {\|w2\[[0-9]+\]$} ingress_wgray_second 12
seta_second_audit $fifo {\|r2\[[0-9]+\]$} ingress_rgray_second 12
foreach {n bits} {audio_mail 32 pad_mail 99} {
 set scope "*|seta_mailbox:$n|*"
 seta_first $scope {\|(req_sync|ack_sync)\[0\]$} $n 2
 seta_second_audit $scope {\|(req_sync|ack_sync)\[1\]$} [format "%s_second" $n] 2
 seta_bundle $scope {\|held\[[0-9]+\]$} {\|dst_data\[[0-9]+\]$} 20.0 [format "%s_payload" $n] $bits
}
set vid {*|seta_video_out:vid|*}
seta_first $vid {\|(pixel_sync|active_sync)\[0\]$} pixel_event_and_active 2
seta_second_audit $vid {\|(pixel_sync|active_sync)\[1\]$} pixel_event_and_active_second 2
source p035_pixel_alias_gate.tcl
seta_pixel_bundle $vid 20.0
