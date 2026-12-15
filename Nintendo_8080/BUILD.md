# Build Nintendo 8080 Arcade Collection (P008)
The released 1.0.0 FPGA image is the exact owner-tested P008 bitstream. No rebuild was used for release metadata.
1. Open source/P008/project/ap_core.qpf in Quartus Prime Lite 17.0.2, Cyclone V 5CEBA4F23C8.
2. Run Analysis & Synthesis, Fitter, TimeQuest and Assembler sequentially. The project enables compressed raw binary file generation.
3. Reverse the bits within every byte of project/output_files/ap_core.rbf to produce bitstream.rbf_r. Keep the matching metadata and lawful user-built ROMs.
4. Native Windows GUI source and manifest in tools/rom_builder/. Compile Builder.cs using .NET Framework C# compiler winexe, reference System.Windows.Forms.dll, System.Drawing.dll, System.Web.Extensions.dll, System.IO.Compression.dll and System.IO.Compression.FileSystem.dll. Embed manifest.json and logo.jpg with those resource names and app.ico as win32icon.
5. Verification sources and timing/evidence receipts are in verification/. Real ROM tests require user's lawful locally constructed ROMs.
See NOTICE.txt and component licenses.
