# Build

1. Open `source/pacman_p002.qpf` in Quartus Prime 17.0.2 Lite with Cyclone V support (fitter seed 3, set in the project).
2. Run Analysis & Synthesis and the Fitter. From `source/`, run `quartus_sta -t sta_p004.tcl`. Continue only if every slack is positive.
3. Run the Assembler, then create a compressed RBF with `quartus_cpf -c -o bitstream_compression=on`.
4. Reverse the bit order of every byte and save it as `Cores/bazset.PuckmanMulti/bitstream.rbf_r`.

`source/SOURCE_LOCK_1.1.0.json` lists the SHA-256 of every source file. To build the ROM Builder on Windows, run `tools/build.ps1`.
