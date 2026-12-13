# UPL Arcade Collection - P010 corresponding source

Exact owner-tested P010 FPGA inputs; independently implemented UPL hardware using the pinned BSD-3-Clause MAME references. See reference/NOTICE.md and vendor license files. GPLv3 sound dependencies are distributed with their complete corresponding source. The board hardware code retains its BSD notices.

Build with Intel Quartus Prime Lite 17.0.2 for Cyclone V 5CEBA4F23C8. In project/, run quartus_map ap_core -c ap_core, quartus_fit ap_core -c ap_core, quartus_sta ap_core -c ap_core, quartus_asm ap_core -c ap_core. Convert output_files/ap_core.sof with quartus_cpf -c -o bitstream_compression=on output_files/ap_core.sof output_files/ap_core_compressed.rbf. Reverse bits within each byte for Pocket bitstream.rbf_r. See release receipt for the tested image hashes. No original game ROMs are required for synthesis. Simulations using game data require locally prepared user-owned ROMs.

The sibling tools/ directory provides the ROM Builder source, manifest (hashes and layouts only), and generic MC-8123 algorithm table (no game data). The builder EXE is built with PyInstaller 6.22.3, Python 3.13, --windowed --onefile, including rom_manifest.json and mc8123_table.bin as data files.
