# Build Great 1000 Miles Rally 2 Pocket B01 (P001)

Quartus Prime Lite 17.0, Cyclone V 5CEBA4F23C8; Python 3; Windows .NET Framework 4.5+ for native builder.
1. Run python verify_sources.py to verify the 97 frozen FPGA inputs.
2. From source/ run sequentially quartus_map rally2_pocket -c rally2_pocket, quartus_fit rally2_pocket -c rally2_pocket, quartus_sta rally2_pocket -c rally2_pocket, quartus_asm rally2_pocket -c rally2_pocket.
3. Compress with quartus_cpf -c -o bitstream_compression=on output_files/rally2_pocket.sof output_files/rally2_pocket_compressed.rbf.
4. From this directory run powershell -ExecutionPolicy Bypass -File tools/rom_builder/build.ps1, then python package_local.py.
5. Run npx --yes openfpga-validator@0.7.0 check Great1000MilesRally2_Local.zip. New FPGA builds require independent hardware qualification.

Original game ROMs are not supplied. See NOTICE and PROVENANCE. B01 retains actual owner-tested P001 bitstream; see TIMING_QUALIFICATION.json and RELEASE_VALIDATION.json.
