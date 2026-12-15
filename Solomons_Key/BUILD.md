# Build the P002 Pocket port

Use Quartus Prime Lite 17.0.2, target Cyclone V 5CEBA4F23C8. Open source/apf_p002/ap_core.qpf; the unchanged native RTL is in source/upstream/rtl. Preserve the relative layout. Run analysis/synthesis, fitter, TimeQuest and assembler sequentially; check resource and timing reports. Use compressed CPF and reverse bits within each byte for Pocket bitstream.rbf_r. The original hardware-tested artifact is archived in the ROM-free release ZIP. P002 fitted at 3,459 ALMs and 291/308 RAM blocks but did not close formal timing; do not describe it as timing-qualified. See DEVELOPMENT.md.

ROM Builder source and manifest: tools/rom_builder; compile using BUILD_README.txt. No copyrighted ROM data is included. Use only user-owned archive data.
