# CPS III Pocket 1.0.0 (P1285)

This is the source for the Capcom CPS III 1.0.0 Pocket release.

Original [CPS3-FPGA](https://github.com/javi-ivaj/cps3-fpga) by javi-ivaj. BAZSET adapted the core to Analogue Pocket. See the [license](../LICENSE) and included component notices.

## Highlights

- All six CPS III games in one core.
- The most-used 2nd Impact program code runs from faster memory.
- The ROM Builder prepares 2nd Impact graphics tuned across the full roster.
- Reworked program, sprite and memory paths.

Built with Quartus Prime Lite 17.0.2 for 5CEBA4F23C8, fitter seed 5.

## Building

Keep the dependency folders in place. Open `build-project/pocket_P1285/ap_core.qpf`. The revision is ap_core. Convert the SOF to a compressed RBF and reverse the bits in each byte for the Pocket image.

The **rom_builder** folder holds the Python engine, the desktop window and the six-game manifest. The Pocket Manager entry point is [cps3_cli.py](../../Pocket_Manager_Public/adapter_wrappers/cps3_cli.py) and uses the same engine and manifest. Use your own MAME 0.289 files. No game data is included.
