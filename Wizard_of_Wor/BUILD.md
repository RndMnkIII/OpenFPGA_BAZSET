# Build from source

P017 source is in source/P017_WIZARD_OF_WOR, with SOURCE_LOCK.json. The original Gorf/Astrocade branch was adapted with a separate Wizard of Wor input matrix and Pocket mapping. No Quartus rebuild is required to install the public package.

From the source directory, Quartus Prime Lite 17.0.2 / Cyclone V 5CEBA4F23C8:

    quartus_map ap_core -c ap_core
    quartus_fit ap_core -c ap_core
    quartus_sta ap_core -c ap_core
    quartus_asm ap_core -c ap_core
    quartus_cpf -c -o bitstream_compression=on output_files/ap_core.sof output_files/ap_core_compressed.rbf

Reverse each byte's bits in the compressed RBF for Pocket byte order. The included coefficient tables are equation-generated implementation data. No commercial ROM data is part of the source. See [verification](verification/) and [release receipt](RELEASE_SHA256.json).

The Windows GUI ROM builder source is in tools/rom_builder; run build.ps1 with the .NET Framework compiler. Both game and Votrax chip ZIPs must be supplied by the owner.
