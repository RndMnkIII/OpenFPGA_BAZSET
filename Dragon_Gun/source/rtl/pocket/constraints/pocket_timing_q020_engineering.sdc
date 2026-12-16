# Q020 RESEARCH ONLY, NEVER SELECT AUTOMATICALLY.
# Optional subset of measured rgray duplicates, actual collection subtraction.
# Runtime retry03, mapped/postfit exact endpoints, board and timing evidence required.
# Forwarded clock portion; exact CDC research follows.
# Q020 forwarded clock research proposal; NOT physically qualified.
# Q006 fitter 332110 identified PLL bank output 0 (10.416ns, zero phase);
# bank output 1 is capture at +2.5ns. CPU/SYS clocks remain related.
# Preserve Q006 provisional I/O numbers until independent board review.
foreach dg_ref {clk_74a clk_74b spi_clk} {
    set dg_refport [get_ports $dg_ref]
    if {[get_collection_size $dg_refport] != 1} {
        error "DG reference port mismatch: $dg_ref"
    }
    create_clock -name $dg_ref -period 13.468013 $dg_refport
}
derive_pll_clocks

# Q020 research proposal: exact derived clock object, not a post-fit wildcard.
# Fail closed in post-map preflight if these physical targets are not yet visible.
set dg_bank_name {clocks|pll_bank|general[0].gpll~PLL_OUTPUT_COUNTER|divclk}
set dg_capture_name {clocks|pll_bank|general[1].gpll~PLL_OUTPUT_COUNTER|divclk}
set dg_bank_count 0
set dg_capture_count 0
foreach_in_collection dg_c [get_clocks *] {
    set dg_n [get_clock_info -name $dg_c]
    if {$dg_n eq $dg_bank_name} {
        incr dg_bank_count
        set dg_bank_clock $dg_c
    }
    if {$dg_n eq $dg_capture_name} {
        incr dg_capture_count
        set dg_capture_clock $dg_c
    }
}
if {$dg_bank_count != 1 || $dg_capture_count != 1} {
    error "Q020 prefit bank/capture clock cardinality mismatch"
}
foreach dg_c [list $dg_bank_clock $dg_capture_clock] {
    if {abs([get_clock_info -period $dg_c] - 10.416) > 0.02} {
        error "Q020 bank/capture period mismatch"
    }
}
set dg_sd_src [get_clock_info -targets $dg_bank_clock]
set dg_sd_port [get_ports dram_clk]
if {[get_collection_size $dg_sd_src] != 1 || [get_collection_size $dg_sd_port] != 1} {
    error "Q020 forwarded clock target cardinality mismatch"
}
foreach_in_collection dg_pin $dg_sd_src {
    set dg_pin_name [get_pin_info -name $dg_pin]
    if {$dg_pin_name ne $dg_bank_name} {
        error "Q020 unexpected bank target: $dg_pin_name"
    }
    puts "Q020 BANK_SOURCE=$dg_pin_name"
}


# Count all physical interface bits before applying any external I/O timing.
set dg_sd_out [get_ports {dram_a[*] dram_ba[*] dram_cke dram_dqm[*] dram_dq[*] dram_ras_n dram_cas_n dram_we_n}]
set dg_sd_in [get_ports {dram_dq[*]}]
if {[get_collection_size $dg_sd_out] != 37 || [get_collection_size $dg_sd_in] != 16} {
    error "DG SDRAM I/O collection mismatch"
}
create_generated_clock -name dram_clk -source $dg_sd_src -divide_by 1 -invert $dg_sd_port
set dg_sd_clock [get_clocks dram_clk]
if {[get_collection_size $dg_sd_clock] != 1} {
    error "DG SDRAM generated clock collection mismatch"
}
puts "DG SDRAM clocks=[get_collection_size $dg_sd_clock] outputs=[get_collection_size $dg_sd_out] inputs=[get_collection_size $dg_sd_in]"

# Existing candidate numbers only, not validated chip/board margins.
set_output_delay -clock $dg_sd_clock -max 1.5 $dg_sd_out
set_output_delay -clock $dg_sd_clock -min -1.0 -add_delay $dg_sd_out
set_input_delay -clock $dg_sd_clock -min 2.5 $dg_sd_in
set_input_delay -clock $dg_sd_clock -max 5.5 -add_delay $dg_sd_in

# Must occur after all generated clocks exist. No blanket asynchronous clock
# groups, multicycle waivers or broad false paths. Remaining CDC bundles,
# synchronizer stages, asynchronous banks, scaler, audio, SPI and PLL reset
# must independently pass physical timing/coverage review.
derive_clock_uncertainty


# Q016 diagnostic-only audio FIFO timing candidate. Not selected by any QSF.
# Q015 source and fit unchanged. Use ONLY after review with explicit STA.
# Measured Q015 hold padding: ~99.538 ns estimated on each source Gray bit.
# These eight first-stage paths are asynchronous. Preserve all second-stage
# and same-domain timing; bound inter-bit skew separately and fail closed
# on any absent or unexpected target.

proc dg_q016_gray_bus {leaf} {
    set hier {dg_pocket_apf_audio:audio|dg_pocket_audio_cdc:fifo|}
    # Quartus17 sta.cmds.hlp describes remove_from_collection as returning
    # an actual collection; foreach_in_collection yields IDs, not collections.
    # Get full actual names, get a second duplicate-only collection, verify
    # both before subtracting, then verify the canonical result independently.
    set all [get_registers -nowarn "${hier}${leaf}*"]
    set expected {}
    for {set bit 0} {$bit < 4} {incr bit} {
        lappend expected [format {%s%s[%d]} $hier $leaf $bit]
    }
    set duplicates {}
    if {$leaf eq "rgray"} {
        foreach bit {2 3} {lappend duplicates [format {%srgray[%d]~DUPLICATE} $hier $bit]}
    }
    set allow [concat $expected $duplicates]
    set seen {}
    foreach_in_collection obj $all {
        lappend seen [get_register_info -name $obj]
    }
    set observedDup {}
    if {[llength $seen] != [llength [lsort -unique $seen]]} {error "Q020 repeated register names"}
    foreach name $seen {
        if {[lsearch -exact $allow $name] < 0} {error "Q020 unexpected register $name"}
        if {[lsearch -exact $duplicates $name] >= 0} {lappend observedDup $name}
    }
    if {[lsort $seen] ne [lsort [concat $expected $observedDup]]} {error "Q020 canonical register set mismatch $leaf"}
    set regs $all
    if {[llength $observedDup] > 0} {
        set dupeRegs [get_registers -nowarn "${hier}${leaf}*~DUPLICATE"]
        set actualDup {}
        foreach_in_collection obj $dupeRegs {
            lappend actualDup [get_register_info -name $obj]
        }
        if {[get_collection_size $dupeRegs] != [llength $observedDup] ||
            [lsort $actualDup] ne [lsort $observedDup]} {
            error "Q016 retry03 duplicate-only collection mismatch: $actualDup expected=$observedDup"
        }
        puts "Q016 GRAY RETRY03 duplicate collection EXCLUDED names=$actualDup"
        set regs [remove_from_collection $all $dupeRegs]
    }
    set check {}
    foreach_in_collection reg $regs {
        lappend check [get_register_info -name $reg]
    }
    if {[get_collection_size $regs] != 4 ||
        [lsort $check] ne [lsort $expected]} {
        error "Q016 retry03 canonical collection verification failed: $check expected=$expected"
    }
    puts "Q016 GRAY ENDPOINTS $leaf count=4 names=$check"
    return $regs
}
# Read all six buses so that the physical stage-2 chains are verified present,
# but do not use stage-2 signals in any exception.
set dg_q016_wgray [dg_q016_gray_bus wgray]
set dg_q016_ws1 [dg_q016_gray_bus ws1]
set dg_q016_ws2 [dg_q016_gray_bus ws2]
set dg_q016_rgray [dg_q016_gray_bus rgray]
set dg_q016_rs1 [dg_q016_gray_bus rs1]
set dg_q016_rs2 [dg_q016_gray_bus rs2]

# Quartus 17 documented set_max_delay/set_min_delay override setup/hold
# edge relationships but retain clock-network delay. 10 ns is deliberately
# stricter than both source periods, preserving Gray transition ordering.
# -5 ns is a provisional signed clock-latency allowance (measured worst
# clock skew magnitude ~2.4 ns). It avoids fictitious synchronous hold
# padding, not a relaxation of intra-domain hold. 5 ns maximum skew is
# independently checked over each complete four-bit bus. No false paths:
# Quartus 17 set_max_skew obeys false path exceptions.
foreach {label src dst} [list write $dg_q016_wgray $dg_q016_ws1 read $dg_q016_rgray $dg_q016_rs1] {
    set_max_delay -from $src -to $dst 10.000
    set_min_delay -from $src -to $dst -5.000
    set_max_skew -from $src -to $dst 5.000
    puts "Q016 GRAY CONSTRAINT $label source=4 target=4 max=10ns min=-5ns skew=5ns"
}
# Postfit review must report each of the 8 first-stage paths on each model,
# plus report_max_skew and unchanged timing ws1->ws2 / rs1->rs2. This is
# not a closure claim and deliberately does not touch other CDC domains.


# Q016 failed-route diagnostic extension, lane 0 held SDRAM write payload only.
# Standalone SDC FRAGMENT; apply after clocks are defined in a NEW diagnostic
# SDC copy (e.g. append to pocket_timing_forwarded_q016_audio_diag.sdc).
# Do NOT source from production QSF until exact endpoint/path post-fit review.
# No blanket clock groups/false paths, no stage2/reset/pin exceptions.
#
# Fitter Q016 Error 170143, failed signal:
#   dg_pocket_bank_cdc:bank_cross|dg_pocket_bank_cdc_lane:lane[0].cdc|request_hold[45]
# Q015/Q016 normal bank_cdc packs {write,addr[24:0],words[2:0],wdata[63:0],mask[7:0]}.
# Thus [45] is wdata[37], SDRAM word lane 2 bit5. Compact Q013 sd_adapter
# holds wdata until controller completion, selects native_wdata=wdata[lane*16+:16].
# banks.sd captures arb_din_selected into din_r at grant, not earlier.
# Expected paths request_hold[8+n] -> din_r[n%16], 64 total data-bit paths.
# Exact generated names below are RTL-derived expected names; Q016 failed
# routing, so physical register counts/connectivity must be verified in Q015
# existing placed fit and again in candidate post-fit before use.

proc dg_q016_lane0_exact_reg {query expected} {
    # Quartus 17 get_registers uses Tcl wildcard matching; literal brackets
    # in generated index names are matched by ?, then verified byte-for-byte.
    # Default get_registers includes duplicated regs: reject unreviewed duplicates.
    set regs [get_registers -nowarn $query]
    if {[get_collection_size $regs] != 1} {
        error "Q016 lane0 register missing or duplicated: $expected count=[get_collection_size $regs]"
    }
    foreach_in_collection reg $regs {
        set actual [get_register_info -name $reg]
        if {$actual ne $expected} {
            error "Q016 lane0 exact register mismatch: expected=$expected actual=$actual"
        }
    }
    return $regs
}

set dg_l0_src_hier {dg_pocket_bank_cdc:bank_cross|dg_pocket_bank_cdc_lane:lane[0].cdc|}
set dg_l0_src_query {dg_pocket_bank_cdc:bank_cross|dg_pocket_bank_cdc_lane:lane?0?.cdc|}
set dg_l0_dst_hier {dg_pocket_native_banks:banks|kaneko_sdram:sd|}

# Constrain only the held WRITE DATA (not addr, words, mask, control).
# Verify all source/target names BEFORE applying any constraint.
for {set n 0} {$n < 64} {incr n} {
    set i [expr {$n + 8}]
    set expected [format {%srequest_hold[%d]} $dg_l0_src_hier $i]
    set query    [format {%srequest_hold?%d?} $dg_l0_src_query $i]
    set dg_l0_src($n) [dg_q016_lane0_exact_reg $query $expected]
    if {$n == 0} {set dg_l0_src_bus $dg_l0_src($n)} else {
        set dg_l0_src_bus [add_to_collection $dg_l0_src_bus $dg_l0_src($n)]
    }
}
for {set n 0} {$n < 16} {incr n} {
    set expected [format {%sdin_r[%d]} $dg_l0_dst_hier $n]
    set query    [format {%sdin_r?%d?} $dg_l0_dst_hier $n]
    set dg_l0_dst($n) [dg_q016_lane0_exact_reg $query $expected]
    if {$n == 0} {set dg_l0_dst_bus $dg_l0_dst($n)} else {
        set dg_l0_dst_bus [add_to_collection $dg_l0_dst_bus $dg_l0_dst($n)]
    }
}
if {[get_collection_size $dg_l0_src_bus] != 64 || [get_collection_size $dg_l0_dst_bus] != 16} {
    error "Q016 lane0 held write data collection count mismatch"
}

# Earliest bank controller request: source payload+toggle launch, D1/D2
# req synchronizer, D3 enter settle, D4 bank_req assert, D5 adapter captures,
# ISSUE/BACK then controller grant. Source cannot overwrite until completion,
# ack synchronization and source rearm. Two 10.416ns periods less 2ns guard
# (18.832ns), substantially earlier than real data capture, is a provisional
# upper bound. Min -5ns is a provisional signed clock-latency allowance:
# Q015 cross-domain hold skew up to 2.780ns in reviewed slow paths. It is
# NOT a physical negative delay, an intra-domain waiver or release approval.
# Quartus 17 max/min includes clock network delay; measure actual arrivals.
# Apply exact bit mapping only, not Cartesian endpoint constraints.
for {set n 0} {$n < 64} {incr n} {
    set b [expr {$n % 16}]
    set_max_delay -from $dg_l0_src($n) -to $dg_l0_dst($b) 18.832
    set_min_delay -from $dg_l0_src($n) -to $dg_l0_dst($b) -5.000
}
# Whole-bus skew independently bounded across actual paths retained. Since
# this is a held-data bus, each alternative source word also needs bounded
# arrival. Half bank clock period provisional; verify actual max_skew report.
set_max_skew -from $dg_l0_src_bus -to $dg_l0_dst_bus 5.208
puts "Q016 lane0 held SDRAM DATA diagnostics: 64 source bits ->16 sinks, exact modulo16 mapping, max=18.832ns min=-5ns skew=5.208ns"

# Required diagnostic evidence in every corner:
# 1. Exactly 64 existing data path pairs as mapped; no extra reachable
#    sinks or differing bit maps. Specifically request_hold[45] -> din_r[5].
# 2. report_timing each pair (setup/hold) and report_max_skew across bus.
# 3. Actual datapath delays meet guarded capture budget; source payload stable
#    across request/ack/adapter grants/reset. Stage2 synchronizers untouched.
# 4. If missing, extra, duplicate, differently named or differently connected
#    endpoints, stop and inspect exact fitter netlist; never broaden glob.
# 5. No change to address/mask/other bank paths or physical I/O timing.
