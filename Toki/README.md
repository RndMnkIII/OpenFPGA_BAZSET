<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#toki"><img src="../docs/assets/readme/toki.jpg" alt="Toki arcade marquee" width="800"></a>

# Toki

**TAD CORPORATION • 1989 • ANALOGUE POCKET**

![CORE](https://img.shields.io/badge/CORE-P024-8b5cf6?style=for-the-badge) ![PLATFORM](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![STATUS](https://img.shields.io/badge/STATUS-Released-238636?style=for-the-badge)

[![Download](https://img.shields.io/badge/DOWNLOAD-Pocket_ZIP-238636?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Toki/Toki_Pocket.zip)

[![Source](https://img.shields.io/badge/VIEW-Development_Source-8b5cf6?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/tree/main/Toki)

[Patreon](https://www.patreon.com/c/bazset) • [X / Twitter](https://x.com/bazset_) • [All BAZSET Cores](../)

[Controls](#play-controls) &nbsp; · &nbsp; [Setup](#pocket-setup) &nbsp; · &nbsp; [Playing tips](#play-tips) &nbsp; · &nbsp; [Hardware](#arcade-board) &nbsp; · &nbsp; [Gallery](#arcade-gallery)

</div>


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/#toki) · [Compatibility](../docs/COMPATIBILITY.md)

**Released · P024 (0.24.4) · Horizontal**

Owner-tested baseline; multiplayer not qualified.

**One-credit challenge**

Practise firing at the top of a jump. Try hitting an enemy on a higher ledge before you land.

## 🕹️ Welcome to Toki!

A wicked spell has turned our hero into an ape! Spit magical projectiles, leap over traps and battle enormous bosses as you rescue Miho and try to regain your human form.

| Pocket guide | Action platformer · P024 |
| :--- | :--- |
| Original display | Horizontal |
| Multiplayer | Owner-tested baseline. Multiplayer not qualified |
| ROM input | `toki.zip` / `juju.zip` (parent if needed) |

[Compatibility dashboard](../docs/COMPATIBILITY.md) · [What’s new](../docs/WHATS_NEW.md) · [Report a core issue](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-gallery"></a>

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/toki"><img src="../docs/assets/references/toki/mame/toki.png" alt="Toki (World, set 1) — original arcade gameplay screenshot" width="220"></a><br><b>Toki (World, set 1)</b><br><a href="https://data.spludlow.co.uk/mame/machine/toki">MAME set: toki</a></td></tr>
</table>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
## Verified original arcade game and hardware data

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/toki">toki</a></td><td>Toki (World, set 1)</td><td>1989</td><td>TAD Corporation</td><td>2</td><td>256×224, rotate 0°, 59.63 Hz</td><td>Motorola MC68000 @ 10.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM3812 OPL2 @ 3.58 MHz; OKI MSM6295 ADPCM @ 1.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
</tbody></table>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [Toki_Pocket.zip](Toki_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 | Controller 2 |
|---|---|---|
| A | Fire | Fire |
| B | Jump | Jump |
| R | Pause | Pause |
| Start | Start | Start |
| Select | Coin | Coin |
| L | Capture High Scores | — |

*Packaged definition: Cores/bazset.toki_bazset/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

## 📸 Screenshots & arcade history

<details>
<summary>View the original arcade artwork</summary>

<p align="center">
<img src="../docs/assets/toki-japanese-flyer.webp" alt="Original Japanese JuJu Densetsu (Toki) arcade flyer" width="420">
</p>

</details>

<table>
<tr>
<td align="center" width="50%"><img src="../docs/assets/references/toki/arcade-action-79e5ec02.webp" alt="Arcade action" width="320"><br><b>Arcade action</b></td>
<td align="center" width="50%"><img src="../docs/assets/references/toki/boss-battle-536b6b59.webp" alt="Boss battle" width="320"><br><b>Boss battle</b></td>
</tr>
</table>

*Historical game and artwork references, not captures from the BAZSET Pocket core. Image sources: [Arcade History](https://www.arcade-history.com/game/1235), Xataka/Blogs.es and RetroBros arcade reference imagery; original Japanese flyer supplied by BAZSET. Game imagery belongs to its respective rights holders.*


## 🏆 Arcade-accurate by design

**The owner has play-tested the original P024 FPGA core on Analogue Pocket and reports exceptionally accurate gameplay, music sounding spot-on, and the authentic arcade slowdown rather than artificially smoothing it out.** This public package preserves that exact FPGA image and explicit ROM loader; no new Quartus compilation. Original settings remain the default. Optional extras let players explore the arcade's history without replacing the stock experience.

## ✨ The Cutting Room Floor — play with the early design

Toki's original arcade ROM contains unused artwork that reveals an earlier, more fierce-looking design of the monkey hero. The [Cutting Room Floor arcade research](https://tcrf.net/Toki_(Arcade)#Unreferenced_Graphics) compares this early eyeless, scowling look with the familiar blue-eyed final design. BAZSET brings optional settings to the Pocket core so you can explore this hidden history.

<table>
<tr><th>Early Toki</th><th>Final Toki</th></tr>
<tr><td align="center"><a href="https://tcrf.net/File:TokiArcTokiWalkE.gif"><img src="../docs/assets/toki-reference/TokiArcTokiWalkE.gif" alt="Early Toki walking" width="128"></a><br>Early walking animation</td><td align="center"><a href="https://tcrf.net/File:TokiArcTokiWalkF.gif"><img src="../docs/assets/toki-reference/TokiArcTokiWalkF.gif" alt="Final Toki walking" width="128"></a><br>Final walking animation</td></tr>
<tr><td align="center"><a href="https://tcrf.net/File:TokiArcTokiCrouchE.png"><img src="../docs/assets/toki-reference/TokiArcTokiCrouchE.png" alt="Early Toki crouching" width="128"></a><br>Early crouching sprite</td><td align="center"><a href="https://tcrf.net/File:TokiArcTokiCrouchF.png"><img src="../docs/assets/toki-reference/TokiArcTokiCrouchF.png" alt="Final Toki crouching" width="128"></a><br>Final crouching sprite</td></tr>
<tr><td align="center"><a href="https://tcrf.net/File:TokiArcTokiClimbE.gif"><img src="../docs/assets/toki-reference/TokiArcTokiClimbE.gif" alt="Early climbing animation" width="128"></a></td><td align="center"><a href="https://tcrf.net/File:TokiArcTokiClimbF.gif"><img src="../docs/assets/toki-reference/TokiArcTokiClimbF.gif" alt="Final climbing animation" width="128"></a></td></tr>
<tr><td align="center"><a href="https://tcrf.net/File:TokiArcTokiVictoryAltsE.gif"><img src="../docs/assets/toki-reference/TokiArcTokiVictoryAltsE.gif" alt="Early alternate victory animations" width="128"></a></td><td align="center"><a href="https://tcrf.net/File:TokiArcTokiVictoryAltsF.gif"><img src="../docs/assets/toki-reference/TokiArcTokiVictoryAltsF.gif" alt="Final alternate victory animations" width="128"></a></td></tr>
<tr><td align="center"><a href="https://tcrf.net/File:TokiArcTokiIconP.png"><img src="../docs/assets/toki-reference/TokiArcTokiIconP.png" alt="Early Toki HUD portrait" width="72"></a><br>Early HUD portrait</td><td align="center"><a href="https://tcrf.net/File:TokiArcTokiIconF.png"><img src="../docs/assets/toki-reference/TokiArcTokiIconF.png" alt="Final Toki HUD portrait" width="72"></a><br>Final HUD portrait</td></tr>
</table>

*Historical reference illustrations from [The Cutting Room Floor](https://tcrf.net/Toki_(Arcade)); not images captured from the Pocket core. Click the images to view the original research files. These small illustrations are hosted in the documentation only, for historical comparison; no game artwork or ROMs are included in the core ZIP.*

### An earlier face, an earlier profile

The early character is identifiable by the different forehead and fierce expression. The arcade graphics also contain a [different HUD portrait](https://tcrf.net/File:TokiArcTokiIconP.png) versus the [final portrait](https://tcrf.net/File:TokiArcTokiIconF.png). The Japanese title screen even shows the scowling design in the original game: compare [JuJu Densetsu](https://tcrf.net/File:TokiArcIntroJP.png) with [Toki Europe](https://tcrf.net/File:TokiArcIntroINT.png).

### Arcade Extras — available in Core Settings

| Setting | What it offers |
|---|---|
| **Early Toki** | Optional early design toggle — inspired by the early sprite graphics documented by TCRF. |
| **Title Screen** | Toki / JuJu Densetsu. |
| **Victory Animations** | Original, stage-specific, default, or six alternate selections. TCRF documents seven total victory sequences including the final default. |
| **Ice Platform** | Original / Alternate A / Alternate B; compare [unused ice-platform graphics](https://tcrf.net/Toki_(Arcade)#Referenced_Graphics). |
| **Blastums Attacks** | Original horizontal behavior or vertical option; use Reset Game to apply reset-latched settings. |

These are actual P024 Core Settings entries. Individual extras, all regional combinations, high-score SD persistence and Dock multiplayer have not been exhaustively re-qualified on the repackaged core. TCRF also documents missing enemies, backgrounds and other cut graphics; those are **historical research**, not a claim they are playable in this core.

### More settings

Optional autofire (5–30 Hz), weapon choice, sneakers, helmet, infinite lives, invincibility (not against pits), timer freeze, disable flying skulls and start-stage selection. All cheats are off / original by default. Save High Scores is included; after entering initials, select the action, resume for a few seconds, then Quit. Physical save persistence still needs confirmation.

<a name="guide-history"></a>

## 💡 Did you know?

- **Two names:** The Japanese arcade release is called JuJu Densetsu.
- **Six adventures:** The original journey crosses jungles, water, ice and volcanic terrain.
- **Helmet power:** A football helmet protects Toki from certain overhead hazards; rabbit-foot power-ups improve jumping.
- **Not your usual weapon:** Toki attacks by spitting energy projectiles, upgraded as you progress.

*Game history sources: [Arcade History — JuJu Densetsu](https://www.arcade-history.com/game/1235).*

<a name="play-tips"></a>

<a name="guide-tips"></a>

## 🏆 Playing tips

Look for the helmet and jumping power-ups in the original arcade game; use firing and jumping together.

[Report a bug](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-board"></a>

<a name="guide-board"></a>

## 🛠️ Inside the arcade hardware

- **Main processor:** 68000 + Z80
- **Sound hardware:** YM3812 + OKI6295
- **Original display:** Horizontal.

[Arcade History — JuJu Densetsu](https://www.arcade-history.com/game/1235) — historical arcade and hardware references. Original arcade features are not a claim of Pocket feature qualification.

## 📋 Game information

| | Details |
| --- | --- |
| Arcade developer/publisher | TAD Corporation |
| Original arcade era | 1989 |
| Genre | Side-scrolling action platformer |
| Main processor | 68000 + Z80 |
| Sound hardware | YM3812 + OKI6295 |
| Core platform | Analogue Pocket |
| Pocket port | BAZSET |
| Core snapshot | P024 |
| Status | Released — owner-play-tested P024 baseline (0.24.4 package) |

<a name="play-controls"></a>

<a name="guide-buttons"></a>

## 🎮 Pocket controls

<img src="../docs/assets/controls-toki.svg" alt="Illustrated Toki control guide" width="850">

| Button | Action (release metadata) |
| --- | --- |
| D-pad | Move |
| A | Fire |
| B | Jump |
| R | Pause |
| L | Capture high scores (player 1) |
| START | Start |
| SELECT | Coin |

<a name="pocket-setup"></a>

<a name="guide-install"></a>

## 📥 Installation / getting started

[**Download the ROM-free Toki Pocket ZIP**](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Toki/Toki_Pocket.zip) · [BAZSET ROM Builder tutorial](../docs/ROM_BUILDER_GUIDE.md)

1. Extract the ZIP. Copy `Cores`, `Platforms` and `Assets` to your SD card root.
2. Run `BAZSET_Toki_ROM_Builder.exe` (native Windows tool, no Python installation required).
3. Choose World or Japan and select your own lawful ROM ZIP or folder. World uses `toki.zip`; Japan uses `juju.zip` plus parent `toki.zip` if needed, or a compatible merged `toki.zip`.
4. Choose the SD root and click **VERIFY & BUILD ROM**. It checks chip CRCs, losslessly encodes graphics, and checks SHA-256 against the tested P024 output.
5. Safely eject and insert SD. Choose openFPGA > Arcade > Toki > toki_bazset, then select the built ROM.

| Variant | Expected SD path |
|---|---|
| World | `Assets/toki/common/Toki (World).rom` |
| Japan | `Assets/toki/common/JuJu Densetsu (Japan).rom` |

Each verified image is exactly 2,949,632 bytes. No game ROMs included. Both native builder outputs passed exact known-good SHA-256 checks and overwrite protection. Source and [Python CLI fallback](tools/prepare_rom.py) are also included in this repository.

<a name="guide-source"></a>

## ⚙️ Developer information & release notes

P024 owner-tested Pocket baseline, fitted with +0.142 ns timing slack; the public 0.24.4 package retains the same bitstream and loader bytes. Official openFPGA Library validator v0.7.0 passed (exit 0). No new hardware run was claimed for cosmetic packaging changes. Independent BAZSET Toki implementation with FX68K, TV80 and OPL2 upstream components. Their original license files and source notices are retained.

### Build

Open apf/src/fpga/ap_core.qpf in Intel Quartus Prime with Cyclone V device support
(target 5CEBA4F23C8), or invoke quartus_sh --flow compile from the
project directory using the project base name. No game ROMs are required
for synthesis. A newly built bitstream is not a hardware-tested release.

Pocket configuration metadata is under apf/. ROM preparation source is
under tools/. Original arcade game ROMs must be supplied separately.

Small, non-game build dependencies such as CPU microcode, fonts, and OSD
message tables are retained. No game program, graphics, audio or MCU ROM dumps
are included.

## Credits and research

- Original arcade: **TAD Corporation**; US distributor Fabtek.
- Original FPGA implementation and Pocket adaptation: **BAZSET**. Original component authors and license notices are retained with the source.
- CPU cores: [FX68K](https://github.com/ijor/fx68k) and TV80; original upstream authors and licenses in the source tree.
- OPL2 FPGA core: [Greg Taylor and contributors](https://github.com/gtaylormb/opl2_fpga_MiSTer), LGPL; provenance in the source.
- Historical research and comparison animations: [The Cutting Room Floor — Toki (Arcade)](https://tcrf.net/Toki_(Arcade)), its community researchers and contributors, including the linked original research and BackintoysTV interviews. See the full article for documented graphics, regional differences, and debug features.
- Arcade history artwork references as credited above; all game imagery belongs to the original rights holders.
- [Analogue openFPGA](https://www.analogue.co/developer/docs/openfpga/overview) framework.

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
