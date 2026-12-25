# Build

Quartus Prime 17.0 or later. Open `source/pocket/fpga_a` or `fpga_b` (`ap_core.qpf`) and compile.
`fpga_a` gives `s16a` (System 16A). `fpga_b` gives `s16b` (System 16B). Reverse the bit order of each byte of `ap_core.rbf` to make the `.rbf_r`.
`source/pocket/setup.py` records how the projects were generated; the APF framework it copied is included in each `fpga_*` folder.

The MiSTer pause and high-score modules and the MiSTer artwork loader are not part of this build.
