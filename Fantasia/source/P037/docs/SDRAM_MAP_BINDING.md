# SDRAM mapped clock binding discovery (P004, deferred)

## Current evidence

P004 MAP failed in PSRAM register inference (10818/10822), so its timing netlist is not trusted and **no P004 clock binding is activated or claimed**. P004's actual ap_core.map.rpt contains the elaborated hierarchy:
- core_top:ic|expro02_pocket_clocks:clocks|altera_pll:game_pll
- core_top:ic|expro02_pocket_sdram:sdram|expro02_pocket_sdram_external:u_ext|expro02_pocket_sdram_engine:u_sdram

This does **not** establish the mapped TimeQuest clock names. A successful successor MAP is required before doing a read-only timing-netlist discovery. Avoid running FIT/STA on this failed candidate.

Current RTL expro02_pocket_clocks.sv maps game_pll output index 0 to system (0ps), index 1 to capture (5208ps), index 2 to memory (10417ps), all requested 48 MHz. Clock source 74.25 MHz. Nominal versus real output frequencies and phase quantization need live mapped audit. Audio PLL is separate and must never be selected as a memory clock. P058 Seta's actual diagnostic "P058_PHYSICAL_MAPPED.log" demonstrates the Quartus 17 clock name style ic|clocks|pll|general[i].gpll~PLL_OUTPUT_COUNTER|divclk, including numeric counter indices and derived phase; P004 "game_pll" replaces the actual Seta instance name "pll" by observed RTL/MAP hierarchy, but clock names not guessed as a binding. Seta uses same tool family and part type; its 96 MHz PLL phases are not applicable to P004.

## TimeQuest 17 compatibility audit

The existing candidate SDC's commands are supported in the local Seta P058 physical timing example (p035_physical_memory_trial.sdc): foreach_in_collection, get_clock_info -name/-period/-waveform/-targets, get_register_info -name, get_node_info -clock_edges/-name, get_edge_info -src, create_generated_clock -master_clock/-source/-divide_by, set_input_delay/set_output_delay min/max. See the prior successful P058 mapped report, not merely a script assertion. Seta P035 tests/p031_mapped_clock_discovery.tcl shows its actual diagnostic sequence project_open, create_timing_netlist -post_map, derive_pll_clocks, derive_clock_uncertainty, update_timing_netlist. It also prints live clock waveforms and -nreg_pos.

Risk: the P004 candidate procedure's get_clocks -nowarn $name selector may interpret special brackets. The discovery helper compares exact clock object IDs/names using foreach_in_collection and then validates the locked SDC selector independently. If either resolves zero, multiple, or another clock, do not change P004; make a reviewed successor change to candidate procedure using exact collection IDs and repeat audit. Seta used actual clock IDs in get_clock_info calls; if P004 reports a collection-vs-ID API mismatch, likewise use the exact ID idiom in successor only. Do not hide the issue by choosing the first wildcard clock or inventing a virtual output clock.

## Deferred, read-only helper

tools/find_p004_pll_clock_names.tcl is staged as procedures only (no tool launch, no timing netlist creation, no changes, no auto-run). After a **separately authorized** read-only successful MAP timing-netlist session with the APF base clocks, derive_pll_clocks and update_timing_netlist, source the helper and call expro02_discover_p004_sdram. It prints every actual clock name/period/waveform, allows only the precise game_pll chain/indices, checks each unique target, tests existing candidate clock-selector resolution, validates requested phases, and walks unique observed clock-parent edges from dram_clk and all 16 dq_cap/16 dq_in mapped registers. If exact hierarchy changes or clock graph is unavailable/ambiguous, the helper errors; investigate actual netlist evidence instead of widening timing exceptions. It prints an expro02_sdram_timing invocation only upon passing these checks; it never applies this invocation or writes verification/MAPPED_CLOCK_NAMES_AND_CDC.tcl. The latter file's existence activates staged SDRAM/PSRAM/CDC timing procedures in core constraints and P004 MAP one-shot explicitly forbids it. A new candidate lock and separate authorization are required before FIT/STA.

## Physical assumptions and further audit

- TimeQuest derived clocks must show actual requested 0/90/180-related waveforms within existing candidate tolerance; any deviation requires revised Pocket phase-specific pin simulation and reviewed constraints. Ideal external-launch to CAP edge spacing is ~15.625 ns at the nominal 48 MHz phases.
- The candidate's pin delays (in max8/min2.5, out max3/min-2 ns) are the datasheet CL2 values plus **unmeasured** conservative PCB trace bound, not closed or measured board timing. No false paths, multicycle paths, or global clock-group exception.
- Confirm generated forwarded clock physically driven by observed MEM PLL target rather than a virtual clock; actual post-fit target routing, setup/hold all corners, DQ bidirectional/OE release, reset recovery/removal, related CAP-to-SYS capture and exact data paths are still outstanding. The discovery helper only audits clock graph/endpoint identity; a positive return is not data-path proof or final signoff. Re-check exact mapped stages after FIT; reject missing/altered DQ capture path and any unconstrained memory pin.
- Read-only work completed without a Quartus launch, without modifying locked P004 files, and without creating an active mapped binding file.


## Local Tcl fixture (no Quartus)

Python tkinter Tcl 8.6.15 successfully sources the helper. tools/test_find_p004_pll_clock_names.py mocks only the TimeQuest API surface and tests procedure control flow: exact fixture accepted; wrong phase, duplicate Clock0, unresolved exact selector, CAP graph driven by wrong clock, and missing dq_cap bit are all rejected. This is a syntax/control-flow fixture, not evidence of actual TimeQuest endpoint names, real mapped timing, or vendor API execution. P005 is the next candidate (only PSRAM register reset syntax changed); use this helper on successful P005 or reviewed successor netlist only. Current P004 lock was reverified after adding the unrelated helper/docs.
