# Rebuild B01 (hardware-tested P013)
The 108 files in source/ listed in P013_SOURCE_LOCK.json are the exact locked FPGA sources. Use Quartus Prime Lite 17.0 with Cyclone V device 5CEBA4F23C8. From source/fpga/, run sequentially:

    quartus_map berlinwall_pocket -c berlinwall_pocket
    quartus_fit berlinwall_pocket -c berlinwall_pocket
    quartus_sta berlinwall_pocket -c berlinwall_pocket
    quartus_asm berlinwall_pocket -c berlinwall_pocket
    quartus_cpf -c -o bitstream_compression=on output_files/berlinwall_pocket.sof output_files/berlinwall_pocket_compressed.rbf

Require nonnegative slack in all timing corners. Reverse the bits of each compressed RBF byte (not byte order) to make bitstream.rbf_r; place it in source/metadata/Cores/bazset.BerlinWall/ for packaging. Copy the metadata tree's SD layout to ZIP root and include the ROM Builder and START_HERE.txt. No ROMs are included. The P013 qualification and exact artifact hashes are recorded in BUILD_QUALIFICATION.json and RELEASE_SHA256.json.
ROM Builder: tools/rom_builder/Builder.cs is the matching Windows .NET Framework WinForms source. Compile using the C# compiler with System.Windows.Forms, System.Drawing, System.Web.Extensions, System.IO.Compression and System.IO.Compression.FileSystem references; embed manifest.json and logo.jpg with their original resource names, and use app.ico as icon. The released builder executable is byte-identical to the hardware-tested package.
The simulation fixtures in verification/ require user-supplied ROM data and the appropriate simulator/vendor simulation libraries; no game ROM assets or private crash traces are distributed.
