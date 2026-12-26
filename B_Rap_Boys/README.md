<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#b_rap_boys"><img src="../docs/assets/readme/brapboys.jpg" alt="B.Rap Boys arcade marquee" width="800"></a>

# B.Rap Boys

**KANEKO • 1992 • ANALOGUE POCKET**

![CORE](https://img.shields.io/badge/CORE-M15%20(0.1.1--m15)-8b5cf6?style=for-the-badge) ![PLATFORM](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![STATUS](https://img.shields.io/badge/STATUS-Full%20release-2ea44f?style=for-the-badge)

M15 is a full public release. Timing closure and full hardware qualification remain unconfirmed.

[![Download](https://img.shields.io/badge/DOWNLOAD-Pocket_Core-238636?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/B_Rap_Boys/BRapBoys_Pocket.zip)

[![How to install](https://img.shields.io/badge/START_HERE-ROM_Builder_Tutorial-f5bc2b?style=for-the-badge)](../docs/ROM_BUILDER_GUIDE.md)

[Game post on Patreon](https://www.patreon.com/bazset/posts/b-rap-boys-1992-177829797) • [Follow BAZSET](https://www.patreon.com/c/bazset) • [X / Twitter](https://x.com/bazset_) • [All BAZSET Cores](../)

[Controls](#play-controls) &nbsp; · &nbsp; [Setup](#pocket-setup) &nbsp; · &nbsp; [Playing tips](#play-tips) &nbsp; · &nbsp; [Hardware](#arcade-board) &nbsp; · &nbsp; [Gallery](#arcade-gallery)

</div>


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/#b_rap_boys) · [Compatibility](../docs/COMPATIBILITY.md) · [Setup](../docs/ROM_BUILDER_GUIDE.md)

**Released · M15 (0.1.0-m15) · Horizontal**

Three-player mapping documented; external controllers not independently verified.

**One-credit challenge**

Play the opening fight with each hero. Which one lets you land a hit and get back out of trouble fastest?

## 🕹️ Welcome to B.Rap Boys!

Turn up the volume and hit the streets. Kaneko's hip-hop-flavoured beat ’em up lets the crew fight their way through urban mayhem on wheels, with rap music and sampled voices.

| Pocket guide | Beat ’em up · M15 (0.1.0-m15) |
| :--- | :--- |
| Original display | Horizontal |
| Multiplayer | Three-player mapping documented. External controllers not independently verified |
| ROM input | `brapboys.zip` (World) |

[Compatibility dashboard](../docs/COMPATIBILITY.md) · [What’s new](../docs/WHATS_NEW.md) · [Report a core issue](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/brapboys"><img src="../docs/assets/references/b_rap_boys/mame/brapboys.png" alt="B.Rap Boys (World) — original arcade gameplay screenshot" width="220"></a><br><b>B.Rap Boys (World)</b><br><a href="https://data.spludlow.co.uk/mame/machine/brapboys">MAME set: brapboys</a></td></tr>
</table>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
## Verified original arcade game and hardware data

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/brapboys">brapboys</a></td><td>B.Rap Boys (World)</td><td>1992</td><td>Kaneko</td><td>3</td><td>256×224, rotate 0°, 59.19 Hz</td><td>Motorola MC68000 @ 12.00 MHz</td><td>OKI MSM6295 ADPCM @ 2.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
</tbody></table>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [BRapBoys_Pocket.zip](BRapBoys_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 | Controller 2 | Controller 3 |
|---|---|---|---|
| A | Attack | Attack | Attack |
| B | Jump | Jump | Jump |
| L | Pause | Pause | Pause |
| Start | Start | Start | Start |
| Select | Coin | Coin | Coin |

*Packaged definition: Cores/bazset.BRapBoys/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

## 🎬 BAZSET gameplay & release post

[![Watch the BAZSET Patreon post](https://img.shields.io/badge/BAZSET-Patreon_gameplay_post-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/bazset/posts/b-rap-boys-1992-177829797)

View the original BAZSET post for gameplay footage and release information. Patreon may require sign-in to view the media.

<a name="arcade-gallery"></a>

## 📸 Screenshots & arcade history

<details>
<summary>View the original arcade artwork</summary>

<p align="center">
<img src="../docs/assets/references/b_rap_boys/b-rap-boys-reference-artwork-33d4760d.webp" alt="B.Rap Boys reference artwork" width="520">
</p>

</details>

<table>
<tr>
<td align="center" width="50%"><img src="../docs/assets/references/b_rap_boys/title-screen-766aae04.webp" alt="Title screen" width="320"><br><b>Title screen</b></td>
<td align="center" width="50%"><img src="../docs/assets/references/b_rap_boys/street-action-72d0845e.webp" alt="Street action" width="320"><br><b>Street action</b></td>
</tr>
</table>

*Historical game and artwork references, not captures from the BAZSET Pocket core. Image sources: LaunchBox marquee imagery, HyperSpin and RH Handhelds screenshot references. Game imagery belongs to its respective rights holders.*

<a name="guide-history"></a>

## 💡 Did you know?

- **Three ways to roll:** The three heroes ride a skateboard, a bicycle and roller skates.
- **Bring your friends:** The original arcade game supports three simultaneous players.
- **A hip-hop soundtrack:** Sampled speech and rap songs are part of the game's distinctive personality.
- **The DJ Boy connection:** Arcade History lists B.Rap Boys as the follow-up to DJ Boy (1989).

*Game history sources: [Arcade History](https://www.arcade-history.com/game/161/).*

<a name="play-tips"></a>

<a name="guide-tips"></a>

## 🏆 Playing tips

Use both attack and jump as you move through crowds. Select the correct World ROM set and matching M15 builder.

[Report a bug](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-board"></a>

<a name="guide-board"></a>

## 🛠️ Inside the arcade hardware

<table><tr><td align="center" width="50%"><img src="../docs/assets/references/b_rap_boys/b-rap-boys-original-arcade-circuit-board-a7b5ed88.webp" alt="B.Rap Boys original arcade circuit board" width="320"><br><b>Original circuit board</b></td><td align="center" width="50%"><img src="../docs/assets/references/b_rap_boys/b-rap-boys-arcade-cabinet-4a104bf7.webp" alt="B.Rap Boys arcade cabinet" width="200"><br><b>Original arcade cabinet</b></td></tr></table>

*Historical imagery: [LaunchBox Games Database](https://gamesdb.launchbox-app.com/games/details/35031).*

- **Main processor:** Motorola 68000
- **Sound hardware:** Dual OKI6295
- **Original display:** Horizontal.

[Arcade History](https://www.arcade-history.com/game/161/) — historical arcade and hardware references. Original arcade features are not a claim of Pocket feature qualification.

## 📋 Game information

| | Details |
| --- | --- |
| Arcade developer/publisher | Kaneko |
| Original arcade era | 1992 |
| Genre | Scrolling beat ’em up |
| Main processor | Motorola 68000 |
| Sound hardware | Dual OKI6295 |
| Core platform | Analogue Pocket |
| Pocket port | BAZSET |
| Core snapshot | M15 (0.1.0-m15) |
| Status | Full public release |

<a name="guide-source"></a>

## ⚙️ Developer information & release notes

Kaneko, 1992 | Analogue Pocket | M15 (0.1.0-m15) full public release

<a name="pocket-setup"></a>

### Download

- [Installable core ZIP with Windows and portable macOS/Python ROM Builder](BRapBoys_Pocket.zip)
- [Build the FPGA from source](BUILD.md)
- [ROM Builder instructions](tools/rom_builder/README.txt)

Extract the Cores, Platforms and Assets folders to the root of your Pocket SD card.
Run the included builder, approve its visible downloads of the pinned official MAME references,
choose your own legally obtained World brapboys.zip, and choose your Pocket SD root.
No MAME installation, separate reference-file download or FPGA compilation is needed by users.
The generated Assets/brapboys/common/brapboys.rom is exactly 16,156,724 bytes. M14 ROMs
are incompatible. Neither game ROMs nor generated CALC3/EEPROM initialization are distributed.
M15 initializes those memories at runtime from the user-generated asset.

The Windows consent workflow and ROM conversion were verified, including Yes/No, pinned SHA-256,
cache reuse and manual fallback. The portable conversion was verified on Windows; native macOS GUI
testing remains outstanding. The exact ZIP passed openFPGA Library validator 0.7.0 (exit 0).
The M15 bitstream is unchanged from the private test. The original M15 qualification record reported static timing slack of -1.204 ns and incomplete full gameplay/hardware qualification. BAZSET has since designated M15 a full public release; this does not assert new static timing closure or change the recorded test results.

<a name="play-controls"></a>

<a name="guide-buttons"></a>

### Controls

<img src="../docs/assets/controls-b_rap_boys.svg" alt="Illustrated B.Rap Boys control guide" width="850">

| Pocket / controller | Action |
| --- | --- |
| D-pad | Move |
| A | Attack |
| B | Jump |
| L | Pause |
| Start | Start |
| Select | Coin |

The same mappings apply for all three players. DIP options: Difficulty, Players, Coin Slots,
Service Mode and Switch Test.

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


### 0.1.1-m15 — artwork-only update (2026-12-17)
Reframed the existing arcade artwork and regenerated the exact native 521 × 165 grayscale marquee. FPGA bitstream, MRA recipes and ROM builder are unchanged.
