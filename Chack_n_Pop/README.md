<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#chack_n_pop"><img src="../docs/assets/readme/chaknpop.jpg" alt="Chack&#x27;n Pop arcade marquee" width="800"></a>

# Chack'n Pop

**TAITO • 1983 • ANALOGUE POCKET**

![Core](https://img.shields.io/badge/CORE-B01-8b5cf6?style=for-the-badge) ![Platform](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![Release](https://img.shields.io/badge/POCKET-Download_available-2ea44f?style=for-the-badge)

[![Download](https://img.shields.io/badge/DOWNLOAD-Pocket_Core_B01-238636?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Chack_n_Pop/ChacknPop_Pocket.zip)

[![How to install](https://img.shields.io/badge/START_HERE-ROM_Builder_Tutorial-f5bc2b?style=for-the-badge)](../docs/ROM_BUILDER_GUIDE.md)

[Game post on Patreon](https://www.patreon.com/bazset/posts/chackn-pop-taito-177447582) • [Follow BAZSET](https://www.patreon.com/c/bazset) • [X / Twitter](https://x.com/bazset_) • [FPGA Source](source/) • [All BAZSET Cores](../)

[Controls](#play-controls) &nbsp; · &nbsp; [Setup](#pocket-setup) &nbsp; · &nbsp; [Playing tips](#play-tips) &nbsp; · &nbsp; [Hardware](#arcade-board) &nbsp; · &nbsp; [Gallery](#arcade-gallery)

</div>

---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/#chack_n_pop) · [Compatibility](../docs/COMPATIBILITY.md)

**Released · B01 · Horizontal**

Not verified on Pocket.

**One-credit challenge**

Watch the eggs while you plan a route to the hearts. Can you free the first heart and get clear before the room gets crowded?

## 🕹️ Welcome to Chack'n Pop!

Before Bubble Bobble became an arcade sensation, Taito introduced this wonderfully quirky maze game.

Guide Chack through colourful mazes, walk across ceilings, dodge monsters and use carefully timed bombs to rescue the stolen hearts. Just remember — your own bombs can kill you too!

Now available on the Analogue Pocket through the BAZSET openFPGA project.

| Pocket guide | Maze / puzzle · B01 |
| :--- | :--- |
| Original display | Horizontal |
| Multiplayer | Not verified on Pocket |
| ROM input | `chaknpop.zip` |

[Compatibility dashboard](../docs/COMPATIBILITY.md) · [What’s new](../docs/WHATS_NEW.md) · [Report a core issue](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-gallery"></a>

## 📸 Screenshots

<details>
<summary>View the original arcade artwork</summary>

<p align="center">
<img src="https://cdn.antstream.com/drupal-files/styles/cover_fullsize/aspublic/game/chackn-pop_taito_arcade_game-image.jpg" alt="Chack'n Pop arcade artwork" width="520">
</p>

</details>

<table>
<tr>
<td align="center" width="50%">
<img src="https://thesplintering.files.wordpress.com/2022/07/review-chack-n-pop-the-splintering-nintendo-switch-video-game-80s-august-screenshot-1.png" alt="Chack'n Pop maze 3" width="320"><br>
<b>Maze 3 — rescuing the hearts</b>
</td>
<td align="center" width="50%">
<img src="https://assets.nintendo.com/image/upload/ar_16%3A9%2Cb_auto%3Aborder%2Cc_lpad/b_white/f_auto/q_auto/dpr_1.5/c_scale%2Cw_500/store/software/switch/70010000048285/afb82b464ffaa0f884d2fb5aa54400b3e46cc94ce244dbebaa5c8dd76564242e" alt="Chack'n Pop maze 8" width="320"><br>
<b>Maze 8 — things get tricky!</b>
</td>
</tr>
</table>

*Reference images of the Arcade Archives edition, not captures from this FPGA core. Artwork: [Antstream Arcade](https://www.antstream.com/game-info/chack%27n-pop/arcade). Screenshots: [The Splintering](https://thesplintering.com/2022/08/11/retro-video-game-review-chack-n-pop-taito-80s-august-special/) and [Nintendo](https://www.nintendo.com/us/store/products/arcade-archives-chackn-pop-switch/). Game imagery © TAITO Corporation.*

<a name="guide-history"></a>

## 💡 Did you know?

- **Before Bubble Bobble:** The Monstas and Mightas from Chack'n Pop would later appear in Taito's famous arcade classic.
- **Watch those eggs!** Monster eggs change colour as they approach hatching. When they turn red, you're running out of time.
- **A little arcade mystery:** The game displays a 1983 copyright date, although Arcade History records its Japanese arcade release as April 1984.
- **A glimpse of the future:** Arcade History reports unused sprites resembling Bubble Bobble's wind-up enemy, Zen-Chan, in the original graphics data.

*Game history sources: [Arcade History](https://www.arcade-history.com/?id=429&n=chackn-pop&page=detail) and [Collected Games](https://collected.games/catalog/games/chackn-pop/).*

<a name="play-tips"></a>

<a name="guide-tips"></a>

## 🏆 Playing tips

Watch the egg colours; red means hatching is getting close. Plan your route before throwing bombs.

[Report a bug](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-board"></a>

<a name="guide-board"></a>

## 🛠️ Inside the arcade hardware

- **Main processor:** Zilog Z80
- **Sound hardware:** Dual AY-3-8910
- **Original display:** Horizontal.
- **Hardware family:** [System 16 — Taito Z80 hardware](https://www.system16.com/hardware.php?id=628).

[Arcade History](https://www.arcade-history.com/?id=429&n=chackn-pop&page=detail) · [Collected Games](https://collected.games/catalog/games/chackn-pop/) — historical arcade and hardware references. Original arcade features are not a claim of Pocket feature qualification.

## 📋 Game information

| | Details |
| --- | --- |
| Developer | Taito Corporation |
| Copyright year | 1983 |
| Genre | Maze / Puzzle / Platformer |
| Main processor | Zilog Z80 |
| Sound hardware | Dual AY-3-8910 |
| Core platform | Analogue Pocket |
| Pocket port | BAZSET |
| Core version | B01 |
| Core release date | December 6, 2026 |

<a name="play-controls"></a>

<a name="guide-buttons"></a>

## 🎮 Pocket controls

<img src="../docs/assets/controls-chack_n_pop.svg" alt="Illustrated Chack'n Pop control guide" width="850">

| Button | Action |
| --- | --- |
| D-pad | Movement |
| B | Left bomb |
| A | Right bomb |
| SELECT | Insert coin |
| START | Start game |
| R | Pause |
| X | Service |

<a name="pocket-setup"></a>

<a name="guide-install"></a>

## 📥 Installation

1. [Download the Pocket core ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Chack_n_Pop/ChacknPop_Pocket.zip).
2. Extract the Pocket folders onto the root of your SD card.
3. Use the supplied ROM preparation tools with your own lawful `chaknpop.zip` arcade ROM set.
4. Make sure the generated `chaknpop.rom` is placed in `Assets/chaknpop/common/` on the SD card.
5. Launch Chack'n Pop from the openFPGA menu.

> **No copyrighted game ROMs are included.** The original arcade ROMs must be supplied separately.

<a name="guide-source"></a>

## ⚙️ Developer information

Source from the current Pocket project. Taito hardware; BAZSET Pocket port.

| Item | Details |
| --- | --- |
| FPGA target | Cyclone V 5CEBA4F23C8 |
| Build software | Intel Quartus Prime |
| FPGA project | [apf/src/fpga/ap_core.qpf](apf/src/fpga/ap_core.qpf) |
| Pocket configuration | [apf/](apf/) |
| ROM preparation source | [tools/](tools/) |
| Required ROM asset | `chaknpop.rom` — 77,824 bytes |

### Building from source

Open `apf/src/fpga/ap_core.qpf` in Intel Quartus Prime with Cyclone V device support (target 5CEBA4F23C8), or invoke `quartus_sh --flow compile` from the project directory using the project base name.

No game ROMs are required for synthesis. A newly built bitstream is not a hardware-tested release.

Pocket configuration metadata is under `apf/`. ROM preparation source is under `tools/`. Original arcade game ROMs must be supplied separately.

Small, non-game build dependencies such as CPU microcode, fonts, and OSD message tables are retained. No game program, graphics, audio or MCU ROM dumps are included.

### Source code and credits

- [FPGA source code](source/)
- [ROM preparation tools](tools/)
- [Vendor provenance and upstream credits](source/vendor/PROVENANCE.md)
- [Licensing information](LICENSE)

---

<div align="center">

## Follow BAZSET

[Watch BAZSET Sundays on Patreon](https://www.patreon.com/bazset/posts/bazset-sunday-12-178078227?utm_medium=clipboard_copy&utm_source=copyLink&utm_campaign=postshare_creator&utm_content=join_link) · My FPGA video roundup

<a href="https://discord.gg/epjZXhukK"><img src="../docs/assets/slop-goblin.svg" alt="Join Slop Goblins on Discord" width="54"></a>

Follow my arcade builds on [Patreon](https://www.patreon.com/c/bazset) for Quips and previews, catch new releases on [X](https://x.com/bazset_), or join me in [Slop Goblins](https://discord.gg/epjZXhukK) to talk arcade hardware.

[![Patreon](https://img.shields.io/badge/CHAT%20%26%20QUIPS-Patreon-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/c/bazset) [![Discord](https://img.shields.io/badge/JOIN-Slop_Goblins-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/epjZXhukK) [![X](https://img.shields.io/badge/FOLLOW-%40bazset__-181818?style=for-the-badge&logo=x&logoColor=white)](https://x.com/bazset_)

[Explore the arcade](https://bazset.github.io/OpenFPGA_BAZSET/) · [All cores](../) · [Back to the top](#cabinet)

**Happy Gaming!**

</div>
