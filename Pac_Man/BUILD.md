# Build

1. Open `source/pacman_p002.qpf` in Quartus Prime 17.0.2 Lite with Cyclone V support.
2. Run Analysis & Synthesis and the Fitter. Then, from `source/`, run `quartus_sta -t sta_p004.tcl`. Continue only if every slack is positive.
3. Run the Assembler, then create a compressed RBF:
   `quartus_cpf -c -o bitstream_compression=on output_files/pacman_p002.sof pacman_p004.rbf`
4. Reverse the bit order of every byte and save the result as `Cores/bazset.PacMan/bitstream.rbf_r`.

`source/SOURCE_LOCK_P004.json` lists the SHA-256 of every source file in the tested build. The project keeps its original `pacman_p002` revision name.

The boot testbench is in `verification/`. It needs your own ROM and simulation models for the Intel PLL and DDR blocks, which are not included.

To build the ROM Builder on Windows, run `tools/build.ps1`.
