# Build Blood Warrior Pocket R16

Requirements: Quartus Prime Lite 17.0 with Cyclone V device support, Python 3 and Windows .NET Framework 4.5+ for the native builder. Target 5CEBA4F23C8, project bloodwar_pocket, revision bloodwar_pocket. No game ROM is needed to compile the FPGA.

1. From the folder containing this BUILD.md run python verify_sources.py to verify the frozen FPGA and core metadata.
2. In source, run the following stages in order, inspect each stage's exit status and report, and require nonnegative all-corner timing before assembly:

    quartus_map bloodwar_pocket -c bloodwar_pocket
    quartus_fit bloodwar_pocket -c bloodwar_pocket
    quartus_sta bloodwar_pocket -c bloodwar_pocket
    quartus_asm bloodwar_pocket -c bloodwar_pocket
    quartus_cpf -c -o bitstream_compression=on output_files/bloodwar_pocket.sof output_files/bloodwar_pocket_compressed.rbf

3. Run powershell -ExecutionPolicy Bypass -File tools/rom_builder/build.ps1 from the Blood_Warrior directory.
4. Run python package_local.py to create an installable ROM-free local ZIP, with Pocket bitstream byte bit-reversal, standard core JSON, assets placeholder and builder. Validate that exact ZIP using npx --yes openfpga-validator@0.7.0 check BloodWarrior_Local.zip.

Only the distributed R16 release is bound to the actual final Quartus receipt. Local builds must pass their own timing checks. The builder validates the pinned official MAME source references and all ROM chip CRCs, and refuses different existing output files. A game ROM is required only at runtime, never for FPGA compilation.
