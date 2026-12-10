<div align="center">

<img src="../Chack_n_Pop/tools/rom_builder/logo.jpg" alt="BAZSET" width="220">

<h3>BAZSET • ARCADE FPGA COLLECTION</h3>

<img src="https://i.imgur.com/XdOimJ9.jpg" alt="Toki reference artwork" width="520">

# Toki

**TAD CORPORATION • 1989 • ANALOGUE POCKET**

![CORE](https://img.shields.io/badge/CORE-P024-8b5cf6?style=for-the-badge)
![PLATFORM](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge)
![STATUS](https://img.shields.io/badge/STATUS-Source%20preview-d97706?style=for-the-badge)

[![Source](https://img.shields.io/badge/VIEW-Development_Source-8b5cf6?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/tree/main/Toki)

[Patreon](https://www.patreon.com/c/bazset) • [X / Twitter](https://x.com/bazset_) • [All BAZSET Cores](../)

</div>

---

## 🕹️ Welcome to Toki!

A wicked spell has turned our hero into an ape! Spit magical projectiles, leap over traps and battle enormous bosses as you rescue Miho and try to regain your human form.

## 📸 Screenshots & arcade history

<table>
<tr>
<td align="center" width="50%"><img src="https://i.blogs.es/094490/180719-mejores1989-19/450_1000.webp" alt="Arcade action" width="320"><br><b>Arcade action</b></td>
<td align="center" width="50%"><img src="https://www.retrobros.es/wp-content/uploads/2015/04/boss3-2.jpg" alt="Boss battle" width="320"><br><b>Boss battle</b></td>
</tr>
</table>

*Historical game and artwork references, not captures from the BAZSET Pocket core. Image sources: [Arcade History](https://www.arcade-history.com/game/1235), Xataka/Blogs.es and RetroBros arcade reference imagery; cover reference from Imgur. Game imagery belongs to its respective rights holders.*

## 💡 Did you know?

- **Two names:** The Japanese arcade release is called JuJu Densetsu.
- **Six adventures:** The original journey crosses jungles, water, ice and volcanic terrain.
- **Helmet power:** A football helmet protects Toki from certain overhead hazards; rabbit-foot power-ups improve jumping.
- **Not your usual weapon:** Toki attacks by spitting energy projectiles, upgraded as you progress.

*Game history sources: [Arcade History — JuJu Densetsu](https://www.arcade-history.com/game/1235).*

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
| Status | Source preview |

## 🎮 Pocket controls

| Button | Action (checked-in development metadata) |
| --- | --- |
| D-pad | Move |
| A | Fire |
| B | Jump |
| R | Pause |
| L | Capture high scores (player 1) |
| START | Start |
| SELECT | Coin |

## 📥 Installation / getting started

**Development source only.** There is no public installable ZIP in this folder. The checked-in [ROM preparation script](tools/prepare_rom.py) and [Pocket configuration](apf/) are available for developers; do not treat this source snapshot as a hardware-qualified release.

## ⚙️ Developer information & release notes

P024 Pocket development baseline; not a new release qualification. Independent BAZSET Toki implementation with FX68K, TV80 and OPL2 upstream components. Their original license files and source notices are retained.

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

---

<div align="center">

## Follow BAZSET

Keep up with the latest arcade FPGA cores, beta releases, development news and community discussions.

[![Patreon](https://img.shields.io/badge/FOLLOW-Patreon-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/c/bazset)
[![X](https://img.shields.io/badge/FOLLOW-%40bazset__-181818?style=for-the-badge&logo=x&logoColor=white)](https://x.com/bazset_)

**Happy Gaming!**

</div>
