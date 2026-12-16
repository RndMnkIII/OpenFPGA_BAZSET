# Build P069R
The packaged FPGA bitstream is the owner-tested, timing-closed P069R. Source is the exact 75-file lock, not a later experiment. To rebuild use the Quartus Prime 17.0 project source/framework/ap_core.qpf, revision ap_core. Configure independently obtained Intel tools/IP for Cyclone V, run map, fit, STA all corners, assembler and compressed RBF conversion, then reverse each byte's bit order for APF. Verify every source hash before compiling and verify resulting timing; a fresh fit is not guaranteed byte-identical. Original output SHA-256: 9fc697cc8ef52e3fef5ceb18cdc4b69d2310f48f2e1a3ed465d85975bba3153b.
The ROM builder C# source and build script are under tools/ROM_Builder_Source. The separate Pocket Manager adapter source is under tools/manager_adapter.
No copyrighted arcade ROM data is provided.

## Reconstruct the source
From the Seta_68K directory, run:

    python source/materialize_source.py

This downloads four exact official template inputs and verifies the complete 75-file source lock. The original P069R was assembled with Quartus Prime Lite 17.0.2, target Cyclone V 5CEBA4F23C8. Use the ap_core revision and run map, fit, STA, asm and compressed RBF conversion. Convert the compressed RBF to APF by reversing the bits of every byte. Original compressed RBF SHA-256: bb482d82b942b5f743f1fe69b6d0a528eb8bb8569859c38b0f217b5ec758557b. The published binary is the original tested output, not a rebuild.
