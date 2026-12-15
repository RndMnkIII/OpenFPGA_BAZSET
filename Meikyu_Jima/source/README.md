# Meikyu Jima (Japan) corresponding Pocket FPGA source
Owner-tested P004, public version 1.0.0 (B01). This is the exact production HDL and Quartus project configuration used for the tested bitstream. The metadata-only public packaging change does not alter the FPGA.
## Build
Open ap_core.qpf with Intel Quartus Prime Lite 17.0.2 and Cyclone V device support (5CEBA4F23C8), or run from this directory:
1. quartus_map ap_core -c ap_core
2. quartus_fit --read_settings_files=on --write_settings_files=off ap_core -c ap_core
3. quartus_sta ap_core -c ap_core
4. quartus_asm --read_settings_files=on --write_settings_files=off ap_core -c ap_core
5. quartus_cpf -c -o bitstream_compression=on output_files/ap_core.sof output_files/ap_core_compressed.rbf
Bit-reverse each output byte for the Pocket .rbf_r file. VHDL T80 is the synthesis CPU; do not add the simulation-only alternative generated Verilog CPU to the Quartus list. No game ROM is required to compile. The blank APF build_id.mif is a build metadata table, not game data.
Verification HDL samples are included without ROMs or simulation output images. Build tests may need an Icarus/Verilator setup and generic vendor primitives.
## Provenance
See licenses/RELEASE_CREDITS.txt and all retained component headers. GPL-3.0-or-later where indicated, with component-specific notices preserved; public donor commit verified against upstream GitHub. This is an adaptation of the user's existing MiSTer project, not a private beta release.
