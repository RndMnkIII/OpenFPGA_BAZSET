# Independent original YM3812-compatible OPL2 FPGA vendor
Upstream: https://github.com/gtaylormb/opl2_fpga_MiSTer
Pinned upstream commit: 451e5b0b23c961666a60619a057ee5842664a5a9
License: LGPL-3.0-or-later, see retained COPYING.LESSER and original source file headers.
Author: Greg Taylor and upstream credited contributors; not Jotego/JTFRAME.
BAZSET isolated changes: in src/opl2_pkg.sv only, 70MHz->60MHz,
CLK_DIV_COUNT=1408->1207, INSTANTIATE_SAMPLE_DAC_CDC=1->0.
Caveat: YM3812 OPL2 vs original World YM3812 hardware, register/timer
and sample mix 1:1 remain to be verified against pinned original MAME.

T262 compile fix (isolated local LGPL3 variant): host_if.sv unused trick_sw_detection generate branch upstream misnames the .din port as .force_timer_overflowdin. Changed only to .din; original upstream untouched.
