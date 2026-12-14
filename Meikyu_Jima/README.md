<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#meikyu_jima"><img src="../docs/assets/arcade/meikyu_jima/marquee-color.webp" alt="Meikyū Jima — adapted Japanese-title marquee" width="800"></a>

# Meikyū Jima (迷宮島)

**IREM • 1988 • ANALOGUE POCKET**

![Platform](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![Status](https://img.shields.io/badge/STATUS-IN%20DEVELOPMENT-d97706?style=for-the-badge)

**In development — no public package, FPGA source or ROM Builder yet.**

[All BAZSET cores](../) · [Game info](#guide-history) · [Controls](#play-controls) · [Availability](#pocket-setup) · [Hardware](#arcade-board) · [Gallery](#arcade-gallery)

</div>

---

## At a glance

[Trivia](#guide-history) · [Tips](#play-tips) · [Hardware](#arcade-board) · [Controls](#play-controls) · [Development](#development-lab) · [Credits](#credits-and-references) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/#meikyu_jima) · [Compatibility](../docs/COMPATIBILITY.md)

**In development · Original Japanese arcade edition · Horizontal**

An earlier private handheld test loaded the game, but revealed graphical corruption. A revised private candidate has passed simulation, fitting and the timing gate; physical retesting is still required before release.

## 🕹️ Welcome to Meikyū Jima!

Irem's 1988 ice-themed maze puzzler challenges you to turn hazards into useful paths, line up blocks and collect the special bags in each room. Think ahead and keep an escape route open as you work your way through the labyrinth.

This project targets the original Japanese arcade edition (MAME set <code>kikcubic</code>) for Analogue Pocket. It is not the personalized title-screen build and is not a port of the NES game.

| Pocket guide | Maze / puzzle · Development |
| --- | --- |
| Original display | Horizontal |
| Original players | One or two, alternating |
| Target arcade ROM set | <code>kikcubic.zip</code> — Japan |
| Pocket hardware status | Private startup demonstrated on an earlier build; revised candidate not yet owner-tested |
| Windows ROM Builder | Private development only |
| Public package | None |

[Compatibility dashboard](../docs/COMPATIBILITY.md) · [What's new](../docs/WHATS_NEW.md)

<a name="arcade-gallery"></a>

## 📸 Artwork & arcade references

<p align="center"><img src="../docs/assets/arcade/meikyu_jima/marquee-color.webp" alt="Colour Japanese-title Meikyū Jima marquee" width="680"></p>

*Japanese-title collection marquee adapted from the artwork supplied by BAZSET. It is not presented as an unmodified historical marquee or a gameplay capture.*

- [Museum of the Game — original arcade entry](https://www.arcade-museum.com/Videogame/meikyuu-shima)
- [Arcade Italia — Japanese arcade set and reference imagery](https://adb.arcadeitalia.net/dettaglio_mame.php?game_name=kikcubic&lang=en)
- [Arcade History — original game reference](https://www.arcade-history.com/?id=1605&n=meikyuujima&page=detail)

Owner-approved Pocket gameplay screenshots and video will be added after hardware retesting. Historical imagery belongs to its respective rights holders.

<a name="guide-history"></a>

## 💡 Did you know?

- **Labyrinth Island:** The Japanese name 迷宮島 translates to Labyrinth Island.
- **A 1988 original:** Arcade History records the Japanese release in June 1988 and credits development to Nanao Corporation.
- **Two-button puzzle play:** The arcade board uses a four-way joystick and two action buttons, with solo or alternating two-player play.
- **A sweet bonus:** Ice cream and popsicle pickups add points as you solve the maze.

Historical references: [Arcade History](https://www.arcade-history.com/?id=1605&n=meikyuujima&page=detail), [Museum of the Game](https://www.arcade-museum.com/Videogame/meikyuu-shima) and [Arcade Italia](https://adb.arcadeitalia.net/dettaglio_mame.php?game_name=kikcubic&lang=en).

<a name="play-tips"></a>

## 🏆 Playing tips

Check the whole room before committing to a block arrangement. Use blocks to create safe paths, avoid isolating yourself with enemies nearby, and leave optional bonus pickups until you can reach them safely.

<a name="arcade-board"></a>

## 🛠️ Inside the arcade hardware

| Device | Original Japanese arcade |
| --- | --- |
| Main processor | Zilog Z80, approximately 3.58 MHz |
| Sound processor | Zilog Z80, approximately 3.58 MHz |
| Sound hardware | Yamaha YM2151 and DAC |
| Raster | 384 × 256, approximately 55 Hz |
| Controls | Four-way joystick, two action buttons |

Hardware references: [Arcade History](https://www.arcade-history.com/?id=1605&n=meikyuujima&page=detail) and [Arcade Italia](https://adb.arcadeitalia.net/dettaglio_mame.php?game_name=kikcubic&lang=en). These are original arcade specifications, not claims of Pocket feature qualification.

## 📋 Game information

| Item | Details |
| --- | --- |
| Publisher | Irem |
| Year | 1988 |
| Genre | Puzzle / maze |
| Edition | Japanese arcade — 迷宮島 |
| Platform | Analogue Pocket openFPGA |
| Pocket adaptation | BAZSET |
| Public release status | In development |

<a name="play-controls"></a>

## 🎮 Pocket controls

Draft mapping from the private candidate's configuration. Names and physical behavior are subject to final handheld qualification.

| Button | Draft action |
| --- | --- |
| D-pad | Movement |
| A | Action 1 |
| B | Action 2 |
| SELECT | Coin |
| START | Start |
| X | Start 2P |
| L | Service |
| R | Pause |

Dock, external controllers, alternate-player behavior and pause have not been fully verified.

## Development Lab

- Earlier private test: startup and gameplay observed; visual corruption remains the issue to resolve.
- Revised candidate: dedicated tile memory path passed 4,999 synthetic tile deadline checks with no missed deadlines or incorrect data.
- APF upload, synthesis, fitting and timing gate passed for the revised private candidate.
- Next: repeat gameplay on a real Pocket, check video, audio and controls; finalize the Japanese-edition packaging and attribution.
- Only publish a validated ROM-free package and complete corresponding source when redistribution rights and the release checks are satisfied.

<a name="pocket-setup"></a>

## 📥 ROM Builder & installation

There is no public download or installable package at present. The planned input is a personally supplied lawful original Japanese <code>kikcubic.zip</code> archive. The Windows ROM Builder and installation instructions will accompany a qualified release.

For existing released cores, see the [BAZSET illustrated ROM Builder guide](../docs/ROM_BUILDER_GUIDE.md).

## Credits and references

Original arcade game: Irem / Nanao. FPGA foundation: José Tejada Gómez (Jotego) and the [jtcores contributors](https://github.com/jotego/jtcores), using the open Vigilante hardware implementation and associated modules as a foundation. Pocket adaptation: BAZSET. MAME hardware documentation is a reference. This independent adaptation is not an official Jotego release or endorsement. Complete contributor credits, license notices and corresponding source will accompany any authorized binary distribution.

No commercial game ROMs, private builds or source code are distributed on this development page.

---

<div align="center">

## Follow BAZSET

[Watch BAZSET Sundays on Patreon](https://www.patreon.com/collection/2550315?view=expanded) · My FPGA video roundup

[![Patreon](https://img.shields.io/badge/CHAT%20%26%20QUIPS-Patreon-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/c/bazset) [![Discord](https://img.shields.io/badge/JOIN-Slop_Goblins-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/epjZXhukK) [![X](https://img.shields.io/badge/FOLLOW-%40bazset__-181818?style=for-the-badge&logo=x&logoColor=white)](https://x.com/bazset_)

[Explore the arcade](https://bazset.github.io/OpenFPGA_BAZSET/) · [All cores](../) · [Back to the top](#cabinet)

**Happy Gaming!**

</div>
