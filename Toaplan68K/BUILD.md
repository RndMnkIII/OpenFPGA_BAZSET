# Build

Quartus Prime 17.0 or later. Open `source/pocket/fpga_a` or `fpga_b` (`ap_core.qpf`) and compile.
`fpga_a` gives `toaplan` (Toaplan and Twin Cobra boards, 70 MHz). `fpga_b` gives `snowbros` (Snow Bros. and SemiCom boards, 48 MHz). Reverse the bit order of each byte of `ap_core.rbf` to make the `.rbf_r`.
`source/pocket/setup.py` records how the projects were generated; it copies the APF framework from a local BAZFRAME project, already included in each `fpga_*` folder.

The MiSTer pause and high-score modules and the MiSTer artwork loader are not part of this build.
