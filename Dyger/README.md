<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET"></a> **[OpenFPGA COLLECTION](https://bazset.github.io/OpenFPGA_BAZSET/)**

<img src="../docs/assets/readme/dyger.jpg" width="800" alt="Dyger arcade marquee">

# Dyger

**PHILKO · 1989 · ANALOGUE POCKET**

[Download Dyger 1.0.0](Dyger_Pocket.zip) | [Windows ROM Builder](BAZSET_Dyger_ROM_Builder.exe) | [ROM Builder guide](../docs/ROM_BUILDER_GUIDE.md)

</div>

## Game information

Philko’s 1989 vertical scrolling shooter, running as a standalone Pocket core with the owner-tested ROT270 display orientation. Core ID bazset.Dyger; Turtle Ship remains separate.

**Released · 1.0.0 · Vertical (270°).** Owner-tested for boot and gameplay; full-board, Dock and multiplayer qualification are not established.

## Supported game

| Arcade game | Required archive | Parent PROM archive | Output |
| --- | --- | --- | --- |
| Dyger | dyger.zip | turtship.zip when shared substitute PROMs are needed | dyger.rom |

## Playing tips

Watch incoming enemy formations while moving up the scrolling stage; keep room to move around incoming shots.

## Hardware and controls

The standalone core reuses the exact tested Turtle Ship FPGA bitstream with a separate platform and ROT270 video configuration. The native mapping is inherited from Turtle Ship; the Dyger-specific button functions have not been individually verified. See the [shared hardware guide](../Turtle_Ship/README.md).



## Arcade gameplay reference

<img src="../docs/assets/references/dyger/dyger-mame-reference.webp" width="260" alt="dyger original arcade gameplay reference">

*Original arcade/MAME reference imagery, not a capture from the Pocket core.* [Artwork sources](../docs/assets/references/README.md)

## Pocket setup

Extract the ZIP at the Pocket SD root. Run the [Windows ROM Builder](BAZSET_Dyger_ROM_Builder.exe) with your own dyger.zip and turtship.zip; the Turtle Ship parent supplies substitute PROMs when needed. A complete standalone or merged archive containing all required chips is also accepted. Select the SD root; output is `Assets/dyger/common/dyger.rom` (967,200 bytes). Chip CRC, size, SHA-256 and conflict-safe saving are verified. No game ROMs included.

## Known issues

The original Dyger PROMs are undumped; substitutes from the related Turtle Ship board are used. Full game, DIP and multiplayer parity are not established.

## Credits and source

The tested FPGA bitstream is unchanged from the [Turtle Ship release](../Turtle_Ship/); [source](../Turtle_Ship/source/), shared licenses and notices apply. Original artwork: [LaunchBox archive](https://gamesdb.launchbox-app.com/games/images/29059-dyger).

Happy Gaming!


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).
