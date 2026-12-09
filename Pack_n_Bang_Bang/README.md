# Pack 'n Bang Bang - Analogue Pocket

Kaneko, 1994 | BAZSET Pocket B02 (v1.0.1)

## Download and install

[Download the compiled Pocket core](PackNBangBang_Pocket.zip). Extract the archive directly to your SD card root, preserving Cores, Platforms and Assets. The included BAZSET Windows ROM Builder creates and verifies Assets/packbang/common/packbang.rom from your own packbang.zip MAME set. No game ROMs are included. Keep your existing ROM if you already have the verified 6,422,528-byte image.

A: Throw Bomb; B: Jump; D-pad: Move; Start: Start; Select: Coin; L: Pause; R: Service Credit.

## Build from source

Open source/ap_core.qpf in Intel Quartus Prime Lite 17.0.2 (Cyclone V device support, target 5CEBA4F23C8), or run tools/build.ps1 on Windows with Quartus installed. This performs sequential synthesis, fitting, timing analysis, assembly and compressed RBF creation. No game ROMs are required for synthesis.

The source lock records the exact B02 build inputs, except the metadata-only cartridge-adapter normalization required by openFPGA Library. The downloadable bitstream is byte-for-byte the owner-approved B02 test bitstream. A newly synthesized bitstream is not independently hardware tested.

The ROM Builder source, manifest and artwork are in tools/rom_builder; tools/build_rom_builder.ps1 rebuilds the executable with Windows .NET Framework 4.x. Run tools/package_pocket.py with the compressed RBF, builder executable and output ZIP paths as arguments to create the ROM-free SD installation ZIP.

The B02 memory controller registers SRAM strobes, checks writes by readback, and retries transient failures. The corrected single throw button and required branding are retained.

See [LICENSE](LICENSE) and [NOTICE](NOTICE.txt). The included HDL microcode tables are CPU implementation dependencies, not game data. No arcade ROM dumps are included.

[Patreon](https://www.patreon.com/c/bazset) | [X - @bazset_](https://x.com/bazset_)

**Happy Gaming!**
