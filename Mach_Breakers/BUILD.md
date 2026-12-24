# Build

1. Open `source/nb2.qpf` in Quartus Prime 17.0.2 Lite with Cyclone V support. Keep the folder layout, because the project uses relative paths.
2. Run Analysis & Synthesis, the Fitter and TimeQuest. Continue only if every slack is positive.
3. Run the Assembler, then create a compressed RBF:
   `quartus_cpf -c -o bitstream_compression=on output_files/nb2.sof nb2.rbf`
4. Reverse the bit order of every byte and save the result as `Cores/bazset.MachBreakers/bitstream.rbf_r`.

`source/SOURCE_LOCK_P001.json` lists the SHA-256 of every source file in the tested build. The `GAME` parameter in `source/rtl/bf_nb2_guest.sv` picks the game: 1 is Mach Breakers.

To build the ROM Builder on Windows, run `tools/build.ps1`.
