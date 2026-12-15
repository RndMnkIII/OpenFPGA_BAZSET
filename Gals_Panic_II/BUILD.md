# P029 experimental build

The source/ directory preserves the selected P029 Quartus project layout and byte-verified sources.
Target: Intel Cyclone V 5CEBA4F23C8; Quartus Prime Lite 17.0.

1. From this folder run python verify_sources.py to verify published source hashes.
2. Restore the exact local legacy dependencies listed in LOCAL_DEPENDENCIES_SHA256.json from your lawfully available original development tree, preserving relative paths under source/. These include unrelated family initialization data held back from redistribution. The original P029 build included these files; public packaging does not establish that a fresh compile without them succeeds.
3. Change to source/pocket_p029_crash_diagnostics/fpga. Open gp2_pocket.qpf, revision gp2_pocket, and run stages in sequence:
   quartus_map gp2_pocket -c gp2_pocket
   quartus_fit gp2_pocket -c gp2_pocket
   quartus_sta gp2_pocket -c gp2_pocket
   quartus_asm gp2_pocket -c gp2_pocket
   quartus_cpf -c -o bitstream_compression=on output_files/gp2_pocket.sof output_files/gp2_pocket_compressed.rbf

The historical P029 build failed strict timing. Do not use this checkpoint as evidence of timing closure for local builds; require independent timing review and hardware testing before distributing changed FPGA bytes. Pocket uses bit-reversed compressed RBF bytes. No ROM data is provided. Builder source is tools/rom_builder/builder.py; run with Python 3 (Tkinter GUI), with recipes in the same folder. No Quartus was run to prepare this release.
