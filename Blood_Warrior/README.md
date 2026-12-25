<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#blood_warrior"><img src="../docs/assets/readme/bloodwar.jpg" alt="Blood Warrior arcade marquee" width="800"></a>

# Blood Warrior

**KANEKO • 1994 • ANALOGUE POCKET**

![CORE](https://img.shields.io/badge/CORE-R16%20(0.1.1)-8b5cf6?style=for-the-badge) ![PLATFORM](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![STATUS](https://img.shields.io/badge/STATUS-Hardware%20tested-2ea44f?style=for-the-badge)

[![Download](https://img.shields.io/badge/DOWNLOAD-Pocket_Core-238636?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Blood_Warrior/BloodWarrior_Pocket.zip)

[![How to install](https://img.shields.io/badge/START_HERE-ROM_Builder_Tutorial-f5bc2b?style=for-the-badge)](../docs/ROM_BUILDER_GUIDE.md)

[Game post on Patreon](https://www.patreon.com/bazset/posts/blood-warrior-177836765) • [Follow BAZSET](https://www.patreon.com/c/bazset) • [X / Twitter](https://x.com/bazset_) • [All BAZSET Cores](../)

[Controls](#play-controls) &nbsp; · &nbsp; [Setup](#pocket-setup) &nbsp; · &nbsp; [Playing tips](#play-tips) &nbsp; · &nbsp; [Hardware](#arcade-board) &nbsp; · &nbsp; [Gallery](#arcade-gallery)

</div>


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/#blood_warrior) · [Compatibility](../docs/COMPATIBILITY.md) · [Setup](../docs/ROM_BUILDER_GUIDE.md)

**Released · R16 (0.1.1) · Horizontal**

Not verified on Pocket.

**One-credit challenge**

Pick one opponent and spend the first round finding the limit of their reach. Step just outside it and punish the miss.

## 🕹️ Welcome to Blood Warrior!

Martial arts warriors face off in this dramatic one-on-one arcade fighter from Kaneko. Time your attacks, mix punches and kicks, and outmanoeuvre your opponent in the game's historical fantasy setting.

| Pocket guide | Fighting · R16 (0.1.1) |
| :--- | :--- |
| Original display | Horizontal |
| Multiplayer | Not verified on Pocket |
| ROM input | `bloodwar.zip` |

[Compatibility dashboard](../docs/COMPATIBILITY.md) · [What’s new](../docs/WHATS_NEW.md) · [Report a core issue](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/bloodwar"><img src="../docs/assets/references/blood_warrior/mame/bloodwar.png" alt="Blood Warrior (World) — original arcade gameplay screenshot" width="220"></a><br><b>Blood Warrior (World)</b><br><a href="https://data.spludlow.co.uk/mame/machine/bloodwar">MAME set: bloodwar</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/oedfight"><img src="../docs/assets/references/blood_warrior/mame/oedfight.png" alt="Oedo Fight (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Oedo Fight (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/oedfight">MAME set: oedfight</a></td></tr>
</table>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
## Verified original arcade game and hardware data

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/bloodwar">bloodwar</a></td><td>Blood Warrior</td><td>1994</td><td>Kaneko</td><td>2</td><td>320×240, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 16.00 MHz</td><td>OKI MSM6295 ADPCM @ 2.00 MHz</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/oedfight">oedfight</a></td><td>Oedo Fight (Japan, Bloodshed version)</td><td>1994</td><td>Kaneko</td><td>2</td><td>320×240, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 16.00 MHz</td><td>OKI MSM6295 ADPCM @ 2.00 MHz</td><td>joy 8-way, 4 button(s)</td></tr>
</tbody></table>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [BloodWarrior_Pocket.zip](BloodWarrior_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 | Controller 2 |
|---|---|---|
| A | Weak Punch | Weak Punch |
| B | Weak Kick | Weak Kick |
| X | Strong Punch | Strong Punch |
| Y | Strong Kick | Strong Kick |
| L | Pause | Pause |
| Start | Start | Start |
| Select | Coin | Coin |

*Packaged definition: Cores/bazset.BloodWarrior/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

## 🎬 BAZSET gameplay & release post

[![Watch the BAZSET Patreon post](https://img.shields.io/badge/BAZSET-Patreon_gameplay_post-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/bazset/posts/blood-warrior-177836765)

View the original BAZSET post for gameplay footage and release information. Patreon may require sign-in to view the media.

<a name="arcade-gallery"></a>

## 📸 Screenshots & arcade history

<details>
<summary>View the original arcade artwork</summary>

<p align="center">
<img src="../docs/assets/references/blood_warrior/blood-warrior-reference-artwork-8ea7c0ed.webp" alt="Blood Warrior reference artwork" width="520">
</p>

</details>

<table>
<tr>
<td align="center" width="50%"><img src="../docs/assets/references/blood_warrior/arcade-match-reference-0a9dd61d.webp" alt="Arcade match reference" width="320"><br><b>Arcade match reference</b></td>
<td align="center" width="50%"><img src="../docs/assets/references/blood_warrior/arcade-combat-ninjataro-vs-kappa-ecd8ce4d.webp" alt="Arcade combat — Ninjataro vs. Kappa" width="320"><br><b>Arcade combat — Ninjataro vs. Kappa</b></td>
</tr>
</table>

*Historical game and artwork references, not captures from the BAZSET Pocket core. Image sources: IGDB cover reference, Blogger arcade screenshot and [MAME data / Spludlow](https://data.spludlow.co.uk/mame/machine/bloodwar) arcade screenshot. Game imagery belongs to its respective rights holders.*

<a name="guide-history"></a>

## 💡 Did you know?

- **Two names:** The overseas version is Blood Warrior; in Japan it is known as Oo-edo Fight.
- **A different visual style:** The fighters use digitized images of actors rather than conventional hand-drawn sprite art.
- **Shogun Warriors connection:** Arcade History groups Blood Warrior with the earlier 1992 fighting game.
- **Four attack buttons:** Weak and strong versions of punches and kicks give combat its familiar arcade fighting-game layout.

*Game history sources: [Arcade History](https://www.arcade-history.com/game/293) and [Loading Geek arcade reference](https://www.youtube.com/watch?v=Hp600-n86xQ).*

<a name="play-tips"></a>

<a name="guide-tips"></a>

## 🏆 Playing tips

Learn each fighter's weak and strong punch/kick buttons before experimenting with special moves.

[Report a bug](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-board"></a>

<a name="guide-board"></a>

## 🛠️ Inside the arcade hardware

- **Main processor:** Motorola 68000 (Kaneko arcade hardware)
- **Sound hardware:** Sample-based arcade sound
- **Original display:** Horizontal.

[Arcade History](https://www.arcade-history.com/game/293) · [Loading Geek arcade reference](https://www.youtube.com/watch?v=Hp600-n86xQ) — historical arcade and hardware references. Original arcade features are not a claim of Pocket feature qualification.

## 📋 Game information

| | Details |
| --- | --- |
| Arcade developer/publisher | Kaneko |
| Original arcade era | 1994 |
| Genre | One-on-one fighting |
| Main processor | Motorola 68000 (Kaneko arcade hardware) |
| Sound hardware | Sample-based arcade sound |
| Core platform | Analogue Pocket |
| Pocket port | BAZSET |
| Core snapshot | R16 (0.1.1) |
| Status | Hardware tested |

<a name="play-controls"></a>

<a name="guide-buttons"></a>

## 🎮 Pocket controls

<img src="../docs/assets/controls-blood_warrior.svg" alt="Illustrated Blood Warrior control guide" width="850">

| Button | Action |
| --- | --- |
| D-pad | Move |
| A | Weak punch |
| B | Weak kick |
| X | Strong punch |
| Y | Strong kick |
| L | Pause |
| START | Start |
| SELECT | Coin |

<a name="guide-source"></a>

## ⚙️ Developer information & release notes

BAZSET openFPGA core. Public R16 is based on the hardware-tested R14 graphics fix, with the game-derived Toybox descriptor tables removed from FPGA initialization. R16 also shortens the SDRAM arbitration path while preserving its cycle timing. R16 reads descriptors directly from the user's own original MCU ROM. The original ROM layout and checksum are unchanged. R16 passed FPGA timing, package validation, and a successful hands-on Analogue Pocket test by BAZSET.

<a name="pocket-setup"></a>

### Install

Download BloodWarrior_Pocket.zip from this folder. Extract Cores, Platforms and Assets to the root of your Pocket SD card. Run the included standalone Windows BAZSET ROM Builder. Approve the two official MAME reference downloads or select matching local files. Choose your legally obtained bloodwar.zip and SD root; the builder verifies and emits Assets/bloodwar/common/Blood Warrior (World).rom. Previously verified R14 assets are byte-identical. No ROMs are included.

### Source

See [BUILD.md](BUILD.md) for FPGA and builder compilation, [NOTICE.txt](NOTICE.txt) for attribution, and [LICENSE](LICENSE) for licensing. MAME reference C++ files are fetched only with the user's consent; the pinned compatible versions are verified locally and not redistributed.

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


## Compatibility update

Compatibility update 0.1.1: Oedo Fight (Japan). Existing FPGA bitstream unchanged. New ROMs are produced by the included Windows builder from your own MAME archives. No game ROMs included. The builder now uses readable game-title filenames; rebuild existing ROMs if desired.
