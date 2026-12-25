# P001 verification

- **Quartus 17.0.2 Lite, 5CEBA4F23C8:** 14,267 (77%) ALMs, 234 of 308 M10K. All corners pass: worst setup +0.200 ns. See [timing_summary.txt](timing_summary.txt).
- **Limits:** memory I/O timing uses assumed board delays, because Analogue does not publish trace delays. 4 input and 23 output ports have no timing constraint.
- **Full system:** Simulation with a local ROM booted, took a coin, started a game and ran on the character select screen with no SDRAM timing errors, no tile or ROZ line underruns and no dropped sprites. The events were tested by the owner on hardware, not in simulation.
- **Load path:** the same source family loaded a 64 KB test image through the real APF SPI pins. Every SDRAM word, the CRC, the pad mapping, a menu restart and a host reset passed.
- **ROM loader:** the file-to-memory map matched an independent map built from the upstream MRA, with 0 bad bytes.
- **Hardware:** the owner confirmed this exact bitstream works on Analogue Pocket on 2026-12-23. It was tested inside a private two-game pack; the release changes only the packaging.
