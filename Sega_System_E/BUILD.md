# Build Sega System E Pocket (P003)
The released 1.0.0 FPGA image is the exact owner-tested P003 image.
1. Open **source/P003/project/ap_core.qpf** in Quartus Prime Lite 17.0.2 for Cyclone V 5CEBA4F23C8.
2. Run Analysis & Synthesis, Fitter, TimeQuest and Assembler sequentially, preserving source hierarchy.
3. From project directory run **quartus_cpf -c -o bitstream_compression=on output_files/ap_core.sof output_files/ap_core_compressed.rbf**.
4. Reverse bits within each byte to create bitstream.rbf_r; use matching metadata and lawful user-built ROMs.
5. Native Windows GUI builder source, manifest and logo are in tools/rom_builder/. Compile Builder.cs with .NET Framework C# compiler targeting winexe, reference System.Windows.Forms.dll, System.Drawing.dll and System.Web.Extensions.dll; embed manifest.json and logo.jpg under those names and use app.ico as win32icon.
Upstream source: https://github.com/MiSTer-devel/SMS_MiSTer/tree/bb77fbd8deca57e384d276e0ddb0454ee0242d32. The original homebrew SMS boot loader, supplied by upstream, is not an arcade ROM; System E bypasses it.
