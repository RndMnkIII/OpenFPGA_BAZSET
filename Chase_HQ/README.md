<a name="cabinet"></a>

<div align="center">
<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#chase_hq"><img src="../docs/assets/references/chase_hq/chase-h-q-original-arcade-marquee-48ba07dd.webp" alt="Chase H.Q. original arcade marquee" width="800"></a>

# Chase H.Q.

**Taito &middot; 1988 &middot; ANALOGUE POCKET**

![PLATFORM](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![STATUS](https://img.shields.io/badge/STATUS-RELEASED-16a34a?style=for-the-badge)

![CORE](https://img.shields.io/badge/CORE-1.0.0-555?style=for-the-badge)

[![Download core](https://img.shields.io/badge/DOWNLOAD-CORE_ZIP-238636?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Chase_HQ/ChaseHQ_Pocket.zip) [![ROM Builder EXE](https://img.shields.io/badge/DOWNLOAD-Windows_ROM_Builder-238636?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Chase_HQ/BAZSET_ChaseHQ_ROM_Builder.exe)

**Released · 1.0.0 · Horizontal**

[ROM Builder guide](../docs/ROM_BUILDER_GUIDE.md) · [MRA recipe](mra/README.md) · [Source](source/)

[All BAZSET cores](../) &middot; [Controls](#play-controls) &middot; [Setup](#pocket-setup) &middot; [Playing tips](#play-tips) &middot; [Hardware](#arcade-board) &middot; [Gallery](#arcade-gallery)

</div>


---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/) · [Compatibility](../docs/COMPATIBILITY.md)

## Welcome to Chase H.Q.!

This BAZSET core brings Taito's 1988 pursuit-driving arcade game to the Analogue Pocket. Original cabinet controls and the shipped Pocket button assignments are documented separately below.

## Game information

Take the wheel of an undercover police car and chase suspects across winding, traffic-filled roads. Catch up before the clock expires, then stop the fugitive by making contact with their vehicle. Manage your gears, speed and limited turbo boosts as the pursuit heats up.

| Pocket guide | Arcade racing · Released |
| :--- | :--- |
| Original display | Horizontal, 320 x 240 |
| Original arcade players | One |
| ROM input | `chasehq.zip` (World) |
| Pocket hardware status | Owner-tested |
| ROM Builder | Windows GUI, included in the ZIP |

[Compatibility dashboard](../docs/COMPATIBILITY.md) &middot; [What's new](../docs/WHATS_NEW.md) &middot; [Arcade website](https://bazset.github.io/OpenFPGA_BAZSET/#chase_hq)

<a name="arcade-gallery"></a>

## Original arcade artwork & screenshots

<table>
<tr><td align="center" width="50%"><img src="../docs/assets/references/chase_hq/original-north-american-flyer-026e05ac.webp" alt="Original North American flyer" width="320"><br><b>Original arcade flyer</b></td><td align="center" width="50%"><img src="../docs/assets/references/chase_hq/arcade-gameplay-f87fca38.webp" alt="Arcade gameplay" width="320"><br><b>Original arcade gameplay</b></td></tr>
<tr><td align="center"><img src="../docs/assets/references/chase_hq/original-title-screen-10ae7e4e.webp" alt="Original title screen" width="320"><br><b>Original title screen</b></td><td align="center"><img src="../docs/assets/references/chase_hq/original-taito-board-bec5ba19.webp" alt="Original Taito board" width="320"><br><b>Original arcade circuit board</b></td></tr>
</table>

*Historical arcade references from the [LaunchBox Games Database](https://gamesdb.launchbox-app.com/games/images/23042-chase-hq), not captures from the Pocket core. Original imagery belongs to its respective rights holders.*

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/chasehq"><img src="../docs/assets/references/chase_hq/mame/chasehq.png" alt="Chase H.Q. (World) — original arcade gameplay screenshot" width="220"></a><br><b>Chase H.Q. (World)</b><br><a href="https://data.spludlow.co.uk/mame/machine/chasehq">MAME set: chasehq</a></td></tr>
</table>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
<a name="guide-board"></a>

## Verified original arcade game and hardware data

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/chasehq">chasehq</a></td><td>Chase H.Q. (World)</td><td>1988</td><td>Taito</td><td>1</td><td>320×240, rotate 0°, 60.06 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz; Volume Filter</td><td>dial, 4 button(s); paddle; pedal</td></tr>
</tbody></table>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [ChaseHQ_Pocket.zip](ChaseHQ_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 |
|---|---|
| B | Accelerate |
| Y | Brake |
| A | Turbo |
| R | Gear |
| L | Service |
| Start | Start |
| Select | Coin |

*Packaged definition: Cores/bazset.ChaseHQ/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

<a name="guide-history"></a>

## Did you know?

- Taito introduced Chase H.Q. in 1988 as part of the Taito Z hardware family.
- The objective is pursuit and apprehension rather than finishing ahead of rival racers.
- The arcade cabinet controls include a steering wheel, pedals, gear shift and turbo.
- Taito followed the game with Special Criminal Investigation in 1989.

<a name="play-tips"></a>

<a name="guide-tips"></a>

## Playing tips

Avoid unnecessary collisions, pay attention to the route and save turbo boosts for where you can use the extra speed. Once the suspect is in range, focus on controlled contact rather than maximum speed.

<a name="arcade-board"></a>

## Inside the arcade hardware

| Device | Original arcade |
| --- | --- |
| Main CPUs | Two Motorola MC68000 processors, 12 MHz each |
| Audio CPU | Zilog Z80, 4 MHz |
| Audio generator | Yamaha YM2610, 8 MHz |
| Graphics | Taito Z road, tile and sprite hardware |
| Raster | 320 x 240, approximately 60 Hz |

Original hardware references: [Museum of the Game](https://www.arcade-museum.com/tech-center/machine/chasehq) and [System 16](https://www.system16.com/hardware.php?id=657).

<a name="play-controls"></a>

<a name="guide-buttons"></a>

## Pocket controls

| Pocket | Game action |
|---|---|
| D-pad left / right | Steer |
| B | Accelerate |
| Y | Brake |
| A | Turbo |
| R | Change gear (high / low) |
| Select | Coin |
| Start | Start |
| L | Service switch |

You can change any button in the Pocket's own **Controls** menu. Opening the Pocket menu pauses the game. There is no core settings menu.

## Supported games and ROMs

| Game | Required local archive | Pocket output | Bytes |
|---|---|---|---:|
| Chase H.Q. (World) | chasehq.zip | chasehq.rom | 8650752 |

Other versions of the game are not supported in this release.

<a name="pocket-setup"></a>

<a name="guide-install"></a>

## Installation

1. Download the [ROM-free ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Chase_HQ/ChaseHQ_Pocket.zip) and extract it to the root of your Pocket SD card.
2. Run `BAZSET_ChaseHQ_ROM_Builder.exe` and choose your own `chasehq.zip`, then the SD card root.
3. Check that `chasehq.rom` is in `Assets/chasehq/common/`. The [MRA recipe](mra/README.md) is an alternative.
4. Open openFPGA > Arcade > Chase H.Q.

No game ROMs are included. The [illustrated ROM Builder tutorial](../docs/ROM_BUILDER_GUIDE.md) shows each step.

## Testing and known limits

- The owner tested the build before this one on Analogue Pocket and it worked perfectly. Version 1.0.0 has the same game logic with the new button layout, which was checked in simulation.
- 651 paths inside the game clock miss timing in the slowest chip corner, by up to 3.7 ns. All SDRAM pins pass at every corner, before circuit board delay. See the [verification notes](verification/README.md).
- High scores are not saved when you quit.
- Sound is normally silent for about the first 12 seconds.
- Sprites near the top of the screen may be one frame late.
- Dock and analogue sticks are not supported. There are no save states or DIP switch menu.

<a name="guide-source"></a>

## Credits and references

- MiSTer baseline: [Meathax](https://github.com/meathax/meatsauce) (Andrea Bogazzi) B02-derived work, used with permission.
- Pocket adaptation, SDRAM controller and Windows ROM Builder: BAZSET.
- [fx68k](https://github.com/ijor/fx68k) 68000 core: Jorge Cwik, GPL-3.0.
- [JT12](https://github.com/jotego/jt12) YM2610 sound cores: Jose Tejada (jotego), GPL-3.0.
- T80 Z80 core: Daniel Wallner and Sorgelig.
- Hardware behaviour follows [MAME](https://github.com/mamedev/mame) research, BSD-3-Clause.

Original arcade title: Taito. Chase H.Q. and its artwork belong to Taito and their respective owners. This project is not affiliated with or endorsed by them.

[Build instructions](BUILD.md) · [Notices](NOTICE.txt) · [Release receipt](RELEASE_RECEIPT.json) · [Compatibility](../docs/COMPATIBILITY.md)

<div align="center">

## Follow BAZSET

[Watch BAZSET Sundays on Patreon](https://www.patreon.com/collection/2550315?view=expanded)

[![Patreon](https://img.shields.io/badge/CHAT%20%26%20QUIPS-Patreon-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/c/bazset) [![Discord](https://img.shields.io/badge/JOIN-Slop_Goblins-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/epjZXhukK) [![X](https://img.shields.io/badge/FOLLOW-%40bazset__-181818?style=for-the-badge&logo=x&logoColor=white)](https://x.com/bazset_)

[Explore the arcade](https://bazset.github.io/OpenFPGA_BAZSET/) &middot; [All cores](../) &middot; [Back to the top](#cabinet)

**Happy Gaming!**

</div>
