# Build Bonk's Adventure Pocket B01 (P001)

Quartus Prime Lite 17.0, Cyclone V 5CEBA4F23C8; Python 3; Windows .NET Framework 4.5+ for ROM Builder. Run from this directory:
1. Run `python verify_sources.py` to verify the exact 95 FPGA source inputs.
2. From `source`, run the sequential commands and inspect each stage, including positive all-corner timing:
   - `quartus_map bonk_pocket -c bonk_pocket`
   - `quartus_fit bonk_pocket -c bonk_pocket`
   - `quartus_sta bonk_pocket -c bonk_pocket`
   - `quartus_asm bonk_pocket -c bonk_pocket`
   - `quartus_cpf -c -o bitstream_compression=on output_files/bonk_pocket.sof output_files/bonk_pocket_compressed.rbf`
3. From this directory run `powershell -ExecutionPolicy Bypass -File tools/rom_builder/build.ps1`, then `python package_local.py`.
4. Validate the local package with `npx --yes openfpga-validator@0.7.0 check BonksAdventure_Local.zip`.

Original arcade ROM files are required at runtime only and are not supplied. Fixed behavioral simulation constants match the BSD-licensed MAME 0.289 source, and two small tables store only descriptor offsets and lengths; see NOTICE and PROVENANCE. The source includes freely licensed CPU microcode and original APF notices. New FPGA builds require their own hardware qualification.
