# P024 release verification — December 10, 2026

- Owner-reported gameplay test of the existing P024 core: music and original slowdown confirmed by owner. P024 timing slack +0.142 ns, 12,417 / 18,480 ALMs and 199 / 308 M10K.
- FPGA payload SHA-256: `f440c0d6e1ab55ed079127e8e425db548e238a961706e76641797d67f18dcafe`; explicit loader SHA-256: `21ac4875740221f742d4c64cd928bb35a03ced5a8ad382698d2885789104c1cf`. Both match owner-tested P024 recovery baseline as retained in the 0.24.4 private settings package.
- P024 metadata changes only: cartridge adapter integer -1, loader basename shortened to toki_slot.bin (same bytes), About and former generic BAZSET artwork. No recompilation.
- Native builder World and Japan verification exited 0. Both generated images match original expected SHA-256 and size exactly. CLI tests include create/readback and refusal to overwrite different content.
- World SHA-256 `b94e28267cb53b59bb54fdfff9d68af994cf456929371a4231230bc220e8243d`; Japan `853a7c5c963f7048be8abe26de9000646caeaf9ac1a6e7e5ae68c8867a48dc9a`.
- Original release ZIP validated with openfpga-validator@0.7.0, exit code 0; ZIP CRC test passed. No .rom or .hi payloads.
- Public ZIP SHA-256: `af727121fa44a528e48215a1e2f73789bad57ba72312988db4c03401cb4499a7`.
- Physical SD high-score round-trip, all extras and regional combinations not exhaustively requalified in this metadata-only release.

- Artwork-only update: original arcade marquee replaced the platform image; all non-art ZIP entries, including FPGA payload, loader, ROM builder, and core metadata remain byte-identical. ZIP CRC and image round-trip verified. Previous ZIP SHA-256: `06a98c2336de7b996b95ce3b3ba137b9475e5825b8f9444498eeebb670fd7e3f`.
