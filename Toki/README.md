# Toki - Analogue Pocket

P024 Pocket development baseline; not a new release qualification. Independent BAZSET Toki implementation with FX68K, TV80 and OPL2 upstream components. Their original license files and source notices are retained.

## Build

Open apf/src/fpga/ap_core.qpf in Intel Quartus Prime with Cyclone V device support
(target 5CEBA4F23C8), or invoke quartus_sh --flow compile from the
project directory using the project base name. No game ROMs are required
for synthesis. A newly built bitstream is not a hardware-tested release.

Pocket configuration metadata is under apf/. ROM preparation source is
under tools/. Original arcade game ROMs must be supplied separately.

Small, non-game build dependencies such as CPU microcode, fonts, and OSD
message tables are retained. No game program, graphics, audio or MCU ROM dumps
are included.

**Happy Gaming!**
