<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#mr_do_castle_family"><img src="../docs/assets/readme/docastlefamily.jpg" alt="Universal Do! Castle Family arcade marquee" width="800"></a>

# Universal Do! Castle Family

**UNIVERSAL · 1983–1987 · ANALOGUE POCKET**

![Core](https://img.shields.io/badge/CORE-1.0.0-8b5cf6?style=for-the-badge) ![Platform](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![Status](https://img.shields.io/badge/STATUS-Hardware_tested-2ea44f?style=for-the-badge)

[![Download](https://img.shields.io/badge/DOWNLOAD-Pocket_B01-238636?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Mr_Do_Castle_Family/DoCastleFamily_Pocket.zip)

[Download Pocket core](DoCastleFamily_Pocket.zip) · [Windows ROM Builder](BAZSET_DoCastle_Family_ROM_Builder.exe) · [Installation tutorial](../docs/ROM_BUILDER_GUIDE.md)

[Follow BAZSET](https://www.patreon.com/c/bazset) · [X / Twitter](https://x.com/bazset_) · [FPGA Source](source/) · [All BAZSET Cores](../)

[Controls](#play-controls) &nbsp; · &nbsp; [Setup](#pocket-setup) &nbsp; · &nbsp; [Playing tips](#play-tips) &nbsp; · &nbsp; [Hardware](#arcade-board) &nbsp; · &nbsp; [Gallery](#arcade-gallery)

</div>


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/#mr_do_castle_family) · [Compatibility](../docs/COMPATIBILITY.md) · [Setup](../docs/ROM_BUILDER_GUIDE.md)

**Released · 1.0.0 (B01/P005) · Per-title portrait/landscape**

Owner-tested; multiplayer and Dock not independently verified.

**One-credit challenge**

In Castle, work out which floor blocks you can safely hammer away. Leave yourself a route to a ladder before the enemies close in.

## Welcome to Universal Do! Castle Family

Nine arcade games in one shared Arcade Multi core. Choose a game from the library or switch via Core Settings > Arcade Game without manually leaving the core. A clean FPGA reload is expected.

The exact B01/P005 bitstream was owner-tested and reported working. All 76 internal timing checks passed; external APF I/O timing remains unspecified.

| Pocket guide | Arcade Multi · 1.0.0 (B01/P005) |
| :--- | :--- |
| Original display | Per-title portrait/landscape |
| Multiplayer | Owner-tested. Multiplayer and Dock not independently verified |
| ROM input | Nine MAME sets |

[Compatibility dashboard](../docs/COMPATIBILITY.md) · [What’s new](../docs/WHATS_NEW.md) · [Report a core issue](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-gallery"></a>

## Arcade artwork and reference

<img src="artwork/docastlefamily.png" alt="Grayscale Mr. Do’s Castle arcade marquee" width="521">

[Original Universal 1983 arcade flyer](https://flyers.arcade-museum.com/videogames/show/1510) — historical reference. The included monochrome marquee uses the [original full-colour Castle marquee](https://gamesdb.launchbox-app.com/games/images/37744-mr-dos-castle). Historical artwork, not a Pocket gameplay capture.

<a name="guide-history"></a>

### Did you know?

- Mr. Do’s Castle and Mr. Do! vs. Unicorns share the 1983 hardware family.
- The nine supported games span 1983–1987, including two soccer variants with dual-stick controls.
- The three portrait titles and six landscape titles use the same FPGA image, with the display mode selected per title.

<a name="play-tips"></a>

<a name="guide-tips"></a>

### Playing tips

In Castle and Unicorns, use the hammer action to navigate the arcade’s challenges. Try the different styles in the collection, and use Pause to take a break.

<a name="arcade-board"></a>

<a name="guide-board"></a>

### Arcade hardware and game information

This port preserves the original Universal board RTL including its T80-compatible Z80 processors, JT89 sound and JT5205 ADPCM support. Native active raster is 240 × 192; per-title rotation is applied by Pocket.

### Games supported

| Game | MAME archive | Orientation |
| --- | --- | --- |
| American Soccer | asoccer.zip | Landscape |
| Do! Run Run | dorunrun.zip | Landscape |
| Indoor Soccer | idsoccer.zip | Landscape |
| Jumping Jack | jjack.zip | Portrait |
| Kick Rider | kickridr.zip | Landscape |
| Mr. Do! vs. Unicorns | douni.zip | Portrait |
| Mr. Do's Castle | docastle.zip | Portrait |
| Mr. Do's Wild Ride | dowild.zip | Landscape |
| Super Pierrot | spiero.zip | Landscape |

<a name="play-controls"></a>

<a name="guide-buttons"></a>

### Controls

<img src="../docs/assets/controls-mr_do_castle_family.svg" alt="Default Pocket control guide" width="850">

- D-pad: movement; A/B/X/Y: game-specific actions (named per game).
- Start: start; Select: insert coin; R: toggle pause (remappable).
- Indoor/American Soccer: D-pad left stick, A/B/X/Y right stick.

<a name="pocket-setup"></a>

### Install

Extract the ZIP to the SD root, including Presets. Run the supplied standalone branded Windows ROM Builder using your own MAME 0.288 ZIPs and select the SD root. No game ROMs are supplied. Choose Arcade Multi > Universal Do! Castle Hardware.

<a name="guide-source"></a>

### Credits

Original Universal arcade hardware; board FPGA implementation by [Meathax](https://github.com/meathax/meatsauce), pinned commit 00383ea96e0ba72af8039b32b895a952eec2d832. Analogue Pocket integration by BAZSET. JT89/JT5205 and T80 notices retained. Artwork: [Universal 1983 arcade marquee](https://gamesdb.launchbox-app.com/games/images/37744-mr-dos-castle), LaunchBox archival scan; the previous International Arcade Museum TAFA flyer remains a historical reference.

BAZSET confirmed upstream redistribution permission. Further gameplay/Dock coverage not claimed.

---

<div align="center">

## Follow BAZSET

[Watch BAZSET Sundays on Patreon](https://www.patreon.com/collection/2550315?view=expanded) · My FPGA video roundup

<a href="https://discord.gg/epjZXhukK"><img src="../docs/assets/slop-goblin.svg" alt="Join Slop Goblins on Discord" width="54"></a>

Follow my arcade builds on [Patreon](https://www.patreon.com/c/bazset) for Quips and previews, catch new releases on [X](https://x.com/bazset_), or join me in [Slop Goblins](https://discord.gg/epjZXhukK) to talk arcade hardware.

[![Patreon](https://img.shields.io/badge/CHAT%20%26%20QUIPS-Patreon-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/c/bazset) [![Discord](https://img.shields.io/badge/JOIN-Slop_Goblins-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/epjZXhukK) [![X](https://img.shields.io/badge/FOLLOW-%40bazset__-181818?style=for-the-badge&logo=x&logoColor=white)](https://x.com/bazset_)

[Explore the arcade](https://bazset.github.io/OpenFPGA_BAZSET/) · [All cores](../) · [Back to the top](#cabinet)

**Happy Gaming!**

</div>
