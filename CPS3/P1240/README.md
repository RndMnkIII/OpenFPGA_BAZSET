# CPS III Pocket P1240

This is the source snapshot for version 0.1240.0, replaced by [1.0.0](../P1285/README.md).

Original [CPS3-FPGA](https://github.com/javi-ivaj/cps3-fpga) by javi-ivaj. BAZSET adapted the core to Analogue Pocket. See the [license](../LICENSE) and included component notices.

Keep the dependency folders in place. Open `build-project/pocket_p1240_FIXED_RAW_EXPERIMENTAL/ap_core.qpf` in Quartus Prime Lite with Cyclone V support. The revision is ap_core. The optional mf_ddio_bidir_12.ppf pin planner file was absent from the original project. After compilation, convert the SOF to a compressed RBF and reverse the bits in each byte for the Pocket image.

The **rom_builder** folder contains the Python engine and the six-game manifest. The public manager's CLI entry point is [cps3_experimental_cli.py](../../Pocket_Manager_Public/adapter_wrappers/cps3_experimental_cli.py). It embeds the same manifest and imports this engine. See the [game guide](../README.md) for installation. Use your own MAME 0.289 files.
