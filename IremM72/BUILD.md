# Build

Quartus Prime 17.0 or later. Open `source/pocket/fpga_a` or `fpga_b` (`ap_core.qpf`) and compile.
`fpga_a` gives `v30` (M72, M81, M82, M84 with V30, M85). `fpga_b` gives `v35` (M84 with V35). Reverse the bit order of each byte of `ap_core.rbf` to make the `.rbf_r`.
`source/pocket/setup.py` records how the projects were generated; it copies the APF framework from a local BAZFRAME project, already included in each `fpga_*` folder.

The MiSTer pause and high-score modules and the MiSTer artwork loader are not part of this build.
