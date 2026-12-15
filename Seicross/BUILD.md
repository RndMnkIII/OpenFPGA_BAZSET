# Build Seicross Pocket (P001)
The released 1.0.0 FPGA image is the exact owner-tested P001 image. No new Quartus run was needed.
1. Open **source/P001/project/ap_core.qpf** in Quartus Prime Lite 17.0.2 for Cyclone V 5CEBA4F23C8.
2. Run Analysis & Synthesis, Fitter, TimeQuest and Assembler sequentially. Preserve relative source hierarchy.
3. From the project directory run **quartus_cpf -c -o bitstream_compression=on output_files/ap_core.sof output_files/ap_core_compressed.rbf**.
4. Reverse bits within each byte to make bitstream.rbf_r. Use the matching metadata and lawful user-built ROMs.
5. The Windows GUI builder source, manifest and logo are in tools/rom_builder/. Compile Builder.cs with .NET Framework C# compiler, target winexe; reference System.Windows.Forms.dll, System.Drawing.dll, System.Web.Extensions.dll; embed manifest.json and logo.jpg using those names; use app.ico as win32icon.
Original 6801 microcode, headers and FIR coefficients are hardware implementation data, not game ROMs. See original notices. Upstream: https://github.com/meathax/meatsauce/tree/00383ea96e0ba72af8039b32b895a952eec2d832/cores/Seicross.
