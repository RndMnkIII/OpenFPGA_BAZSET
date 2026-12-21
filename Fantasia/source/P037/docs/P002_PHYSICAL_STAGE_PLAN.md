# P002 physical-stage plan

Source-only candidate. The first vendor stage is **MAP only**. No fitter, STA, assembly, CPF, bitstream or test pack is authorized by this checkpoint.

The vendor APF QIP carries the exact locally retained vendor reference files and notices (not newly GPL-licensed). The generated QSF copies physical board pin assignments only, removes all Qix-specific HDL assignments, selects Cyclone V 5CEBA4F23C8, disables RBF generation for this stage, and limits parallel MAP workers to 2, matching the measured comparator. The two CPU microcode files are exact original fx68k data (not game ROMs).

Clocks: requested game/system/video 48MHz, 48MHz +5208ps capture/video90, 48MHz +10417ps SDRAM output, second PLL 12.288MHz audio; reference 74.25MHz. Frequencies and realizable phases not yet proven. Retain same native 48MHz arcade CE timing.

`core/core_constraints.sdc` loads candidate SDRAM/PSRAM/CDC procedures. It does not claim physical constraint signoff and intentionally needs a separately generated, reviewed `verification/MAPPED_CLOCK_NAMES_AND_CDC.tcl` after actual MAP hierarchy exists. Before FIT, bind exact clocks and CDC endpoints, check generated-clock counts, physical delay assumptions, reset recovery/removal, vendor SPI/video/audio interfaces, mapped M10K/ALM/PLL usage, no unexplained unchecked clocks. No blanket false paths or timing waivers. No FIT or further stage is automatically launched by the controller.

Physical memory models are evidence for protocol/timing envelopes only. Board fixture includes shortened 8-word image and 4-word bitmap clear with a simulation-only memory-protocol CPU stub (excluded from Quartus). APF SPI test exercises 8KiB synthetic bodies; full 11MiB load/game CPU boot and hardware parity remain open.

Resource admission: latest qualified same-target native Quartus 17.0 worker-2 MAP comparator from OutRunners measured simultaneous tree RSS 3,327,664,128 bytes (3.10GiB) and private commit 3,183,284,224 bytes (2.96GiB), 3205 samples across 825.51 seconds. P002 differs substantially; use greater peak +35% changed-workload uncertainty rounded up = 4.25GiB provisional job budget, not a measured P002 value. Retain official 8GiB fallback reserve and pending reservations; do not alter any global gate or another job. A source-bound process-tree trace and terminal result will calibrate the next MAP. Only one explicit attempt; no unchanged automatic retry. No stage admission if gate denies. 
