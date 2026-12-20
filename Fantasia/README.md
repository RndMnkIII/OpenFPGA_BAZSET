<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/fantasia/"><img src="../docs/assets/references/expro02/expro02-title.webp" alt="EXPRO-02 Arcade Collection marquee" width="800"></a>

# EXPRO-02 Arcade Collection

**KANEKO • COMAD • 1990–2002 • ANALOGUE POCKET**

![Core](https://img.shields.io/badge/CORE-1.0.0-8b5cf6?style=for-the-badge) ![Platform](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![Release](https://img.shields.io/badge/POCKET-Download_available-2ea44f?style=for-the-badge) ![Games](https://img.shields.io/badge/GAMES-34_sets-f5bc2b?style=for-the-badge)

[![Download](https://img.shields.io/badge/DOWNLOAD-Pocket_Core_1.0.0-238636?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Fantasia/EXPRO02_Pocket.zip)

[![How to install](https://img.shields.io/badge/START_HERE-ROM_Builder_Tutorial-f5bc2b?style=for-the-badge)](../docs/ROM_BUILDER_GUIDE.md)

[Follow BAZSET](https://www.patreon.com/c/bazset) • [X / Twitter](https://x.com/bazset_) • [FPGA Source](source/) • [All BAZSET Cores](../)

[Controls](#play-controls) &nbsp; · &nbsp; [Setup](#pocket-setup) &nbsp; · &nbsp; [Playing tips](#play-tips) &nbsp; · &nbsp; [Hardware](#arcade-board) &nbsp; · &nbsp; [Gallery](#arcade-gallery)

</div>


**ROM generation:** [native Windows ROM Builder](BAZSET_EXPRO02_ROM_Builder.exe) (recommended) or the [MRA + EXP2 recipes and compatibility notes](mra/README.md).

---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Games](#game-list) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Known issues](#known-issues) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/fantasia/) · [Compatibility](../docs/COMPATIBILITY.md)

**Released · 1.0.0 · Horizontal and vertical games**

Tested by BAZSET on a real Analogue Pocket. Not every one of the 34 sets has been played on hardware.

**One-credit challenge**

Claim 80% of the screen before the timer runs out — and never get caught out in the open while you're drawing.

## 🕹️ Welcome to the EXPRO-02 Arcade Collection!

In 1990 Kaneko took the classic *Qix* formula, put a hidden picture behind the playfield and created **Gals Panic** — one of the most successful Qix-style games ever made. Its EXPRO-02 board added zoom and scroll effects, and a few years later Korea's Comad built a whole family of look-alike games on similar hardware: **Fantasia**, **New Fantasia**, **Fantasy '95**, **Miss World '96**, **Super Model**, **Zip & Zap** and more.

Steer your marker around the edge, cut into the playfield to claim territory and reveal the picture underneath, while the bouncing enemies try to catch your unfinished line.

This core brings **34 game sets** from that family to the Analogue Pocket through the BAZSET openFPGA project.

> **Adult content:** several games in this family contain nudity (sets marked *Nude* or *Explicit*). Choose your sets accordingly.

| Pocket guide | Qix-style puzzle · 1.0.0 |
| :--- | :--- |
| Original display | Horizontal and vertical, per game |
| Multiplayer | Not verified on Pocket |
| ROM input | Your own MAME ZIPs for each set (see [the game list](#game-list)) |

[Compatibility dashboard](../docs/COMPATIBILITY.md) · [What’s new](../docs/WHATS_NEW.md) · [Report a core issue](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-gallery"></a>

## 📸 Screenshots

<table>
<tr>
<td align="center" width="33%">
<img src="../docs/assets/references/expro02/pocket-gameplay-start.webp" alt="Fantasia gameplay on the Analogue Pocket, start of a round" width="224"><br>
<b>Fantasia — a fresh round</b>
</td>
<td align="center" width="33%">
<img src="../docs/assets/references/expro02/pocket-gameplay-reveal.webp" alt="Fantasia gameplay on the Analogue Pocket, first area claimed" width="224"><br>
<b>Fantasia — claiming territory</b>
</td>
<td align="center" width="33%">
<img src="../docs/assets/references/expro02/sim-gals-panic-intro.webp" alt="Gals Panic EXPRO-02 attract intro" width="224"><br>
<b>Gals Panic — EXPRO-02 intro</b>
</td>
</tr>
</table>

*The two Fantasia images are BAZSET's own captures from an Analogue Pocket during development. The Gals Panic image is a frame from BAZSET's simulation of this core's logic running the game's own program; it is not a Pocket screen capture. Game imagery © its respective rights holders (Kaneko, Comad).*

<a name="guide-history"></a>

## 💡 Did you know?

- **Qix with a twist:** Gals Panic asks you to reveal 80% of a silhouetted picture within the time limit while avoiding the enemies, a Qix-style rule set Kaneko had already explored on Taito's *Super Qix*.
- **The EXPRO-02 upgrade:** The EXPRO-02 version of Gals Panic added zoom-in/zoom-out scroll effects and new "Push Start" and "100% Clear" screens. Taito distributed it in Japan.
- **Family resemblance:** MAME's driver notes that the Comad games run on hardware similar to Gals Panic. Fantasy '95 was published by Hi-max Technology, but it runs on a Comad PCB.
- **Regional edits:** In the Korean EXPRO-02 version of Gals Panic, the pictures of the girls are replaced by objects or animals.

*Game history sources: [Arcade History — Gals Panic!](https://www.arcade-history.com/game/922/), [Wikipedia — Gals Panic](https://en.wikipedia.org/wiki/Gals_Panic), [Giant Bomb — Gals Panic](https://www.giantbomb.com/gals-panic/3030-27129/) and the MAME `galpanic` driver notes.*

<a name="play-tips"></a>

<a name="guide-tips"></a>

## 🏆 Playing tips

Small, quick cuts along the edge are far safer than long greedy lines. Enemies can only hurt you while you're out in the open, so finish each line before they turn towards you.

[Report a bug](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-board"></a>

<a name="guide-board"></a>

## 🛠️ Inside the arcade hardware

- **Main processor:** Motorola 68000
- **Sound hardware:** OKI MSM6295 ADPCM
- **Graphics:** two 256 × 256 bitmap layers, a Kaneko VU-002 sprite generator and, on Kaneko's EXPRO-02 board, a VIEW2 tilemap chip.
- **Original display:** Horizontal or vertical, depending on the game.

Original arcade features are not a claim of Pocket feature qualification.

## 📋 Game information

| | Details |
| --- | --- |
| Developers | Kaneko, Comad and licensees |
| Years | 1990–2002 |
| Genre | Qix-style puzzle |
| Main processor | Motorola 68000 |
| Sound hardware | OKI MSM6295 |
| Core platform | Analogue Pocket |
| Pocket port | BAZSET |
| Core version | 1.0.0 |
| Core release date | December 20, 2026 |

<a name="game-list"></a>

## 🎰 Supported games (34 sets)

| Family | Sets (MAME name) |
| --- | --- |
| Gals Panic (Kaneko, EXPRO-02) | Export `galsnew`, US `galsnewu`, Japan `galsnewj`, Korea `galsnewk`, Taiwan `galsnewt` |
| Fantasia (Comad) | 940429 set 1 `fantasia`, 940307 `fantasiaa`, 940429 set 2 `fantasiab`, 940803 `fantasian` |
| New Fantasia / WOW New Fantasia | `newfant`, `newfanta`, `wownfant`, `wownfanta` |
| Fantasia II | Explicit `fantsia2`, Less Explicit `fantsia2a`, 1998 `fantsia2n` |
| Fantasy '95 | `fantsy95` |
| Miss World '96 / Miss Mister World '96 | `missw96`, `missw96a`, `missw96b`, `missw96c`, `missmw96` |
| Miss World 2002 | `missw02`, Daigom license `missw02d` |
| Super Miss World | `smissw` |
| Super Model / Super Model II | `supmodel`, `supmodl2` |
| Hot Night | `hotnight` |
| Gals Hustler | `galhustl`, `galhustla` |
| Pocket Gals V.I.P | `pgalvip`, `pgalvipa` |
| Zip & Zap | Explicit `zipzap`, Less Explicit `zipzapa` |

<a name="play-controls"></a>

<a name="guide-buttons"></a>

## 🎮 Pocket controls

<img src="../docs/assets/controls-expro02.svg" alt="Illustrated EXPRO-02 Arcade Collection control guide" width="850">

| Button | Action |
| --- | --- |
| D-pad | Movement |
| A | Shot |
| B | Shot 2 |
| X | Shot 3 (if used) |
| Y | Pause |
| SELECT | Insert coin |
| START | Start game |
| L | Tilt |
| R | Service |

Button names come from the core's packaged `input.json`. DIP switch settings are available as raw SWA/SWB bytes in the core settings menu.

<a name="pocket-setup"></a>

<a name="guide-install"></a>

## 📥 Installation

1. [Download the Pocket core ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Fantasia/EXPRO02_Pocket.zip).
2. Extract it to the root of your SD card, keeping the `Cores`, `Platforms`, `Presets` and `Assets` folders at the root.
3. On Windows 10/11, run `BAZSET_EXPRO02_ROM_Builder.exe` and select the MAME ZIPs you lawfully own.
4. Choose the game/revision and your SD card root. The builder writes the exact `.bin` file to `Assets/expro02/common/` and verifies its checksum.
5. Launch **EXPRO02** from the openFPGA **Arcade Multi** menu and pick the game.

Prefer MRA tools? See the [MRA + EXP2 guide](mra/README.md): the MRA output must be wrapped with the included `exp2_wrap.py` to make the Pocket asset.

> **No copyrighted game ROMs are included.** The original arcade ROMs must be supplied separately.

<a name="known-issues"></a>

## ⚠️ Known issues

- **CONTINUE screen text appears upside down** in Fantasia after losing a round. Gameplay is unaffected.
- **Miss World 2002 (`missw02`)** needs exact u81/u80 program chips; BAZSET has not been able to verify it with a real ROM set yet (33 of 34 sets verified byte-for-byte with both the builder and the MRA path).
- Not every set has been played on Pocket hardware. Please [report a bug](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml) if a game misbehaves.

<a name="guide-source"></a>

## ⚙️ Developer information

| Item | Details |
| --- | --- |
| FPGA target | Cyclone V 5CEBA4F23C8 |
| Build software | Intel Quartus Prime 17.0 |
| FPGA source | [source/](source/) |
| Build notes | [BUILD.md](BUILD.md) |
| Release provenance | [RELEASE_PROVENANCE.md](RELEASE_PROVENANCE.md) |
| ROM Builder source | Included in the release ZIP under `ROM_BUILDER_SOURCE/` |
| Required ROM asset | `Assets/expro02/common/<Game>.bin` — 11,534,352 bytes (EXP2 container) |

### Building from source

Open the Quartus project in [source/](source/) with Intel Quartus Prime and Cyclone V support (target 5CEBA4F23C8), or run `quartus_sh --flow compile ap_core` from the project directory. See [BUILD.md](BUILD.md).

No game ROMs are required for synthesis. A newly built bitstream is not a hardware-tested release.

### Pocket memory notes

The Pocket port keeps the two bitmap layers in the Pocket's PSRAM using synchronous burst mode. On real hardware the PSRAM never returns the first word of a chip row in that mode, so this core maps each 64-word block into its own row and never touches a row's first word. It also uses four single SDRAM reads per sprite row, as the MiSTer version does.

### Source code and credits

- [FPGA source code](source/)
- [MRA recipes and qualification](mra/README.md)
- [Notices and upstream credits](NOTICE.txt)
- [Licensing information](LICENSE)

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
