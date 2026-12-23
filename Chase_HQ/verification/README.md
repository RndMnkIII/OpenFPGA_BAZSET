# Chase H.Q. 1.0.0 verification

- **Hardware:** the owner tested the previous build (test 2) on Analogue Pocket on 2026-12-23 and reported that it works perfectly. Version 1.0.0 was rebuilt from the same game source with a new button layout and an empty core menu. This exact bitstream had not been run on hardware when it was published.
- **Quartus 17.0.2 Lite, 5CEBA4F23C8:** 13,038 ALMs (71%), 281 of 308 M10K. See [timing_summary.txt](timing_summary.txt).
- **Timing is not fully closed:** 651 paths inside the 96 MHz game clock miss setup in the slow corners, worst -3.62 ns hot and -3.68 ns cold. Most are in the Z80 and YM2610 logic. Every other clock, hold and recovery check passes. The tested build had 729 such paths.
- **SDRAM pins:** all pass at four corners. Worst read margin +1.26 ns, worst write and command margin +2.49 ns. These use chip limits and FPGA delays only, because Analogue does not publish board trace delays. The external SRAM pins are not constrained.
- **SDRAM controller:** 4,963 words checked against a JEDEC CL3 model with pad delays, 0 wrong ([log](controller_V4.log)). 2,000 tile reads and 2,000 sprite reads through the real graphics adapters, 0 wrong ([log](gfx_V4.log)).
- **Controls:** every button checked alone and in combination ([test](tb_controls.sv), [log](controls.log)).
- **ROM Builder and MRA:** both produced the same 8,650,752-byte ROM from a real local archive.
