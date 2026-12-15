# P008 actual APF host-command stress qualification
Date: 2026-12-10

Adds synthetic testbench tb_apf_two_slot_rapid_commands.sv to verify the P006 restart fix using the existing locally installed APF command-handler RTL (behavioral data-table simulation stub). No protected donor source or game data is copied into this snapshot.

The new harness loads two differently sized synthetic assets, denies invalid/partial loads and early run, checks status and read integrity, then sends actual reset-entry/exit commands back-to-back while the deliberately slow core clock delays the asynchronous stop acknowledgement. It requires a genuine inactive interval, resumed active state and intact loaded words. A further reset-entry/exit/entry sequence must cancel the pending restart until the next valid exit.

Negative control: with the pre-P006 adapter from commit 8d43944, simulation timed out waiting for active=1 (exit 1). Current adapter passed both byte orders at bridge half-period 5 ns and core half-periods 101 ns and 151 ns. Four additional HDL simulations. Full regression: 138 Python tests, 30 HDL simulations and 61/61 overall compile/test checks passed on owner Windows PC using Icarus; receipt P008_PLATFORM_REGRESSION.json retained locally.

These stress ratios are illustrative, not validated arcade/Pocket operating clocks. CDC recovery/removal, metastability, real APF firmware behavior, timing closure, integrated game hardware, essential upstream licence clarification and original data provenance remain release gates. No playable core, Quartus job or distribution package was created. Issues #32 and #4 remained open with no replies at the checkpoint.
