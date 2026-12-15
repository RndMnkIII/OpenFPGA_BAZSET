# P004 qualification and source review
Date: 2026-12-10

## Offline asset-builder backend
Added `verification/offline_asset_builder.py`; it accepts a local, trusted schema-1 JSON manifest and a user-provided ZIP. It checks size and SHA-256 for every member, writes verified data in manifest order, stages output in the destination filesystem, refuses overwrite and reports output size and digest. No game-specific manifest, ROM bytes, source extraction or download endpoints are included. This is a backend prototype, not the final branded ROM Builder GUI.

Synthetic-only tests: 67/67 Python regressions (59 prior + 8 new); all 14 HDL simulations and 29/29 total compile/test checks passed, including both endian cases of the locally installed APF host-command handler. Receipt: P004_PLATFORM_REGRESSION.json. No Quartus work started or stopped.

## Upstream source licensing screen
Repository: https://github.com/MiSTer-devel/Arcade-Astrocade_MiSTer (master inspected 2026-12-10).
GitHub repository metadata returned no repository-wide license; the root listing had no LICENSE or COPYING file. This does not negate individual file licenses.
The top-level Arcade-Astrocade.sv header is GPL-2.0-or-later. bally.vhd, bally_addr.vhd, bally_io.vhd and bally_data.vhd have MikeJ BSD-style source/synthesized redistribution notices. T80.vhd has BSD-style notices from Sorgelig and Daniel Wallner. sc01a.vhd identifies shufps BSD-3-Clause and MAME/Olivier Galibert origins. No explicit notice was located in the first 50 lines of votrax_sound.vhd.

Additional header screening (first 35 lines; these are **not** final legal or provenance determinations; a missing header does not prove a file is unlicensed):
| File | Blob SHA | Header observation |
| --- | --- | --- |
| `rtl/bally_col_pal.vhd` | `656edb70a8104609d6ef0d2af59af473f927c592` | BSD-style header |
| `rtl/bally_lamps.vhd` | `45b65dbdb2edf1d5d1eb5b0c91513b27256473b2` | no explicit license located in first 35 lines |
| `rtl/bally_pattern.vhd` | `bf6e4e1f446f5e2cae5218afc68a3da365026d83` | no explicit license located in first 35 lines |
| `rtl/bally_rams.vhd` | `714bfcbb9d26f2e480593d6063c157a931b0c2c7` | BSD-style header |
| `rtl/bally_rc_filter.vhd` | `612fafc99f58d4dd3e355a83db220192a6f29ffa` | no explicit license located in first 35 lines |
| `rtl/bally_sparkle.vhd` | `f9a560c038076292d69fba343d4b1cfa9b9c2155` | no explicit license located in first 35 lines |
| `rtl/bally_starpos.vhd` | `a464e04ae6aa2249c14024cb2d372b69eb53e624` | no explicit license located in first 35 lines |
| `rtl/bram.vhd` | `241b69fff4c5d2a7774e354b5635aac836b9436b` | no explicit license located in first 35 lines |
| `rtl/freeplay.vhd` | `ff432fa4075e15f0abe5f2612b9d2d294b2bf22b` | no explicit license located in first 35 lines |
| `rtl/hiscore.v` | `aa365e3c0c44c0ffe1c4871c268a980c962966ba` | GPL header |
| `rtl/nvram.v` | `f42f70906850368c520dc38aa790e428a7d2a281` | GPL header |
| `rtl/pause.v` | `586b73bd366b3bb6d3ccf3e37c2bfb32ad5ea1b2` | GPL header |
| `rtl/sc01a/f1_rom.vhd` | `89f05524bd477bdc54c168fc84944dd63a255571` | no explicit license located in first 35 lines |
| `rtl/sc01a/f2n_rom.vhd` | `0c82f26f69748d5ec389043ba2ad4e2af646460c` | no explicit license located in first 35 lines |
| `rtl/sc01a/f2v_rom.vhd` | `c0d028f9e15fc6d5e969ace064d22409e4691505` | no explicit license located in first 35 lines |
| `rtl/sc01a/f3_rom.vhd` | `2e0cc07a204d9215d9044a9e447311c67dbe69a2` | no explicit license located in first 35 lines |
| `rtl/sc01a/f4_rom.vhd` | `1d2814bdbd3cc169fe31173af7adff053cda8a63` | no explicit license located in first 35 lines |
| `rtl/sc01a/fn_rom.vhd` | `70da59a304aaeef52da970865ef1234e34504ae3` | no explicit license located in first 35 lines |
| `rtl/sc01a/fx_rom.vhd` | `c7fa8cb48b82de15dd8001a62a23e4a0a7cbc62b` | no explicit license located in first 35 lines |
| `rtl/sc01a/iir_filter_slow.vhd` | `201b18de825506b580367931eb110f0aa2848c39` | BSD-style header |
| `rtl/sc01a/sc01_rom.vhd` | `69e39cba6669f5085507265b3351c7eac84e9d51` | no explicit license located in first 35 lines |
| `rtl/sc01a/sc01a_coeff_scales_pkg.vhd` | `6b4a2fd213c411a40a6199baf1dd30de4dbf6cb6` | no explicit license located in first 35 lines |
| `rtl/sc01a/sc01a_filter.vhd` | `e0bf74fc8dfb1ab05e12965883dae198e0a0a407` | BSD-style header |
| `rtl/sc01a/sc01a_resamp.vhd` | `7dea3a42359695e9bb7c51794f0341a0949e2022` | BSD-style header |
| `rtl/sc01a/sc01a_rom.vhd` | `0c9faa5ba948befba9a8fa78f6bc283aaca74ab6` | no explicit license located in first 35 lines |
| `rtl/second_order_dac.v` | `7fe89b1e9a250168e0a338fc8f82b45c2869b872` | other notice |
| `rtl/T80/T80_ALU.vhd` | `a9438aedb99ba365c9051c38c41bb89a50bbe245` | BSD-style header |
| `rtl/T80/T80_MCode.vhd` | `f5312bd65bf55d80bf965ef7b24e28cbd0086cdc` | BSD-style header |
| `rtl/T80/T80_Reg.vhd` | `e7e86454c36da39f42612d83c5759f7460f21db5` | BSD-style header |
| `rtl/T80/T80pa.vhd` | `c09f15ae8bad36be1c2093a4a2c5770880dc18e0` | BSD-style header |
| `rtl/T80/T80s.vhd` | `dc1ee6d85f0050faf083a11c14a8de2fdb82f48a` | BSD-style header |

The SC-01 tables require independent asset provenance review regardless of the surrounding RTL license. Do not embed uncertain-provenance game or chip data in source, RBF, builder resources or ZIPs. Explicit permissions/provenance and complete notices are required before distributing the applicable components.

## Release gates
No actual arcade hardware or game ROM has been integrated; this is generic platform verification only. Full integration, authentic game/speech/video verification, final builder manifest, Quartus fitting/timing and physical Pocket test still outstanding. The first RBF must pass those gates before publication.
