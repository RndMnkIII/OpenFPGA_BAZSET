<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#space_gun"><img src="../docs/assets/readme/spacegun.jpg" alt="Space Gun arcade marquee" width="800"></a>

# Space Gun

**Taito • 1990 • ANALOGUE POCKET**

![PLATFORM](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![STATUS](https://img.shields.io/badge/STATUS-RELEASED-16a34a?style=for-the-badge)

![CORE](https://img.shields.io/badge/CORE-1.0.0-555?style=for-the-badge)

[![Download core](https://img.shields.io/badge/DOWNLOAD-CORE_ZIP-238636?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Space_Gun/SpaceGun_Pocket.zip) [![ROM Builder EXE](https://img.shields.io/badge/DOWNLOAD-Windows_ROM_Builder-238636?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Space_Gun/BAZSET_SpaceGun_ROM_Builder.exe)

**Released · 1.0.0 (P077) · Horizontal**

[ROM Builder guide](../docs/ROM_BUILDER_GUIDE.md) · [MRA recipe](mra/README.md) · [Source](source/)

[All BAZSET Cores](../)

[Controls](#play-controls) &nbsp; · &nbsp; [Setup](#pocket-setup) &nbsp; · &nbsp; [Playing tips](#play-tips) &nbsp; · &nbsp; [Hardware](#arcade-board) &nbsp; · &nbsp; [Gallery](#arcade-gallery)

</div>


---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/) · [Compatibility](../docs/COMPATIBILITY.md)

## Game information

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/#space_gun) · [Compatibility](../docs/COMPATIBILITY.md)

**Released · 1.0.0 (P077) · Horizontal**

Owner-tested on Analogue Pocket.

**What to watch for**

Watch an arcade run and count the hostages you spot before the player fires. Which silhouettes are easiest to mistake for enemies?

## 🕹️ Welcome to Space Gun!

Taito’s cinematic space-horror shooter sends a rescue team into an alien-infested vessel. Save survivors while battling monsters in a first-person arcade experience.

| Pocket guide | Arcade shooter · Released |
| :--- | :--- |
| Original display | Horizontal |
| Multiplayer | Second player is mapped but not verified |
| ROM input | `spacegun.zip` (World) |

[Compatibility dashboard](../docs/COMPATIBILITY.md) · [What’s new](../docs/WHATS_NEW.md) · [Report a core issue](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-gallery"></a>

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/spacegun"><img src="../docs/assets/references/space_gun/mame/spacegun.png" alt="Space Gun (World) — original arcade gameplay screenshot" width="220"></a><br><b>Space Gun (World)</b><br><a href="https://data.spludlow.co.uk/mame/machine/spacegun">MAME set: spacegun</a></td></tr>
</table>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
## Verified original arcade game and hardware data

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/spacegun">spacegun</a></td><td>Space Gun (World)</td><td>1990</td><td>Taito</td><td>2</td><td>320×240, rotate 0°, 60.06 Hz</td><td>Motorola MC68000 @ 12.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz; Volume Filter</td><td>stick, 3 button(s)</td></tr>
</tbody></table>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [SpaceGun_Pocket.zip](SpaceGun_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 | Controller 2 |
|---|---|---|
| A | Fire | Fire |
| B | Alt Fire | Alt Fire |
| X | Pedal | Pedal |
| Start | Start | Start |
| Select | Coin | Coin |

*Packaged definition: Cores/bazset.SpaceGun/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

## 📸 Original arcade artwork & screenshots

<details>
<summary>View the original arcade artwork</summary>

<p align="center">
<img src="../docs/assets/references/space_gun/space-gun-original-north-american-flyer-fecc27e0.webp" alt="Space Gun — Original North American flyer" width="390">
</p>

</details>

<table>
<tr><td align="center" width="50%"><img src="../docs/assets/references/space_gun/space-gun-original-north-american-flyer-fecc27e0.webp" alt="Original North American flyer" width="320"><br><b>Original North American flyer</b></td><td align="center" width="50%"><img src="../docs/assets/references/space_gun/arcade-gameplay-reference-4c1ef547.webp" alt="Arcade gameplay reference" width="320"><br><b>Arcade gameplay reference</b></td></tr>
<tr><td align="center" width="50%"><img src="../docs/assets/references/space_gun/arcade-title-screen-6c31b478.webp" alt="Arcade title screen" width="320"><br><b>Arcade title screen</b></td><td align="center" width="50%"><img src="../docs/assets/references/space_gun/original-taito-arcade-circuit-board-4b15124c.webp" alt="Original Taito arcade circuit board" width="320"><br><b>Original Taito arcade circuit board</b></td></tr>
</table>

*Images are original arcade references from the [LaunchBox Games Database](https://gamesdb.launchbox-app.com/games/images/39008-space-gun), not BAZSET Pocket captures. Game imagery belongs to its respective rights holders.*

[Explore more arcade imagery](https://gamesdb.launchbox-app.com/games/images/39008-space-gun) · [Additional arcade reference](https://www.worldradiohistory.com/Archive-All-Music/Cash-Box/90s/1990/CB-1990-10-27.pdf#page=13)

<a name="guide-history"></a>

## 💡 Did you know?

- Taito’s original advertisement sets the story in 2039.
- The arcade game supports solo or simultaneous two-player play.
- The original cabinet uses pump-action gun controls and a foot pedal.
- The hardware belongs to Taito’s Z System family.

*Historical references: [Arcade history](https://www.arcade-history.com/game/2534/space-gun) · [Additional reference](https://www.worldradiohistory.com/Archive-All-Music/Cash-Box/90s/1990/CB-1990-10-27.pdf#page=13).*

<a name="play-tips"></a>

<a name="guide-tips"></a>

## 🏆 Playing tips

Distinguish hostages from enemies before shooting; rescue is part of the objective.

<a name="arcade-board"></a>

<a name="guide-board"></a>

## 🛠️ Inside the arcade hardware

Dual Motorola 68000 processors; Yamaha YM2610 audio.

<a name="play-controls"></a>

<a name="guide-buttons"></a>

## 🎮 Pocket controls

| Pocket | Game action |
|---|---|
| D-pad | Aim |
| A | Fire |
| B | Alt Fire (second gun button) |
| X or L | Pedal |
| Select or R | Coin |
| Start | Start |

The core settings menu on the Pocket has three options:

- **Aim Speed:** Lowest, Low, High or Highest.
- **Aim Reticles:** Off, Auto or Always.
- **Service input:** presses the service switch.

The original cabinet used pump-action guns and a foot pedal. Light guns are not supported.

## Supported games and ROMs

| Game | Required local archive | Pocket output | Bytes |
|---|---|---|---:|
| Space Gun (World) | spacegun.zip | spacegun.rom | 7077888 |

Other versions of the game are not supported in this release.

<a name="pocket-setup"></a>

<a name="guide-install"></a>

## 📥 Installation

1. Download the [ROM-free ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Space_Gun/SpaceGun_Pocket.zip) and extract it to the root of your Pocket SD card.
2. Run `BAZSET_SpaceGun_ROM_Builder.exe` and choose your own `spacegun.zip`, then the SD card root.
3. Check that `spacegun.rom` is in `Assets/spacegun/common/`. The [MRA recipe](mra/README.md) is an alternative.
4. Open openFPGA > Arcade > Space Gun.

No game ROMs are included. The [illustrated ROM Builder tutorial](../docs/ROM_BUILDER_GUIDE.md) shows each step.

## Testing and known limits

The owner confirmed that this exact bitstream works on Analogue Pocket. Timing passes at all four corners with +0.424 ns worst setup slack and +0.038 ns worst hold slack. The memory timing assumes 0.5 ns of board delay, and 27 ports have no timing constraint. See the [verification notes](verification/README.md).

Dock, analogue sticks, two-player games and saved gun calibration are not verified. There is no pause, save state or DIP menu.

<a name="guide-source"></a>

## Credits and references

- Arcade board HDL, Pocket adaptation and Windows ROM Builder: BAZSET.
- [fx68k](https://github.com/ijor/fx68k) 68000 core: Jorge Cwik, GPL-3.0.
- [JT12](https://github.com/jotego/jt12) YM2610 sound cores: Jose Tejada (jotego), GPL-3.0.
- SDRAM controller: based on work by Sorgelig, GPL.
- Hardware behaviour follows [MAME](https://github.com/mamedev/mame) research, BSD-3-Clause.

Original arcade title: Taito. [Museum of the Game — Space Gun](https://www.arcade-museum.com/Videogame/space-gun) provides historical reference information. Space Gun and its artwork belong to Taito and their respective owners. This project is not affiliated with or endorsed by them.

[Build instructions](BUILD.md) · [Notices](NOTICE.txt) · [Release receipt](RELEASE_RECEIPT.json) · [Compatibility](../docs/COMPATIBILITY.md)

<div align="center">

## Follow BAZSET

[Watch BAZSET Sundays on Patreon](https://www.patreon.com/collection/2550315?view=expanded) · My FPGA video roundup

<a href="https://discord.gg/epjZXhukK"><img src="../docs/assets/slop-goblin.svg" alt="Join Slop Goblins on Discord" width="54"></a>

Follow my arcade builds on [Patreon](https://www.patreon.com/c/bazset) for Quips and previews, catch new releases on [X](https://x.com/bazset_), or join me in [Slop Goblins](https://discord.gg/epjZXhukK) to talk arcade hardware.

[![Patreon](https://img.shields.io/badge/CHAT%20%26%20QUIPS-Patreon-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/c/bazset) [![Discord](https://img.shields.io/badge/JOIN-Slop_Goblins-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/epjZXhukK) [![X](https://img.shields.io/badge/FOLLOW-%40bazset__-181818?style=for-the-badge&logo=x&logoColor=white)](https://x.com/bazset_)

[Explore the arcade](https://bazset.github.io/OpenFPGA_BAZSET/) · [All cores](../) · [Back to the top](#cabinet)

**Happy Gaming!**

</div>
