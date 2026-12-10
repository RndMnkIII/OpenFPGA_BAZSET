# Blood Warrior (Kaneko, 1994) - Analogue Pocket

BAZSET openFPGA core. Public R16 is based on the hardware-tested R14 graphics fix, with the game-derived Toybox descriptor tables removed from FPGA initialization. R16 also shortens the SDRAM arbitration path while preserving its cycle timing. R16 reads descriptors directly from the user's own original MCU ROM. The original ROM layout and checksum are unchanged. R16 is a source-level and FPGA-validated public preview; direct R16 hardware verification is pending.

## Install

Download BloodWarrior_Pocket.zip from this folder. Extract Cores, Platforms and Assets to the root of your Pocket SD card. Run the included standalone Windows BAZSET ROM Builder. Approve the two official MAME reference downloads or select matching local files. Choose your legally obtained bloodwar.zip and SD root; the builder verifies and emits Assets/bloodwar/common/bloodwar.rom. Previously verified R14 assets are byte-identical. No ROMs are included.

## Source

See [BUILD.md](BUILD.md) for FPGA and builder compilation, [NOTICE.txt](NOTICE.txt) for attribution, and [LICENSE](LICENSE) for licensing. MAME reference C++ files are fetched only with the user's consent; the pinned compatible versions are verified locally and not redistributed.

[Patreon](https://www.patreon.com/bazset) | [X](https://x.com/bazset_)

**Happy Gaming!**
