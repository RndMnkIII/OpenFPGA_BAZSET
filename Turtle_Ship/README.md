<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#turtle_ship"><img src="../docs/assets/readme/turtship.jpg" alt="Turtle Ship arcade marquee" width="800"></a>

# Turtle Ship

**PHILKO • 1988 • ANALOGUE POCKET**

![CORE](https://img.shields.io/badge/CORE-B01-8b5cf6?style=for-the-badge) ![PLATFORM](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![STATUS](https://img.shields.io/badge/STATUS-Download%20available-2ea44f?style=for-the-badge)

[![Download](https://img.shields.io/badge/DOWNLOAD-Pocket_Core-238636?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Turtle_Ship/TurtleShip_Pocket.zip)

[![How to install](https://img.shields.io/badge/START_HERE-ROM_Builder_Tutorial-f5bc2b?style=for-the-badge)](../docs/ROM_BUILDER_GUIDE.md)

[Game post on Patreon](https://www.patreon.com/bazset/posts/turtle-ship-1988-177458428) • [Follow BAZSET](https://www.patreon.com/c/bazset) • [X / Twitter](https://x.com/bazset_) • [All BAZSET Cores](../)

[Controls](#play-controls) &nbsp; · &nbsp; [Setup](#pocket-setup) &nbsp; · &nbsp; [Playing tips](#play-tips) &nbsp; · &nbsp; [Hardware](#arcade-board) &nbsp; · &nbsp; [Gallery](#arcade-gallery)

</div>


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/#turtle_ship) · [Compatibility](../docs/COMPATIBILITY.md)

**Released · B01 · Horizontal**

Not verified on Pocket.

**One-credit challenge**

Keep Super Thunder in reserve for the busiest wave. On your next credit, use it early and compare how far you get.

## 🕹️ Welcome to Turtle Ship!

An ancient turtle warship becomes a futuristic flying machine! Blast your way through Philko's colourful horizontal shooter, collecting power-ups and taking on waves of enemy craft.

| Pocket guide | Shoot ’em up · B01 |
| :--- | :--- |
| Original display | Horizontal |
| Multiplayer | Not verified on Pocket |
| ROM input | `turtship.zip` (regional variants available) |

[Compatibility dashboard](../docs/COMPATIBILITY.md) · [What’s new](../docs/WHATS_NEW.md) · [Report a core issue](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/turtshipj"><img src="../docs/assets/references/turtle_ship/mame/turtshipj.png" alt="Turtle Ship (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Turtle Ship (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/turtshipj">MAME set: turtshipj</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/turtshipk"><img src="../docs/assets/references/turtle_ship/mame/turtshipk.png" alt="Turtle Ship (Korea) — original arcade gameplay screenshot" width="220"></a><br><b>Turtle Ship (Korea)</b><br><a href="https://data.spludlow.co.uk/mame/machine/turtshipk">MAME set: turtshipk</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/turtshipkn"><img src="../docs/assets/references/turtle_ship/mame/turtshipkn.png" alt="Turtle Ship (Korea, 88-9) — original arcade gameplay screenshot" width="220"></a><br><b>Turtle Ship (Korea, 88-9)</b><br><a href="https://data.spludlow.co.uk/mame/machine/turtshipkn">MAME set: turtshipkn</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/turtshipko"><img src="../docs/assets/references/turtle_ship/mame/turtshipko.png" alt="Turtle Ship (Korea, older) — original arcade gameplay screenshot" width="220"></a><br><b>Turtle Ship (Korea, older)</b><br><a href="https://data.spludlow.co.uk/mame/machine/turtshipko">MAME set: turtshipko</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/turtship"><img src="../docs/assets/references/turtle_ship/mame/turtship.png" alt="Turtle Ship (North America) — original arcade gameplay screenshot" width="220"></a><br><b>Turtle Ship (North America)</b><br><a href="https://data.spludlow.co.uk/mame/machine/turtship">MAME set: turtship</a></td></tr>
</table>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
## Verified original arcade game and hardware data

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/turtshipj">turtshipj</a></td><td>Turtle Ship (Japan)</td><td>1988</td><td>Philko (Pacific Games license)</td><td>2</td><td>384×224, rotate 0°, 61.04 Hz</td><td>Zilog Z80 @ 8.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2203 OPN @ 4.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/turtshipk">turtshipk</a></td><td>Turtle Ship (Korea)</td><td>1988</td><td>Philko</td><td>2</td><td>384×224, rotate 0°, 61.04 Hz</td><td>Zilog Z80 @ 8.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2203 OPN @ 4.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/turtshipkn">turtshipkn</a></td><td>Turtle Ship (Korea, 88/9)</td><td>1988</td><td>Philko</td><td>2</td><td>384×224, rotate 0°, 61.04 Hz</td><td>Zilog Z80 @ 8.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2203 OPN @ 4.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/turtshipko">turtshipko</a></td><td>Turtle Ship (Korea, older)</td><td>1988</td><td>Philko</td><td>2</td><td>384×224, rotate 0°, 61.04 Hz</td><td>Zilog Z80 @ 8.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2203 OPN @ 4.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/turtship">turtship</a></td><td>Turtle Ship (North America)</td><td>1988</td><td>Philko (Sharp Image license)</td><td>2</td><td>384×224, rotate 0°, 61.04 Hz</td><td>Zilog Z80 @ 8.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2203 OPN @ 4.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
</tbody></table>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

The shipped input.json declares no custom button mappings for this core. No Pocket button actions are inferred here.

*Packaged definition: Cores/bazset.TurtleShip/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

## 🎬 BAZSET gameplay & release post

[![Watch the BAZSET Patreon post](https://img.shields.io/badge/BAZSET-Patreon_gameplay_post-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/bazset/posts/turtle-ship-1988-177458428)

View the original BAZSET post for gameplay footage and release information. Patreon may require sign-in to view the media.

<a name="arcade-gallery"></a>

## 📸 Screenshots & arcade history

<details>
<summary>View the original arcade artwork</summary>

<p align="center">
<img src="../docs/assets/references/turtle_ship/turtle-ship-reference-artwork-f2cf783e.webp" alt="Turtle Ship reference artwork" width="520">
</p>

</details>

<table>
<tr>
<td align="center" width="50%"><img src="../docs/assets/references/turtle_ship/arcade-gameplay-reference-f64c9919.webp" alt="Arcade gameplay reference" width="320"><br><b>Arcade gameplay reference</b></td>
<td align="center" width="50%"><img src="../docs/assets/references/turtle_ship/japanese-arcade-version-gameplay-6a089940.webp" alt="Japanese arcade version — gameplay" width="320"><br><b>Japanese arcade version — gameplay</b></td>
</tr>
</table>

*Historical game and artwork references, not captures from the BAZSET Pocket core. [View the original promotional flyer at the Arcade Flyer Archive](https://flyers.arcade-museum.com/arcades/show/1190). Image sources: [MAME data / Spludlow](https://data.spludlow.co.uk/mame/machine/turtship), [Arcade Flyer Archive](https://flyers.arcade-museum.com/arcades/show/1190) and LaunchBox marquee imagery. Game imagery belongs to its respective rights holders.*

<a name="guide-history"></a>

## 💡 Did you know?

- **From ancient to futuristic:** The original flyer pitches a mythical warship transformed into a powerful aircraft.
- **Super Thunder:** The flyer highlights a screen-clearing special weapon alongside the ordinary firepower.
- **An unusual arcade connection:** MAME documents the game in its Side Arms hardware driver, with two Z80 processors and YM2203 sound.
- **Around the world:** The BAZSET builder manifest lists North American, Japanese and three Korean sets.

*Game history sources: [Museum of the Game](https://www.arcade-museum.com/tech-center/machine/turtship) and [Arcade Flyer Archive](https://flyers.arcade-museum.com/arcades/show/1190).*

<a name="play-tips"></a>

<a name="guide-tips"></a>

## 🏆 Playing tips

Learn the ordinary fire and special weapon controls before a run; save Super Thunder for crowded screens.

[Report a bug](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-board"></a>

<a name="guide-board"></a>

## 🛠️ Inside the arcade hardware

- **Main processor:** Dual Z80
- **Sound hardware:** YM2203
- **Original display:** Horizontal.

[Museum of the Game](https://www.arcade-museum.com/tech-center/machine/turtship) · [Arcade Flyer Archive](https://flyers.arcade-museum.com/arcades/show/1190) — historical arcade and hardware references. Original arcade features are not a claim of Pocket feature qualification.

## 📋 Game information

| | Details |
| --- | --- |
| Arcade developer/publisher | Philko |
| Original arcade era | 1988 |
| Genre | Horizontal shoot ’em up |
| Main processor | Dual Z80 |
| Sound hardware | YM2203 |
| Core platform | Analogue Pocket |
| Pocket port | BAZSET |
| Core snapshot | B01 |
| Status | Download available |

<a name="play-controls"></a>

<a name="guide-buttons"></a>

## 🎮 Pocket controls

<img src="../docs/assets/controls-turtle_ship.svg" alt="Illustrated Turtle Ship control guide" width="850">

The arcade game uses an eight-way directional control and three action buttons. The checked-in Pocket input definition has no explicit custom button mappings; consult the Pocket's controller settings rather than assuming a fixed mapping.

<a name="pocket-setup"></a>

<a name="guide-install"></a>

## 📥 Installation / getting started

1. Extract the [Pocket ZIP](TurtleShip_Pocket.zip) to the SD card root.
2. Run the BAZSET ROM Builder with your own lawful arcade archives.
3. Ensure the generated ROM is in `Assets/turtship/common/` and select the matching variant.

| Variant | Output |
| --- | --- |
| North America | `turtship.rom` |
| Japan | `turtshipj.rom` |
| Korea | `turtshipk.rom` |
| Korea, 88/9 | `turtshipkn.rom` |
| Korea, older | `turtshipko.rom` |

Each manifest output is 967,200 bytes. [ROM Builder source](tools/rom_builder/).

<a name="guide-source"></a>

## ⚙️ Developer information & release notes

Sources from the B01 Pocket project lineage. Based on Jotego/JTFRAME and upstream contributors; see LICENSE and NOTICE.txt.

### Build

Open build/TurtleShipPocket.qpf in Intel Quartus Prime with Cyclone V device support
(target 5CEBA4F23C8), or invoke quartus_sh --flow compile from the
project directory using the project base name. No game ROMs are required
for synthesis. A newly built bitstream is not a hardware-tested release.

Pocket configuration metadata is under apf/. ROM preparation source is
under tools/. Original arcade game ROMs must be supplied separately.

Small, non-game build dependencies such as CPU microcode, fonts, and OSD
message tables are retained. No game program, graphics, audio or MCU ROM dumps
are included.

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
