# P003 preliminary constraints; no timing signoff asserted.
# Stock APF SDC creates clocks and derives generated PLL clocks.
# sys/mem/video clocks remain related and fully timed.
derive_clock_uncertainty
proc f2_regs {pat} {
 set names {}
 foreach_in_collection n [get_registers -nowarn *] {
  set name [get_node_info -name $n]
  if {[regexp -- $pat $name]} {lappend names $name}
 }
 if {[llength $names]==0} {return [get_registers -nowarn __NO_MATCH__]}
 return [get_registers -nowarn $names]
}
proc f2_bundle {label frompat topat expected maxns} {
 set a [f2_regs $frompat]
 set b [f2_regs $topat]
 set na [get_collection_size $a];set nb [get_collection_size $b]
 if {$na != $expected || $nb != $expected} {
  puts "F2_CONSTRAINT_AUDIT_MISMATCH $label from=$na to=$nb expected=$expected"
  if {$na==0 || $nb==0} {return}
 }
 puts "F2_CDC_BUNDLE $label max_ns=$maxns"
 set_max_delay -from $a -to $b $maxns
 set_min_delay -from $a -to $b 0.0
}
# FIFO Gray pointers: less than one source period.
f2_bundle host_write_gray {.*f2_apf_word_cdc:ingress\|wg(\[[0-9]+\])?$} {.*f2_apf_word_cdc:ingress\|w1(\[[0-9]+\])?$} 10 12.0
f2_bundle sys_read_gray {.*f2_apf_word_cdc:ingress\|rg(\[[0-9]+\])?$} {.*f2_apf_word_cdc:ingress\|r1(\[[0-9]+\])?$} 10 17.0
# Data mailbox held stable until acknowledgement, capture after settle edge.
f2_bundle pad_mail {.*f2_pocket_mailbox:pad_mail\|held(\[[0-9]+\])?$} {.*f2_pocket_mailbox:pad_mail\|dst_data(\[[0-9]+\])?$} 64 12.0
f2_bundle audio_mail {.*f2_pocket_mailbox:audio_mail\|held(\[[0-9]+\])?$} {.*f2_pocket_mailbox:audio_mail\|dst_data(\[[0-9]+\])?$} 16 17.0
proc f2_scalar_first {label pat} {
 set d [f2_regs $pat]
 set n [get_collection_size $d]
 if {$n!=1} {puts "F2_CONSTRAINT_AUDIT_MISMATCH $label count=$n expected=1";return}
 set_false_path -to $d
}
foreach name {run_sync boot_sync setup_sync error_sync} {
 f2_scalar_first $name [format {.*f2_host_game:game\|%s\[0\]$} $name]
}
foreach name {ready_sync fault_sync} {
 f2_scalar_first $name [format {.*f2_apf_word_cdc:ingress\|%s\[0\]$} $name]
}
foreach m {pad_mail audio_mail} {
 foreach name {req_sync ack_sync} {
  f2_scalar_first [format {%s_%s} $m $name] [format {.*f2_pocket_mailbox:%s\|%s\[0\]$} $m $name]
 }
}
# No fictitious board/package I/O margins. Fitted SDRAM I/O and DDR phase
# reports, clock frequencies and all endpoint counts must be audited before hardware.

# Qualified P011 async SRAM bounds: measured 0..10ns independent output skew, 8ns input.
# Two-cycle setup/hold, 3-cycle WE, two-cycle read-to-write release.
# Do not waive failed physical paths or change the 8ns input bound.
# 5 sys periods (~93.7ns) read settle, 55ns chip tAA. Reserve 8ns FPGA
# for each direction, leaving >22ns for board + setup/skew.
# 3 sys periods (~56.2ns) WE pulse minus an 8ns output skew budget
# still exceeds 45ns tWP. Two cycles turnaround exceeds 20ns tOHZ.
set f2_sram_ports [get_ports -nowarn {sram_a* sram_dq* sram_oe_n sram_we_n sram_ub_n sram_lb_n}]
set f2_sram_dq [get_ports -nowarn {sram_dq*}]
set f2_sram_q [f2_regs {.*f2_sound_sram:sound_sram\|q(\[[0-9]+\])?$}]
set so [get_collection_size $f2_sram_ports]
set si [get_collection_size $f2_sram_dq]
set sq [get_collection_size $f2_sram_q]
puts "F2_SRAM_IO_AUDIT output_ports=$so bidir_ports=$si capture_regs=$sq expected=37,16,8"
if {$so != 37 || $si != 16 || $sq != 8} {
 puts "F2_CONSTRAINT_AUDIT_MISMATCH SRAM"
}
if {$so > 0} {set_max_delay -from [get_registers -nowarn *] -to $f2_sram_ports 10.0}
if {$si > 0 && $sq > 0} {set_max_delay -from $f2_sram_dq -to $f2_sram_q 8.0}

# P008: unused controller inputs were synthesized away. Require identical
# exact live endpoint bit sets, not just equal collection counts.
set f2_pad_expected {}
foreach k {0 16} {
 for {set i 0} {$i<10} {incr i} {lappend f2_pad_expected [expr {$k+$i}]}
 lappend f2_pad_expected [expr {$k+14}] [expr {$k+15}]
}
foreach k {32 48} {
 for {set i 0} {$i<7} {incr i} {lappend f2_pad_expected [expr {$k+$i}]}
 lappend f2_pad_expected [expr {$k+9}]
 lappend f2_pad_expected [expr {$k+14}] [expr {$k+15}]
}
for {set i 64} {$i<84} {incr i} {lappend f2_pad_expected $i}
set f2_pad_expected [lsort -integer $f2_pad_expected]
foreach endpoint {held dst_data} {
 set observed {}
 foreach_in_collection n [get_registers -nowarn *] {
   set name [get_node_info -name $n]
   if {[regexp [format {.*f2_pocket_mailbox:pad_mail\|%s\[([0-9]+)\]$} $endpoint] $name all bit]} {lappend observed $bit}
 }
 set observed [lsort -integer -unique $observed]
 if {$observed ne $f2_pad_expected} {
  puts "F2_CONSTRAINT_AUDIT_MISMATCH pad_$endpoint observed=$observed expected=$f2_pad_expected"
 } else {puts "F2_PAD_ENDPOINTS_PASS $endpoint $observed"}
}

# P010 candidate: asynchronous assertion/reset-synchronizer recovery exception.
# Scope ONLY the qualified raw reset launch register and the local synchronizer
# input registers. Release remains synchronized in each destination domain.
# Do not exempt downstream logic or the related sys/mem reset crossing.
set f2_raw [f2_regs {.*f2_pocket_clocks:clocks\|stable\[7\]$}]
set f2_local [f2_regs {.*f2_local_reset:(host_domain_reset|sys_domain_reset|audio_domain_reset)\|sync_reset\[[012]\]$}]
set f2_mail [f2_regs {.*f2_pocket_mailbox:(pad_mail|audio_mail)\|(sr|dr)\[[01]\]$}]
set f2_fifo [f2_regs {.*f2_apf_word_cdc:ingress\|(hr|sr)\[[01]\]$}]
set f2_rawcount [get_collection_size $f2_raw]
set f2_lcount [get_collection_size $f2_local]
set f2_mcount [get_collection_size $f2_mail]
set f2_fcount [get_collection_size $f2_fifo]
puts "P010_RAW_RESET_ENDPOINTS source=$f2_rawcount local=$f2_lcount mailbox=$f2_mcount fifo=$f2_fcount expected=1,12,8,4"
if {$f2_rawcount != 1 || $f2_lcount != 12 || $f2_mcount != 8 || $f2_fcount != 4} {
 puts "F2_CONSTRAINT_AUDIT_MISMATCH P010_RAW_RESET; no exceptions applied"
} else {
 set_false_path -from $f2_raw -to $f2_local
 set_false_path -from $f2_raw -to $f2_mail
 set_false_path -from $f2_raw -to $f2_fifo
 puts "P010_RAW_RESET_ENDPOINTS_PASS raw source to 24 synchronizer registers only"
}


# P073 board-facing SDRAM timing for Analogue Pocket AS4C32M16MSA-6BIN.
# Alliance Memory datasheet rev1.0 Dec 2017 p16: tCAS/tCDS/tCMS = 2.0 ns,
# tCAH/tCDH/tCMH = 1.0 ns. Reserve another 0.5 ns per direction for
# unknown PCB clock/data skew (engineering scenario, not measured PCB).
create_generated_clock -source {ic|clocks|pll|general[1].gpll~PLL_OUTPUT_COUNTER|divclk} -divide_by 1 -invert -name F2_SDR_PIN [get_ports dram_clk]
set f2_sdr_out [get_ports -nowarn {dram_a[*] dram_ba[*] dram_ras_n dram_cas_n dram_we_n dram_dqm[*] dram_dq[*]}]
if {[get_collection_size $f2_sdr_out]!=36} {error "P073_SDR_OUTPUT_ENDPOINT_MISMATCH"}
set_output_delay -clock F2_SDR_PIN -max 2.5 $f2_sdr_out
set_output_delay -clock F2_SDR_PIN -min -1.5 $f2_sdr_out

# CL3 read launch on SDR rising edge; tAC max 5.5 ns and tOH min 2.5 ns.
# 0.5 ns assumed PCB skew reserve both directions. Rising FPGA capture uses the physically verified 1.5-period launch-to-capture relationship; next-beat hold remains enforced.
set f2_sdr_in [get_ports -nowarn {dram_dq[*]}]
if {[get_collection_size $f2_sdr_in]!=16} {error "P075_SDR_INPUT_ENDPOINT_MISMATCH"}
set_input_delay -clock F2_SDR_PIN -max 6.0 $f2_sdr_in
set_input_delay -clock F2_SDR_PIN -min 2.0 $f2_sdr_in

# P081 candidate physical endpoint match MUST be verified after mapping.
# No hold exception: next-beat edge check is required (0.5-period separation).
set f2_sdr_capture [f2_regs {.*f2_pocket_sdram:mem\|dq_reg\[[0-9]+\]$}]
if {[get_collection_size $f2_sdr_capture]!=16} {error "P081_CAPTURE_ENDPOINT_MISMATCH"}
set_multicycle_path -setup -end -from $f2_sdr_in -to $f2_sdr_capture 2

puts "P081_PHYSICAL_ENDPOINTS [get_collection_size $f2_sdr_in] [get_collection_size $f2_sdr_capture] [get_collection_size $f2_sdr_out]"
