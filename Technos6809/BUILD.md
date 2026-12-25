# Build

Quartus Prime 17.0 or later. Open `source/pocket/fpga_a`, `fpga_b` or `fpga_c` (`ap_core.qpf`) and compile.
`fpga_a` gives `dragon`, `fpga_b` gives `sleena`, `fpga_c` gives `revenge`. Reverse the bit order of each byte of `ap_core.rbf` to make the `.rbf_r`.
`source/pocket/setup.py` records how the projects were generated.

The MiSTer pause and high-score modules (GPL-3.0) and the MiSTer artwork loader are not part of this build.
