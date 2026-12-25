# Build

1. Open `source/ap_core.qpf` in Quartus Prime 17.0.2 Lite with Cyclone V support. Keep the folder layout, because the project uses relative paths.
2. Run Analysis & Synthesis, the Fitter and TimeQuest. Every SDRAM pin should show positive slack. Some paths inside the 96 MHz game clock miss the slow-corner setup check in this release; see the [verification notes](verification/README.md).
3. Run the Assembler, then create a compressed RBF:
   `quartus_cpf -c -o bitstream_compression=on ap_core.sof ap_core.rbf`
4. Reverse the bit order of every byte and save the result as `Cores/bazset.ChaseHQ/bitstream.rbf_r`.

`source/SOURCE.sha256` lists the SHA-256 of every source file in this build. `microrom.mem` and `nanorom.mem` are the 68000 microcode tables from fx68k, not game data.

To build the ROM Builder on Windows, run `tools/build.ps1`.
