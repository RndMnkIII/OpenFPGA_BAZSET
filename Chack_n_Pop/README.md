<div align="center">

<img src="../docs/assets/bazset-logo-transparent.png" alt="BAZSET" width="220">

<h3>OpenFPGA COLLECTION</h3>

<img src="https://cdn.antstream.com/drupal-files/styles/cover_fullsize/aspublic/game/chackn-pop_taito_arcade_game-image.jpg" alt="Chack'n Pop arcade artwork" width="520">

# Chack'n Pop

**TAITO • 1983 • ANALOGUE POCKET**

![Core](https://img.shields.io/badge/CORE-B01-8b5cf6?style=for-the-badge)
![Platform](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge)
![Release](https://img.shields.io/badge/POCKET-Download_available-2ea44f?style=for-the-badge)

[![Download](https://img.shields.io/badge/DOWNLOAD-Pocket_Core_B01-238636?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Chack_n_Pop/ChacknPop_Pocket.zip)

[Game post on Patreon](https://www.patreon.com/bazset/posts/chackn-pop-taito-177447582) • [Follow BAZSET](https://www.patreon.com/c/bazset) • [X / Twitter](https://x.com/bazset_) • [FPGA Source](source/) • [All BAZSET Cores](../)

</div>

---

## 🕹️ Welcome to Chack'n Pop!

Before Bubble Bobble became an arcade sensation, Taito introduced this wonderfully quirky maze game.

Guide Chack through colourful mazes, walk across ceilings, dodge monsters and use carefully timed bombs to rescue the stolen hearts. Just remember — your own bombs can kill you too!

Now available on the Analogue Pocket through the BAZSET openFPGA project.

## 📸 Screenshots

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

## 💡 Did you know?

- **Before Bubble Bobble:** The Monstas and Mightas from Chack'n Pop would later appear in Taito's famous arcade classic.
- **Watch those eggs!** Monster eggs change colour as they approach hatching. When they turn red, you're running out of time.
- **A little arcade mystery:** The game displays a 1983 copyright date, although Arcade History records its Japanese arcade release as April 1984.
- **A glimpse of the future:** Arcade History reports unused sprites resembling Bubble Bobble's wind-up enemy, Zen-Chan, in the original graphics data.

*Game history sources: [Arcade History](https://www.arcade-history.com/?id=429&n=chackn-pop&page=detail) and [Collected Games](https://collected.games/catalog/games/chackn-pop/).*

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

## 🎮 Pocket controls

| Button | Action |
| --- | --- |
| D-pad | Movement |
| B | Left bomb |
| A | Right bomb |
| SELECT | Insert coin |
| START | Start game |
| R | Pause |
| X | Service |

## 📥 Installation

1. [Download the Pocket core ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Chack_n_Pop/ChacknPop_Pocket.zip).
2. Extract the Pocket folders onto the root of your SD card.
3. Use the supplied ROM preparation tools with your own lawful `chaknpop.zip` arcade ROM set.
4. Make sure the generated `chaknpop.rom` is placed in `Assets/chaknpop/common/` on the SD card.
5. Launch Chack'n Pop from the openFPGA menu.

> **No copyrighted game ROMs are included.** The original arcade ROMs must be supplied separately.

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

Keep up with the latest arcade FPGA cores, beta releases, development news and community discussions.

[![Patreon](https://img.shields.io/badge/FOLLOW-Patreon-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/c/bazset)
[![X](https://img.shields.io/badge/FOLLOW-%40bazset__-181818?style=for-the-badge&logo=x&logoColor=white)](https://x.com/bazset_)

**Happy Gaming!**

</div>
