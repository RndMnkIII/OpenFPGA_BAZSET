# Build

1. Open `source/pocket_P006/platform/SpaceGunPocket_P077.qpf` in Quartus Prime 17.0.2 Lite with Cyclone V support. Keep the folder layout, because the project uses relative paths.
2. Run Analysis & Synthesis, the Fitter and TimeQuest. Continue only if every slack is positive.
3. Run the Assembler, then create a compressed RBF:
   `quartus_cpf -c -o cpf.opt SpaceGunPocket_P077.sof SpaceGunPocket_P077.rbf`, where `cpf.opt` contains `bitstream_compression=on`.
4. Reverse the bit order of every byte and save the result as `Cores/bazset.SpaceGun/bitstream.rbf_r`.

`source/SOURCE_LOCK_P077.json` lists the SHA-256 of every source file in the tested build. `microrom.mem` and `nanorom.mem` are the 68000 microcode tables from fx68k, not game data.

To build the ROM Builder on Windows, run `tools/build.ps1`.
