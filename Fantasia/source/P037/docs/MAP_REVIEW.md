# P004/P005 MAP review evidence
No synthesis, fit, STA, or bitstream invocation by this audit. Source locks remain unchanged.

## Static dependency and pin audit
Run tools/review_map_p004_static.py in P004 (P005 equivalent tools/review_map_p005_static.py). Both verified all 52 exact source lock entries. 51 are transitive QSF/QIP/HDL/init/SDC dependencies. The unused locked file is apf/build_id_gen.tcl, intentionally not called while PRE_FLOW is disabled. The traversal checked recursive QIP [file join $::quartus(qip_path)] references and literal HDL readmem/init_file paths relative to project; only the installed vendor IP library remains external. 37 HDL files are present and locked. Post-MAP-specific constraint discovery file intentionally absent from MAP-only candidates.
224 expanded APF top-level I/O bits mapped one-to-one to 224 distinct package pins; no duplicates, extras or missing locations. Every I/O has a defined IO_STANDARD. Exact location and I/O standard sets match preserved Qix APF reference. This is static coverage, not physical electrical validation or an actual pin fit.
Results: verification/postmap_p004_static_audit.json or verification/postmap_p005_static_audit.json.

## Terminal P004 failure
P004 first one-shot attempt did not start Quartus due a busy lease transaction. A subsequent admitted attempt started vendor PID 27864 and terminal receipt at 18:06:16 shows exit code 3. Exact locked report and summary show:
- Critical Warning 10237 at expro02_pocket_psram_phy.sv:117
- Error 10818 at line 123: cannot infer register rsp
- Error 10822 (clock edge register implementation)
- Error 12152 (PSRAM ps0 hierarchy elaboration)
Root cause in source: async-reset always block at line116 performs unconditional rsp<=0 before testing local_reset. Move default assignment into reset/non-reset branches in a fresh source-locked candidate, preserving pulse semantics, and run targeted stopped-clock reset and normal/burst tests. A source sweep found no other such pre-reset unconditional assignments in the current new RTL files; vendor compatibility still requires actual MAP.
Four 10999 warnings in retained B96 baz_history_line_sparse lane0..3 (4x64x10 logical bits) are separate RAM inference warnings. Inspect resource use after successful MAP; not grounds to claim failed mapping or to edit retained source prematurely.

## Report reader
tools/review_map_p004_report.py is parameterized for any candidate name and explicitly provided SHA-256 of exact source lock. P004 default requires:
python -B tools/review_map_p004_report.py
For P005:
python -B tools/review_map_p004_report.py --candidate P005 --source-sha256 77120f5e3b355e1d47562f463903318349fb3dda7dee81d7ccfdfd150a6d3e12
Run from candidate root. It requires terminal vendor observed receipt (state complete or failed, vendor_started+vendor_exit_observed true) and the same compiler hash, stage MAP and source lock. It validates each locked input and freshness of map.rpt/map.summary, checks the report/summary/receipt status, re-hashes all report/receipt outputs for consistency, and explicitly refuses to read partial reports (exit 2). It never invokes Quartus, never permits fitting/assembly, and never changes locked source. Output verification/postmap_<candidate>_review.json.
Parser verified on actual Quartus 17 OutRunners successful comparator as parser fixture only: 475 hierarchy rows, 96 RAM rows, 2 PLL parameter tables. Its unrelated resource counts are not EXPRO02 measurements. Fixture tagged PARSER_FIXTURE_ONLY_NOT_EXPRO02_EVIDENCE.

Review the summary, resource usage table, hierarchy (self counts inside parentheses; inclusive parents cannot be summed), RAM summary logical dimensions/size and memory-type declarations, requested PLL parameters, exact source files read, warnings and critical diagnostics. Actual M10K counts require post-fit resource/physical packing. RAM table count is logical instances, not physical M10K block count. Per-row standalone rectangular estimate assumes legal width/depth geometry (max 20 bits true dual, max 40 bits simple dual/single/ROM) and does NOT account for byte-enable, dual-port width constraints, mixed-port fit, packing, replication, MLAB selection, or ALM/FF fallback. AUTO scenario is a conditional all-AUTO-as-M10K model. Do not treat it as fit estimate guarantee. Aggregate bits/10240 is only a bits-equivalent. Compare ALM estimate to target 18,480; warn if exceeds capacity. Record both PLL summary and usage table because the tool may report different logical output versus device totals; actual PLL frequencies, phase, clock names and placement require mapping/STA discovery. Do not add any constraints by this script. No fit qualification or timing qualification on MAP success alone.
