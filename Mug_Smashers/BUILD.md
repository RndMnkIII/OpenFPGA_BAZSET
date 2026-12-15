# Build Mug Smashers 1.0.0 (P012)
Intel Quartus Prime 17.0.2 Lite, Cyclone V 5CEBA4F23C8, Python 3.10+.
No arcade ROM required for FPGA compilation. Keep the source hierarchy exactly as supplied.

    python verify_sources.py
    cd source/pocket/P011_apf_ready/apf_project
    quartus_sh --flow compile ap_core
    quartus_cpf -c -o bitstream_compression=on output_files/ap_core.sof output_files/ap_core.rbf

The original compiled project path contains P011 because P012 is a single shared mixer change against that baseline. The corrected mixer is source/rtl/mug_stereo_mixer.sv. The P012 owner-tested bitstream is inside the distributed ZIP. Review device and timing reports before packaging any new local build.
From the game folder, python package_local.py path/to/ap_core.rbf output.zip replaces only the bit-reversed compressed bitstream in the published package. No game assets included. Rebuild the ROM Builder with tools/rom_builder/build.ps1 on Windows. See NOTICE.txt and individual upstream licenses.
