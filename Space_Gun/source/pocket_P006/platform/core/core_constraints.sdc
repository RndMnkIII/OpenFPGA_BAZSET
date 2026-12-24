# P001 pre-vendor constraints. APF base defines physical clocks and derives PLL clocks.
# Do not globally cut PLL-related clocks: bundled CDC and SDRAM paths require timing.
set_clock_groups -asynchronous -group [get_clocks bridge_spiclk] -group [get_clocks clk_74a] -group [get_clocks clk_74b]
derive_clock_uncertainty
proc p001_max_bundle {entity src dst n budget} {
 set a [get_registers -nowarn [format {*%s|%s*} $entity $src]]
 set b [get_registers -nowarn [format {*%s|%s*} $entity $dst]]
 puts "P001 CDC $entity $src/$dst [get_collection_size $a]/[get_collection_size $b] max_ns=$budget"
 if {[get_collection_size $a]<$n || [get_collection_size $b]<$n} {error "P001 CDC collection mismatch $entity $src $dst"}
 set_max_delay -from $a -to $b $budget
 set_min_delay -from $a -to $b 0.0
}
p001_max_bundle spacegun_pocket_rom_ingest:ingest wg w1 11 12.0
p001_max_bundle spacegun_pocket_rom_ingest:ingest rg r1 11 9.0
p001_max_bundle spacegun_pocket_video:video wg w1 5 9.0
p001_max_bundle spacegun_pocket_video:video rg r1 5 35.0
p001_max_bundle spacegun_pocket_controls:controls mailbox data_sys 55 15.0
# APF core_top options mailbox; ensure exact count in target report.
# DSWA[2] (opt bit12) forced high at game boundary; MAP P074 actual 17/17.
# Keep all surviving option mailbox paths constrained; fail closed on any other width.
p001_max_bundle core_top:* opt_hold opt_sys 17 15.0
# First-stage synchronizers only. No blanket false paths between entire domains.
foreach {entity names} {
 spacegun_pocket_rom_ingest:ingest {fin1 err1}
 spacegun_pocket_controls:controls {a_sync r_sync}
 core_top:* {boot_sync done_sync run_sync pend_sync opt_rsync opt_async game_running_sync overflow_sync}
} {
 foreach name $names {
  foreach_in_collection r [get_registers -nowarn [format {*%s|%s*} $entity $name]] {
   set rn [get_register_info -name $r]
   if {[regexp {\[0\](~.*)?$} $rn] || [string equal [lindex [split $rn |] end] $name]} {
    set_false_path -to $r
   }
  }
 }
}
# Audio mailbox constraints and EEPROM slot CDC to be appended after source binding.
# OPEN: actual Pocket SDRAM I/O delay and clock phase validation; no assumed closure.
# Native Space Gun audio bundled-data CDC; modeled on actual Toki P024 SDC.
# Include only once module is instantiated, after clock creation.
# Do not blanket-cut source/destination clocks: these bundle paths need timing.
set aud_source [get_registers -nowarn {*spacegun_pocket_audio:*|source_pair*}]
set aud_latest [get_registers -nowarn {*spacegun_pocket_audio:*|latest_pair*}]
if {[get_collection_size $aud_source] < 32 || [get_collection_size $aud_latest] < 32} {
    error "Space Gun audio CDC bundle register width mismatch"
}
set_max_delay -from $aud_source -to $aud_latest 35.0
set_min_delay -from $aud_source -to $aud_latest 0.0
puts "Space Gun audio CDC bundle source=32 dest=32 max_ns=35.0"
foreach {src_name dst_name} {request req_sync ack ack_sync} {
    set src [get_registers -nowarn [format {*spacegun_pocket_audio:*|%s} $src_name]]
    if {[get_collection_size $src] < 1} {error "Space Gun audio CDC source not unique: $src_name"}
    set matched 0
    foreach_in_collection dst [get_registers -nowarn [format {*spacegun_pocket_audio:*|%s*} $dst_name]] {
        if {[regexp {\[0\](~.*)?$} [get_register_info -name $dst]]} {
            incr matched
            set_false_path -from $src -to $dst
            puts "Space Gun audio CDC first stage [get_register_info -name $dst]"
        }
    }
    if {$matched < 1} {error "Space Gun audio CDC first stage not unique: $dst_name"}
}
# Native Space Gun NVRAM slot control CDC, based on Toki P024 P018.
# Include after PLL/clock definitions once module is instantiated.
# Do not blanket-cut host/game clocks and override this bundle.
set nv_cmd [get_registers -nowarn {*spacegun_pocket_nvram_slot:*|command*}]
set nv_sys_cmd [get_registers -nowarn {*spacegun_pocket_nvram_slot:*|sys_command*}]
puts "Space Gun NVRAM command CDC actual source=[get_collection_size $nv_cmd] dest=[get_collection_size $nv_sys_cmd], expected 2/2"
if {[get_collection_size $nv_cmd]<2 || [get_collection_size $nv_sys_cmd]<2} {
    error "Space Gun NVRAM command CDC width mismatch"
}
# System clock is 96 MHz; bundle is held until ack and captured after
# two request synchronizer stages. 8 ns below destination period.
set_max_delay -from $nv_cmd -to $nv_sys_cmd 8.0
set_min_delay -from $nv_cmd -to $nv_sys_cmd 0.0
puts "Space Gun NVRAM command CDC source=2 dest=2 max_ns=8"
foreach {src_name dst_name} {request req_sync ack ack_sync dirty dirty_sync} {
    set src [get_registers -nowarn [format {*spacegun_pocket_nvram_slot:*|%s} $src_name]]
    if {[get_collection_size $src]<1} {error "NVRAM CDC source not unique: $src_name"}
    set matched 0
    foreach_in_collection dst [get_registers -nowarn [format {*spacegun_pocket_nvram_slot:*|%s*} $dst_name]] {
        if {[regexp {\[0\](~.*)?$} [get_register_info -name $dst]]} {
            incr matched
            set_false_path -from $src -to $dst
            puts "Space Gun NVRAM CDC first stage [get_register_info -name $dst]"
        }
    }
    if {$matched<1} {error "NVRAM CDC first stage not unique: $dst_name"}
}
# upload_words: simple dual-clock RAM; host writes stop before LOAD request,
# sys reads only after request synchronization. snapshot_words: MLAB async
# host read, sys writes stop before SNAP ack and remain stopped until release.
# Check inferred memory and actual address/data timing in STA; do not add
# unrelated broad false-path cuts.

# ================= P077 additions =================
# Device numbers: AS4C32M16MSA-6 CL3 and AS6C2016-55, as recorded in the P076
# audits. Analogue publishes no trace delays: sg_board_ns is an ASSUMPTION.
set sg_board_ns 0.5
set sg_sys_ns 10.4167
# Must be 7 whenever SPACEGUN_SRAM_READ7 is defined in the QSF.
set sg_sram_read_cycles 7

# --- SDRAM, source synchronous to the forwarded 180-degree clock ---
set sg_ckpin [get_pins -compatibility_mode {*syspll*general[1].gpll~PLL_OUTPUT_COUNTER|divclk}]
if {[get_collection_size $sg_ckpin] != 1} {error "P077 SDRAM clock pin not unique"}
create_generated_clock -name dram_ck -source $sg_ckpin [get_ports dram_clk]
set_input_delay -clock dram_ck -max [expr {5.5 + 2*$sg_board_ns}] [get_ports {dram_dq[*]}]
set_input_delay -clock dram_ck -min 2.5 [get_ports {dram_dq[*]}]
# clk_cap at 9.115 ns samples the word launched by the PREVIOUS dram_ck edge.
set sg_capck [get_clocks {*syspll*general[2]*divclk}]
set_multicycle_path -setup -end 2 -from [get_clocks dram_ck] -to $sg_capck
set_multicycle_path -hold -end 1 -from [get_clocks dram_ck] -to $sg_capck
set sg_dram_out [get_ports {dram_a[*] dram_ba[*] dram_dqm[*] dram_dq[*] dram_ras_n dram_cas_n dram_we_n}]
set_output_delay -clock dram_ck -max [expr {2.0 + $sg_board_ns}] $sg_dram_out
set_output_delay -clock dram_ck -min -1.0 $sg_dram_out

# --- Asynchronous SRAM read loop: clock-to-pad + tAA(55) + board + pad-to-register ---
# Only the SUM of the two halves matters. The 8 ns split is a first estimate;
# rebalance it from the first fit with p077_sram_loop.tcl.
set sg_sram_out_ns 8.6
set sg_sram_in_ns [expr {$sg_sram_read_cycles*$sg_sys_ns - 55.0 - 2*$sg_board_ns - $sg_sram_out_ns}]
set_max_delay -to [get_ports {sram_a[*] sram_dq[*] sram_oe_n sram_we_n sram_ub_n sram_lb_n}] $sg_sram_out_ns
set_min_delay -to [get_ports {sram_a[*] sram_dq[*] sram_oe_n sram_we_n sram_ub_n sram_lb_n}] 0.0
set_max_delay -from [get_ports {sram_dq[*]}] $sg_sram_in_ns
set_min_delay -from [get_ports {sram_dq[*]}] 0.0
puts "P077 SRAM read loop out=$sg_sram_out_ns in=$sg_sram_in_ns cycles=$sg_sram_read_cycles"

# --- Reset release into local synchronizers (async clear/preset pins only) ---
# Audio registers are included because their D inputs equal the reset value
# until aud_run/sys_run has released. Data paths stay timed.
foreach sg_r {
 spacegun_pocket_video:video|sr[*]
 spacegun_pocket_video:video|vr[*]
 spacegun_pocket_controls:controls|h_reset[*]
 spacegun_pocket_controls:controls|s_reset[*]
 spacegun_pocket_audio:audio|*
} {
 set sg_leaf [lindex [split $sg_r |] 1]
 set sg_inst [lindex [split [lindex [split $sg_r |] 0] :] 1]
 set sg_p [get_pins -nowarn -compatibility_mode "*|$sg_inst|$sg_leaf|clrn"]
 puts "P077 reset release $sg_r pins=[get_collection_size $sg_p]"
 if {[get_collection_size $sg_p] == 0} {
  post_message -type critical_warning "P077 reset release found no pins: $sg_r"
 } else { set_false_path -to $sg_p }
}

# --- NVRAM snapshot: LUT RAM written by clk_sys, read by the host only after ACK ---
set sg_snap [get_registers -nowarn {*snapshot_words*}]
puts "P077 NVRAM snapshot registers=[get_collection_size $sg_snap]"
if {[get_collection_size $sg_snap] == 0} {
 post_message -type critical_warning "P077 NVRAM snapshot registers not found"
} else { set_max_delay -from $sg_snap -to [get_clocks clk_74a] 13.0 }

# --- JT12 phase generator: its registers and all these sources are enabled only
# by clk_en, at most once per 24 clk_sys. (lfo_mod is also cleared when the CPU
# turns the LFO off; at worst one phase step is wrong at that moment.) ---
set sg_pg [get_registers -nowarn {*|jt12_pg:u_pg|*}]
set sg_pgsrc $sg_pg
foreach sg_r {jt12_reg:u_reg|cur_op* jt12_reg:u_reg|cur_ch* jt12_reg:u_reg|effect_q* jt12_reg:u_reg|fnum?_q* jt12_reg:u_reg|block?_q* jt12_reg_ch:u_regch|block* jt12_reg_ch:u_regch|fnum* jt12_reg_ch:u_regch|pms* jt12_csr:*|* jt12_lfo:*|lfo_mod* jt12_eg:u_eg|pg_rst_II*} {
 set sg_c [get_registers -nowarn "*|$sg_r"]
 puts "P077 PG source $sg_r registers=[get_collection_size $sg_c]"
 if {[get_collection_size $sg_c]} {set sg_pgsrc [add_to_collection $sg_pgsrc $sg_c]}
}
puts "P077 phase generator registers=[get_collection_size $sg_pg]"
if {[get_collection_size $sg_pg] == 0} {
 post_message -type critical_warning "P077 phase generator registers not found"
} else {
 set_multicycle_path -setup -from $sg_pgsrc -to $sg_pg 2
 set_multicycle_path -hold -from $sg_pgsrc -to $sg_pg 1
}
