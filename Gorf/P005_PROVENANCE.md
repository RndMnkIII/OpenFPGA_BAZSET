# P005 upstream provenance and permission checkpoint
Date: 2026-12-10

Pinned arcade source: https://github.com/MiSTer-devel/Arcade-Astrocade_MiSTer/tree/c56e5bd3b592ddcaf8283b3d7443f66f900881cc

## Corrections to previous preliminary asset classification
The Votrax upstream README explicitly differentiates generated fixed-point filter coefficients from phoneme ROM contents: https://github.com/shufps/votrax-sc01a-vhdl.
The coefficient generator tools/gen_votrax_roms.cpp was inspected for file I/O; all nine fopen calls open output files in write mode, not raw speech ROM input. The filter tables (f1, f2n, f2v, f3, f4, fn, fx and scale package) are described as generated. They are *not automatically classified as dumped chip ROM*. Their generator and output license still require confirmation.
Both sc01_rom.vhd and sc01a_rom.vhd identify rom2vhdl.py generation instead, and the MAME BSD-licensed implementation identifies separate original chip ROM data: https://github.com/mamedev/mame/blob/master/src/devices/sound/votrax.cpp. Do not redistribute that original data or assume its rights follow the license of the emulator.

The following 16 files have identical Git blob SHA in both the pinned arcade project and shufps's Votrax repository:
- sc01a.vhd, sc01a_filter.vhd, sc01a_resamp.vhd, iir_filter_slow.vhd (explicit BSD notices)
- f1_rom.vhd, f2n_rom.vhd, f2v_rom.vhd, f3_rom.vhd, f4_rom.vhd, fn_rom.vhd, fx_rom.vhd, sc01a_coeff_scales_pkg.vhd (generated math; license scope to confirm)
- sc01_rom.vhd, sc01a_rom.vhd (original chip-derived data; external authorized material only)
- bally_rc_filter.vhd and votrax_sound.vhd (in upstream rtl/astrocade; no explicit license found)

The identical hashes establish provenance, not redistribution permission.

## Arcade module history
| File | Earliest observed arcade commit | Contributor/account | Review |
| --- | --- | --- | --- |
| bally_lamps.vhd | a18d7e11485c6beea823862d370a3cd2e6733846 | Michael Coates / MacroFPGA | No explicit notice |
| bally_pattern.vhd | 34b8daa062968cd9d879e76faa8fce933c3970c6 | MacroFPGA | Initial check-in; provenance before 2020 unconfirmed |
| bally_sparkle.vhd | 34b8daa062968cd9d879e76faa8fce933c3970c6 | MacroFPGA | Initial check-in; subsequent Coates changes |
| bally_starpos.vhd | 7bcf1f05f9013cad2cb9b3c96c97ba38e6200f3c | Michael Coates | Table source/provenance to clarify |
| bram.vhd | 34b8daa062968cd9d879e76faa8fce933c3970c6 | MacroFPGA | Identical file in GPL-3.0 console project; original authority to confirm |
| freeplay.vhd | bd749f43d4babab47339590d1604a0ade0fc7e66 | Michael Coates | No explicit notice; establish applicability before including |
| bally_rc_filter.vhd | a20921bfbe66caa9cfc03d812347c110de6e34cf | shufps | Exact upstream match |
| votrax_sound.vhd | a20921bfbe66caa9cfc03d812347c110de6e34cf | shufps | Exact upstream match |

The console project https://github.com/MiSTer-devel/Astrocade_MiSTer has a GPL-3.0 root LICENSE present from 2018 initial commit 2b980f130977c49ead64595174d27abd47a6e4ea. Its rtl/bram.vhd (blob 241b69fff4c5d2a7774e354b5635aac836b9436b) matches arcade exactly, though that console path was introduced in May 2020 after the arcade initial check-in. This gives a strong lead, not proof of the original contributor's grant; original rights and the relevant compatible combination still need confirmation.

## Narrowed release conditions
- Preserve explicit MikeJ and T80 BSD-style and GPL-2.0-or-later source notices; comply with all applicable license/source obligations and assess license compatibility for the combination.
- Confirm the license scope of the remaining unmarked arcade modules with MacroFPGA/other appropriate authors.
- Confirm explicitly whether BSD-3-Clause applies to shufps's wrapper, RC filter, generator and generated mathematical coefficients.
- Keep original game and chip material out of source, RBF and packages. Retain the P004 local asset validation approach; no third-party ROM sources or assets are used.
- Do not claim integration, fitting, timing closure, hardware playability or release approval yet.

Upstream clarification is pending. No redistribution permission is implied by the provenance review.

## Upstream licence enquiries posted (2026-12-10)
- [Arcade HDL licence scope — issue #32](https://github.com/MiSTer-devel/Arcade-Astrocade_MiSTer/issues/32)
- [Votrax wrapper and coefficient licence scope — issue #4](https://github.com/shufps/votrax-sc01a-vhdl/issues/4)

Both enquiries were posted by BAZSET and verified open. Written clarification is pending; this does not establish redistribution permission.
