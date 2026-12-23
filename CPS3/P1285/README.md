# CPS III Pocket 1.0.0 (P1285)

This is the source for the Capcom CPS III 1.0.0 Pocket release. The owner tested this exact bitstream on Analogue Pocket with all six games.

Original [CPS3-FPGA](https://github.com/javi-ivaj/cps3-fpga) by javi-ivaj. BAZSET adapted the core to Analogue Pocket. See the [license](../LICENSE) and included component notices.

## What changed since the P1240 preview

- **2nd Impact fighters fixed.** The game CPU could finish a frame late, so a new fighter layout was shown one frame before its tiles arrived. The core now keeps the most-used 1 MiB of program code in faster memory, shows each sprite list one frame later, and repeats the last good picture when the game is late. These changes only run for 2nd Impact.
- **Faster graphics data for 2nd Impact.** The ROM Builder prepares a new image tuned across the full roster.
- Program reads, sprite and memory paths reworked, with crash and graphics fixes found while testing on Pocket.

## Timing

Built with Quartus Prime Lite 17.0.2 for 5CEBA4F23C8, fitter seed 5. Worst setup slack is -2.005 ns on the game clock (TNS -1581). The memory clock passes by +0.010 ns and every other clock passes. This is not full timing closure. Uses 18,029 of 18,480 ALMs and 306 of 308 RAM blocks.

## Building

Keep the dependency folders in place. Open `build-project/pocket_P1285/ap_core.qpf`. The revision is ap_core. Convert the SOF to a compressed RBF and reverse the bits in each byte for the Pocket image. A fresh fit can change both the image and the timing result.

The **rom_builder** folder holds the Python engine, the desktop window and the six-game manifest. The Pocket Manager entry point is [cps3_cli.py](../../Pocket_Manager_Public/adapter_wrappers/cps3_cli.py) and uses the same engine and manifest. Use your own MAME 0.289 files. No game data is included.
