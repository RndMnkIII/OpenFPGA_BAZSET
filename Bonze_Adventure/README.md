<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#bonze_adventure"><img src="../docs/assets/readme/bonzeadv.jpg" alt="Bonze Adventure arcade marquee" width="800"></a>

# Bonze Adventure

**Taito • 1988 • ANALOGUE POCKET**

![PLATFORM](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![STATUS](https://img.shields.io/badge/STATUS-RELEASED-238636?style=for-the-badge)

![CORE](https://img.shields.io/badge/CORE-1.0.1%20(P011)-8b5cf6?style=for-the-badge)

[![Download](https://img.shields.io/badge/DOWNLOAD-Pocket_Core-238636?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Bonze_Adventure/BonzeAdventure_Pocket.zip)

[ROM Builder tutorial](../docs/ROM_BUILDER_GUIDE.md) | [FPGA Source](source/) | [All BAZSET Cores](../)

[Controls](#play-controls) &nbsp; · &nbsp; [Setup](#pocket-setup) &nbsp; · &nbsp; [Playing tips](#play-tips) &nbsp; · &nbsp; [Hardware](#arcade-board) &nbsp; · &nbsp; [Gallery](#arcade-gallery)

</div>


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/#bonze_adventure) · [Compatibility](../docs/COMPATIBILITY.md)

**Released · 1.0.1 (P011) · Horizontal**

Owner-tested; multiplayer not independently verified.

**One-credit challenge**

Keep your first projectile upgrade for as long as possible. Find a spot where you can hit the next enemy before it can reach you.

## 🕹️ Welcome to Bonze Adventure!

Guide a Buddhist monk through a supernatural landscape of ghosts, snakes and strange creatures in Taito’s atmospheric 1988 action platformer.

| Pocket guide | Action platformer · 1.0.1 (P011) |
| :--- | :--- |
| Original display | Horizontal |
| Multiplayer | Owner-tested. Multiplayer not independently verified |
| ROM input | `bonzeadv.zip` and `cchip.zip` |

[Compatibility dashboard](../docs/COMPATIBILITY.md) · [What’s new](../docs/WHATS_NEW.md) · [Report a core issue](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-gallery"></a>

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/bonzeadv"><img src="../docs/assets/references/bonze_adventure/mame/bonzeadv.png" alt="Bonze Adventure (World) — original arcade gameplay screenshot" width="220"></a><br><b>Bonze Adventure (World)</b><br><a href="https://data.spludlow.co.uk/mame/machine/bonzeadv">MAME set: bonzeadv</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/jigkmgri"><img src="../docs/assets/references/bonze_adventure/mame/jigkmgri.png" alt="Jigoku Meguri (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Jigoku Meguri (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/jigkmgri">MAME set: jigkmgri</a></td></tr>
</table>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
## Verified original arcade game and hardware data

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/bonzeadv">bonzeadv</a></td><td>Bonze Adventure (World, rev 1)</td><td>1988</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 8.00 MHz; Zilog Z80 @ 4.00 MHz; NEC uPD78C11 @ 12.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/jigkmgri">jigkmgri</a></td><td>Jigoku Meguri (Japan, rev 1)</td><td>1988</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 8.00 MHz; Zilog Z80 @ 4.00 MHz; NEC uPD78C11 @ 12.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
</tbody></table>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [BonzeAdventure_Pocket.zip](BonzeAdventure_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 | Controller 2 |
|---|---|---|
| A | Fire | Fire |
| B | Jump | Jump |
| Start | Start | Start |
| Select | Coin | Coin |
| R | Service | Service |

*Packaged definition: Cores/bazset.BonzeAdventure/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

## 📸 Original arcade artwork & screenshots

<details>
<summary>View the original arcade artwork</summary>

<p align="center">
<img src="../docs/assets/references/bonze_adventure/bonze-adventure-original-japanese-promotional-fl-cd144f62.webp" alt="Bonze Adventure — Original Japanese promotional flyer" width="390">
</p>

</details>

<table>
<tr><td align="center" width="50%"><img src="../docs/assets/references/bonze_adventure/bonze-adventure-original-japanese-promotional-fl-cd144f62.webp" alt="Original Japanese promotional flyer" width="320"><br><b>Original Japanese promotional flyer</b></td><td align="center" width="50%"><img src="../docs/assets/references/bonze_adventure/japanese-arcade-gameplay-44e596a1.webp" alt="Japanese arcade gameplay" width="320"><br><b>Japanese arcade gameplay</b></td></tr>
<tr><td align="center" width="50%"><img src="../docs/assets/references/bonze_adventure/japanese-title-screen-ce0ea9ad.webp" alt="Japanese title screen" width="320"><br><b>Japanese title screen</b></td><td align="center" width="50%"><img src="../docs/assets/references/bonze_adventure/original-arcade-circuit-board-b1bfe31f.webp" alt="Original arcade circuit board" width="320"><br><b>Original arcade circuit board</b></td></tr>
</table>

*Images are original arcade references from the [LaunchBox Games Database](https://gamesdb.launchbox-app.com/games/images/11688-bonze-adventure), not BAZSET Pocket captures. Game imagery belongs to its respective rights holders.*

[Explore more arcade imagery](https://gamesdb.launchbox-app.com/games/images/11688-bonze-adventure) · [Additional arcade reference](https://www.arcade-history.com/game/314/bonze-adventure)

<a name="guide-history"></a>

## 💡 Did you know?

- The Japanese arcade title is Jigoku Meguri, roughly meaning a tour of hell.
- The monk's weapon is inspired by Buddhist prayer beads.
- The coloured projectiles can become larger as power-ups are collected.
- The arcade release dates to June 1988, according to Arcade History.

*Historical references: [Arcade history](https://www.arcade-history.com/game/1221/jigoku-meguri) · [Additional reference](https://www.arcade-history.com/game/314/bonze-adventure).*

<a name="play-tips"></a>

<a name="guide-tips"></a>

## 🏆 Playing tips

Collect projectile upgrades and learn the timing of jumps across dangerous platforms.

<a name="arcade-board"></a>

<a name="guide-board"></a>

## 🛠️ Inside the arcade hardware

Motorola 68000, Zilog Z80 and Yamaha YM2610 audio.

## Game information

| | Details |
|---|---|
| Publisher | Taito |
| Year | 1988 |
| Genre | Action platformer |
| Display | Horizontal |
| Pocket release | 1.0.1 (P011), owner-tested |

<a name="play-controls"></a>

<a name="guide-buttons"></a>

## Pocket controls

| Pocket control | Action |
|---|---|
| D-pad | Move |
| A | Fire |
| B | Jump |
| Select | Coin |
| Start | Start |
| R | Service |

![Bonze Adventure controller guide](../docs/assets/controls-bonze_adventure.svg)

<a name="pocket-setup"></a>

<a name="guide-install"></a>

## ROM Builder and installation

**Both ZIPs are required.** Use your own compatible MAME ROM files; the package contains no game ROMs.

| Browse field | Required archive | Verification |
|---|---|---|
| Main game ROM | `bonzeadv.zip` | World set, including `cchip_b41-05.43` (8,192 bytes, CRC32 `75c52553`) |
| C-chip BIOS ROM | `cchip.zip` | `cchip_upd78c11.bin` (4,096 bytes, CRC32 `43021521`) |

1. [Download the Pocket ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Bonze_Adventure/BonzeAdventure_Pocket.zip).
2. Extract and copy the Cores, Platforms and Assets folders to your Pocket SD root.
3. Run `BAZSET_BonzeAdventure_ROM_Builder.exe` on Windows. Browse separately for both archives.
4. Select your SD root and click **VERIFY & BUILD ROM**. The output is `Assets/bonzeadv/common/Bonze Adventure (World).rom`.
5. Launch Bonze Adventure from openFPGA Arcade.

[Illustrated ROM Builder guide](../docs/ROM_BUILDER_GUIDE.md) | [Report a core bug](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="guide-source"></a>

## Developer information

P011 hardware-tested bitstream is unchanged; only public metadata and the ROM Builder were updated. Fitter: 11,520 / 18,480 ALMs, 211 / 308 RAM blocks. All constrained timing corners passed; external I/O timing remains incompletely constrained. Dock and multiplayer have not been independently qualified.

[Build instructions](BUILD.md) | [Exact P011 source](source/) | [ROM Builder source](tools/rom_builder/) | [Licenses and notices](NOTICE.txt) | [Artifact hashes](RELEASE_SHA256.json)

## Credits and references

Original arcade title: Taito. [Museum of the Game — Bonze Adventure](https://www.arcade-museum.com/Videogame/bonze-adventure) provides historical reference information. FPGA port by BAZSET. C-chip RTL by Raki; fx68k, jt2610 and jt51 upstream notices are included. Analogue Pocket Framework copyright Analogue Enterprises Limited; see the original source headers and license terms. Game names and historical references belong to their respective rights holders.

<div align="center">

## Follow BAZSET

[Watch BAZSET Sundays on Patreon](https://www.patreon.com/collection/2550315?view=expanded) · My FPGA video roundup

<a href="https://discord.gg/epjZXhukK"><img src="../docs/assets/slop-goblin.svg" alt="Join Slop Goblins on Discord" width="54"></a>

Follow my arcade builds on [Patreon](https://www.patreon.com/c/bazset) for Quips and previews, catch new releases on [X](https://x.com/bazset_), or join me in [Slop Goblins](https://discord.gg/epjZXhukK) to talk arcade hardware.

[![Patreon](https://img.shields.io/badge/CHAT%20%26%20QUIPS-Patreon-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/c/bazset) [![Discord](https://img.shields.io/badge/JOIN-Slop_Goblins-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/epjZXhukK) [![X](https://img.shields.io/badge/FOLLOW-%40bazset__-181818?style=for-the-badge&logo=x&logoColor=white)](https://x.com/bazset_)

[Explore the arcade](https://bazset.github.io/OpenFPGA_BAZSET/) · [All cores](../) · [Back to the top](#cabinet)

**Happy Gaming!**

</div>


## Compatibility update

Compatibility update 1.0.1: Jigoku Meguri (Japan). Existing FPGA bitstream unchanged. New ROMs are produced by the included Windows builder from your own MAME archives. No game ROMs included. The builder now uses readable game-title filenames; rebuild existing ROMs if desired.
