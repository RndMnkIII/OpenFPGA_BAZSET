# Build from source

B02 (1.1.0) uses the owner-tested FPGA image from P016. Corresponding source: [P016_SC01_TIMING](source/P016_SC01_TIMING/). The previous B01 source remains available in [P014_IRQ_AND_CDC](source/P014_IRQ_AND_CDC/).

From the P016 source directory, use Quartus Prime Lite 17.0 for Cyclone V 5CEBA4F23C8:

    quartus_map ap_core -c ap_core
    quartus_fit ap_core -c ap_core
    quartus_sta ap_core -c ap_core
    quartus_asm ap_core -c ap_core
    quartus_cpf -c -o bitstream_compression=on output_files/ap_core.sof output_files/ap_core_compressed.rbf

Reverse the bits within each byte of the compressed RBF for Pocket bit order and place it at Cores/bazset.Gorf/bitstream.rbf_r using the metadata tree. The included equation-generated coefficient banks can be reproduced with:

    python gen_filter_coeff.py --master-hz 756000 --out generated_filter_coeffs_756000

See the included source lock and COEFFICIENTS.md for details. The separately supplied user asset is built with gorf_b02_builder.py; no original game or speech data is distributed.

P016 fit: 6,461/18,480 ALMs, 99/308 RAM blocks, 34/66 DSPs. All 76 reported timing checks nonnegative, minimum slack +0.097 ns. Compressed image: 1,287,756 bytes. Owner confirmed speech on actual Pocket hardware. No claim of exhaustive Dock, multiplayer or Program 1 hardware qualification. See [release checksums](RELEASE_SHA256.json), [qualification](P016_QUALIFICATION.md), NOTICE.txt and COPYING.
