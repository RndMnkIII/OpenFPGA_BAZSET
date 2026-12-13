<div align="center">

[OpenFPGA COLLECTION](https://bazset.github.io/OpenFPGA_BAZSET/)

<img src="../docs/assets/readme/dyger.jpg" width="800" alt="Dyger arcade marquee">

# Dyger

**PHILKO · 1989 · ANALOGUE POCKET**

[Download Dyger 1.0.0](Dyger_Pocket.zip) | [Windows ROM Builder](BAZSET_Dyger_ROM_Builder.exe) | [ROM Builder guide](../docs/ROM_BUILDER_GUIDE.md)

</div>

## Game information

Vertical scrolling shooter, owner-tested on Pocket with rotation 270. Standalone core ID bazset.Dyger; Turtle Ship is unaffected.

## Setup

Extract the ZIP at the Pocket SD root. Run the [Windows ROM Builder](BAZSET_Dyger_ROM_Builder.exe) with your own dyger.zip and turtship.zip; the Turtle Ship parent supplies substitute PROMs when needed. A complete standalone or merged archive containing all required chips is also accepted. Select the SD root; output is `Assets/dyger/common/dyger.rom` (967,200 bytes). Chip CRC, size, SHA-256 and conflict-safe saving are verified. No game ROMs included.

## Known issues

The original Dyger PROMs are undumped; substitutes from the related Turtle Ship board are used. Full game, DIP and multiplayer parity are not established.

## Credits and source

The tested FPGA bitstream is unchanged from the [Turtle Ship release](../Turtle_Ship/); [source](../Turtle_Ship/source/), shared licenses and notices apply. Original artwork: [LaunchBox archive](https://gamesdb.launchbox-app.com/games/images/29059-dyger).

Happy Gaming!
