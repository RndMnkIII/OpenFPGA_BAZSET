# Build Irem M62 (P014)
The released bitstream is exactly the hardware-tested P014 artifact. No new Quartus run was needed for release metadata.
1. Open `source/candidate/ap_core.qpf` in Quartus Prime Lite 17.0.2 (Cyclone V 5CEBA4F23C8).
2. Run Analysis & Synthesis, Fitter, TimeQuest and Assembler sequentially.
3. Convert `output_files/ap_core.sof` using `quartus_cpf -c -o bitstream_compression=on output_files/ap_core.sof output_files/ap_core_compressed.rbf`.
4. Reverse the bits within every byte for Pocket's `bitstream.rbf_r`. Use the matching metadata folder and legal user-built ROMs.
The source folder retains relative candidate/platform layout; all configured source and QIP dependencies are included. See original component notices in HDL and NOTICE.txt.
