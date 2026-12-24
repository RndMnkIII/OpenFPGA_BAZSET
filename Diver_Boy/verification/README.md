# P001 verification

- **Quartus 17.0.2 Lite, 5CEBA4F23C8:** 7,846 (42%) ALMs, 162 of 308 M10K. All corners pass: worst setup +0.863 ns, worst hold +0.049 ns. See [timing_summary.txt](timing_summary.txt).
- **Limits:** memory I/O timing uses assumed board delays, because Analogue does not publish trace delays. 4 input and 23 output ports have no timing constraint.
- **Full system:** simulation with a local ROM loaded it through the real APF SPI pins, booted, took a coin with sound, started a game and played the first stage. A menu restart and a host reset also passed. There were no late video lines and no SDRAM timing violations.
- **Known:** One garbled frame (1/60 second) can appear when the island map changes to a stage. It was seen in simulation. The game rewrites its sprites in the middle of that frame. It was not compared with MAME or a real board at that exact frame.
- **Hardware:** the owner confirmed this exact bitstream works on Analogue Pocket on 2026-12-23. The release changes only the packaging: ROM file name, artwork, version and links.
