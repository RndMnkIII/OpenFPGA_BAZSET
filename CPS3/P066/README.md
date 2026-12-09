# CPS III Pocket — P066 historical source snapshot

This is the source for the experimental P066 hardware preview supplied for private testing, preserved separately from the current development version.

Original CPS3-FPGA core: [javi-ivaj](https://github.com/javi-ivaj/cps3-fpga).
Analogue Pocket adaptation: BAZSET. Upstream framework and component notices are retained.

## Build

- Intel Quartus Prime Lite 17.0.2 with Cyclone V device support.
- FPGA: 5CEBA4F23C8 (Analogue Pocket).
- Top-level entity: apf_top.
- Project: `build-project/pocket_p066/ap_core.qpf`.
- Keep the directory layout intact; the project references the sibling dependency directories.

Run from this folder:

```sh
python verify_sources.py
cd build-project/pocket_p066
quartus_sh --flow compile ap_core -c ap_core
quartus_cpf -c -o bitstream_compression=on output_files/ap_core.sof output_files/ap_core_compressed.rbf
```

For openFPGA, each byte of the compressed RBF must have its bit order reversed to produce `bitstream.rbf_r`. The historical JSON definitions and About text are in `pocket_metadata/`; artwork and bitstreams have intentionally been omitted. This is a source snapshot, not a ready-to-install package.

The 242 files recorded in the original P066 build manifest were verified byte-for-byte. Extra include files required by the existing project search paths are included and hashed separately. The original APF project references an optional generated `.ppf` metadata file that was not present in the historical build; the RTL and QIP are included. The verification script checks source hashes and QSF paths, not a new synthesis result. A fresh compile can yield a different physical placement or bitstream.

## Status

P066 is an older experimental build, not a timing-closed public release. New Generation and Red Earth were playable in private Pocket testing; known graphics and performance issues are being addressed in the current development line. Other titles are not claimed to be qualified.

No game ROMs, compiled bitstreams, private test archives, or artwork are distributed here. The small build identity MIF and FIR coefficient HEX are non-game build dependencies. Users must supply their own lawful game ROMs separately.

**Happy Gaming!**

