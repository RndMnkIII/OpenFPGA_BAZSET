# Q205 release build
The exact Q205 user-tested bitstream was preserved; no recompilation.
The source manifest records 195 files. The fitted QSF hash differs from the original manifest by the recorded physical preflight changes; original_candidate.qsf preserves the preflight file, while source/ contains the fitted project configuration.
Quartus source entry: source/DragonGunPocket_P007_Q025_bankb48.qpf. Use the actual fitted QSF and included RTL/SDC; do not change clocks or timing exceptions to conceal violations.
Timing gate: four corners, 124 checks, WNS +0.055 ns, hold +0.109 ns, 15,840/18,480 ALM, 302/308 M10K, 43/66 DSP. See evidence/. The owner reported successful Pocket testing; specific regional board tests were not independently recorded. The timing report does not itself establish external async-board margins. This release was owner-authorized following the hardware test.
ROM builder: see ROM_BUILDER_GUIDE.md. Source and manager adapter in tools/. Both US and Japan output digest parity independently verified on local owned inputs; no ROM files or DVI lookup bytes included.

The separate engineering release-plan gate requires per-test hardware artifacts for both regions; those remain undocumented. This package uses the owner-authorized tested build and does not assert that full independent board-signoff gate passed.
