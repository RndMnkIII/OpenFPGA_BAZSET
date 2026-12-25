# Build

Quartus Prime 17.0 or later. Open `source/pocket/fpga_ns1` or `fpga_ns86` (`ap_core.qpf`) and compile.
`fpga_ns1` gives `system1`, `fpga_ns86` gives `system86`. Reverse the bit order of each byte of `ap_core.rbf` to make the `.rbf_r`.
`source/pocket/setup.py` records how the projects were generated.

The MiSTer pause and high-score modules (GPL-3.0) and the MiSTer artwork loader are not part of this build.
