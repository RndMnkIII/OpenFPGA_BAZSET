# P077 verification

- **Quartus 17.0.2 Lite, 5CEBA4F23C8:** 7,918 ALMs (43%), 247 of 308 M10K. All corners pass: worst setup +0.424 ns, worst hold +0.038 ns. See [timing_summary.txt](timing_summary.txt).
- **Limits:** the memory I/O timing assumes 0.5 ns of board delay each way, because Analogue does not publish trace delays. 4 input and 23 output ports have no timing constraint.
- **SDRAM:** a JEDEC CL3 model with pad delays returned 0 wrong words in 10,744 at capture phases of 8.40, 8.97 and 9.80 ns.
- **CPU RAM (SRAM) controller:** 15,578 reads and 15,514 writes with 0 wrong reads, using a 55 ns memory model.
- **Full system:** simulation with a local ROM boots both 68000s and reaches gameplay. It was checked to about frame 360 and not compared with a MAME gameplay frame.
- **Hardware:** the owner confirmed this exact bitstream works on Analogue Pocket on 2026-12-23.
