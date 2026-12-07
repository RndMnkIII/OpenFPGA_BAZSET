# Turtle Ship - Analogue Pocket

Sources from the B01 Pocket project lineage. Based on Jotego/JTFRAME and upstream contributors; see LICENSE and NOTICE.txt.

## Build

Open build/TurtleShipPocket.qpf in Intel Quartus Prime with Cyclone V device support
(target 5CEBA4F23C8), or invoke quartus_sh --flow compile from the
project directory using the project base name. No game ROMs are required
for synthesis. A newly built bitstream is not a hardware-tested release.

Pocket configuration metadata is under apf/. ROM preparation source is
under tools/. Original arcade game ROMs must be supplied separately.

Small, non-game build dependencies such as CPU microcode, fonts, and OSD
message tables are retained. No game program, graphics, audio or MCU ROM dumps
are included.

**Happy Gaming!**
