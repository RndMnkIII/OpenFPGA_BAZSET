# Source provenance for P004

- Authorized original Ikki HDL: Meathax, meatsauce commit 00383ea96e0ba72af8039b32b895a952eec2d832. Barry has stated that Meathax personally granted permission to port and redistribute his MiSTer cores.
- BAZSET extensions: independent shared-board decoding, ROM bank assembly, Markham line renderer, MAME-compatible BanBam packet interface, profile clock/IRQ and Pocket wrapper. Hardware references: individually BSD-3-Clause MAME 0.289 drivers; credit original named authors, preserve notices.
- JT89: Jose Tejada Gomez; GPL v3 or later in original source. Include complete corresponding HDL and build scripts in any public release; preserve copyright and GPL text.
- T80: Daniel Wallner, Sorgelig and contributors; BSD-style license reproduced in T80-NOTICE.txt, with all source notices retained.
- APF: Analogue Pocket Framework Software License Agreement from public developer framework; original notices preserved. Header explicitly allows applicable GPL/MIT terms to prevail.
- No Rodimus board, MB88 HDL, source file, constants, MRA definitions or binary included in the P004 FPGA build. P003 is private reference only.
- No ROM assets or local ROM receipts containing binary contents in public release.
- BAZSET new code intended for GPL-3.0-or-later distribution consistent with included JT89, subject to retaining all third-party notices.
- BanBam uses MAME's documented high-level packet model, not MCU ROM execution. Command 0x60 RNG is approximate; do not claim original MCU or PCB parity.
