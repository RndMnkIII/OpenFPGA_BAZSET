<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#taito_f2"><img src="../docs/assets/arcade/taito-f2/marquee-20261212.webp" alt="Taito F2 Arcade Collection marquee" width="800"></a>

# Taito F2 Arcade Collection

**TAITO · 1988–1993 · ANALOGUE POCKET**

![Platform](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![Status](https://img.shields.io/badge/STATUS-RELEASED-16803c?style=for-the-badge)

**Released · 1.0.1 (P101) · Arcade Multi · 42 selectable arcade sets**

[![Download core](https://img.shields.io/badge/DOWNLOAD-1.0.1-16803c?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Taito_F2/Taito_F2_Pocket.zip) [![Windows ROM Builder](https://img.shields.io/badge/ROM_BUILDER-Windows-2563eb?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Taito_F2/BAZSET_Taito_F2_ROM_Builder.exe)

[Beginner ROM Builder tutorial](../docs/ROM_BUILDER_GUIDE.md)

[Arcade website](https://bazset.github.io/OpenFPGA_BAZSET/#taito_f2) · [All BAZSET cores](../README.md) · [Follow BAZSET](https://www.patreon.com/c/bazset)

[Controls](#play-controls) · [Availability](#pocket-setup) · [Game catalogue](#game-and-mame-rom-catalogue) · [Playing tips](#play-tips) · [Hardware](#arcade-board) · [Gallery](#arcade-gallery)

</div>


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

---

## Welcome to Taito F2!

Taito's late-1980s and early-1990s arcade family covers a wonderfully varied range of games: boxing, platforming, beat 'em ups, overhead rally racing, football, quiz games and shooting. I've brought the existing MiSTer FPGA implementation to Analogue Pocket as a single Arcade Multi core. Pick up a hammer in Don Doko Don, roll through twisting mazes in Cameltry, fight poachers in Growl, or take on the dramatic space battles of Metal Black.

| Pocket guide | Taito F2 Arcade Multi |
| --- | --- |
| Catalogue | 42 selectable sets (26 primary MAME 0.277 sets and 16 curated variants), 25 distinct hardware modes |
| Original display | Mixed horizontal and vertical (three CCW titles) |
| ROM input | Your own matching MAME ZIPs, listed below |
| Current status | Released; owner-approved P101 hardware test |
| Public downloads | [ROM-free core ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Taito_F2/Taito_F2_Pocket.zip) · [Windows ROM Builder](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Taito_F2/BAZSET_Taito_F2_ROM_Builder.exe) |

## Release notes — 1.0.1 (P101)

- Owner tested P101 on Analogue Pocket and approved it for public release on December 13, 2026.
- Final Blow: fixed the fitted 6bpp sprite-row corruption that caused vertical stripes across boxer portraits and fighters. Post-fit functional checks verified 768 row readouts and 12,288 pixels with zero mismatches, including 4bpp regression.
- Earlier hardware testing reported Don Doko Don, Growl, Dead Connection, Liquid Kids, Cameltry and Metal Black working well after flicker fixes.
- Quartus fit and constrained timing passed (+0.037 ns worst slack). The public ZIP retains the exact owner-tested bitstream.
- Full per-title and Dock/multiplayer qualification is not claimed. See [known issues](KNOWN_ISSUES.md).

## Game and MAME ROM catalogue

The released selection is the exact primary-set library from the upstream MRA descriptors, not a claim that every game has passed hardware validation. Years are as listed in those descriptors; regional copyright/release dates can differ.

| Game / selected version | Year | MAME ZIP | Original display |
| --- | ---: | --- | --- |
| Ah Eikou no Koshien (Japan) | 1990 | `koshien.zip` | Horizontal |
| Cameltry (World, YM2610) | 1989 | `cameltry.zip` | Horizontal |
| Crayon Shinchan Orato Asobo (Japan) | 1993 | `qcrayon2.zip` | Horizontal |
| Dead Connection (World) | 1992 | `deadconx.zip` | Horizontal |
| Dino Rex (World) | 1992 | `dinorex.zip` | Horizontal |
| Don Doko Don (World, rev 1) | 1989 | `dondokod.zip` | Horizontal |
| Drift Out (Europe) | 1991 | `driftout.zip` | Vertical (CCW) |
| Euro Champ '92 (World) | 1992 | `euroch92.zip` | Horizontal |
| Final Blow (World) | 1988 | `finalb.zip` | Horizontal |
| Football Champ / Euro Football Champ (World) | 1990 | `footchmp.zip` | Horizontal |
| Growl (World, Rev 1) | 1990 | `growl.zip` | Horizontal |
| Gun & Frontier (World) | 1990 | `gunfront.zip` | Vertical (CCW) |
| Liquid Kids (World) | 1990 | `liquidk.zip` | Horizontal |
| Mega Blast (World) | 1989 | `megablst.zip` | Horizontal |
| Metal Black (World) | 1991 | `metalb.zip` | Horizontal |
| PuLiRuLa (World, dual PCB) | 1991 | `pulirula.zip` | Horizontal |
| Quiz Chikyu Bouei Gun (Japan) | 1991 | `qzchikyu.zip` | Horizontal |
| Quiz Crayon Shinchan (Japan) | 1993 | `qcrayon.zip` | Horizontal |
| Quiz H.Q. (Japan) | 1990 | `quizhq.zip` | Horizontal |
| Quiz Jinsei Gekijoh (Japan) | 1992 | `qjinsei.zip` | Horizontal |
| Quiz Quest - Hime to Yuusha no Monogatari (Japan) | 1991 | `qzquest.zip` | Horizontal |
| Quiz Torimonochou (Japan) | 1990 | `qtorimon.zip` | Horizontal |
| Solitary Fighter (World) | 1991 | `solfigtr.zip` | Horizontal |
| Super Space Invaders '91 (World, rev 1) | 1990 | `ssi.zip` | Vertical (CCW) |
| The Ninja Kids (World) | 1990 | `ninjak.zip` | Horizontal |
| Thunder Fox (World, rev 1) | 1990 | `thundfox.zip` | Horizontal |

### Additional selectable ROM sets

These curated variants use the existing released FPGA hardware profiles. Parent ZIPs may be needed for split sets; availability in the builder is not a separate hardware-playtest claim.

| Game / variant | Matching MAME ZIP(s) |
| --- | --- |
| Cameltry (Japan) | `cameltryj.zip` + `cameltry.zip` |
| Dino Rex (Japan) | `dinorexj.zip` + `dinorex.zip` |
| Don Doko Don (Japan) | `dondokodj.zip` + `dondokod.zip` |
| Drift Out (Japan) | `driftoutj.zip` + `driftout.zip` |
| Euro Champ '92 (Japan) | `euroch92j.zip` + `euroch92.zip` |
| Final Blow (Japan) | `finalbj.zip` + `finalb.zip` |
| Hat Trick Hero (USA) | `htherou.zip` + `footchmp.zip` |
| Runark (Japan) | `runark.zip` + `growl.zip` |
| Gun & Frontier (Japan) | `gunfrontj.zip` + `gunfront.zip` |
| Mizubaku Daibouken (Japan) | `mizubaku.zip` + `liquidk.zip` |
| Mega Blast (Japan) | `megablstj.zip` + `megablst.zip` |
| Metal Black (Japan) | `metalbj.zip` + `metalb.zip` |
| PuLiRuLa (Japan) | `pulirulaj.zip` + `pulirula.zip` |
| Majestic Twelve (Japan) | `majest12j.zip` + `ssi.zip` |
| The Ninja Kids (Japan) | `ninjakj.zip` + `ninjak.zip` |
| Thunder Fox (Japan) | `thundfoxj.zip` + `thundfox.zip` |

## Play tips

- **Don Doko Don:** line up enemies before using the hammer; make the most of each platform.
- **Cameltry:** rotate the maze gradually to build momentum without overshooting turns.
- **Final Blow:** watch the other boxer's guard and timing before committing to a punch.
- **Metal Black:** collect energy and plan when to fire the beam.
- **Liquid Kids:** use the water attack to clear space and work through the platforms.
- **Growl:** keep moving and avoid being surrounded by enemies.

## Arcade board

The platform combines scrolling and scaling sprite hardware, multiple scrolling tile backgrounds, rotation/zoom effects on supported games, and Yamaha sound hardware. The Pocket port adapts the original memory architecture to the handheld's SDRAM and native video/controller interfaces. The original arcade orientation varies per title; rotation is title-specific; full per-title verification is not claimed.

[Upstream MiSTer core and hardware notes](https://github.com/MiSTer-devel/Arcade-TaitoF2_MiSTer) · [System 16 F2 hardware reference](https://www.system16.com/hardware.php?id=661)

## Play controls

| Pocket | Default mapping |
| --- | --- |
| D-pad | Direction / game-specific movement |
| A / B / X / Y | Actions 1–4; per-title mapping |
| L | Action 5, where used |
| R | Pause |
| Select | Coin |
| Start | Start |

Actions, analog conversion and multi-player layouts vary by game. Per-title input presets are included. Dock is not marked supported; multiplayer is not separately qualified.

## Pocket setup

**Released.** Download the [ROM-free core ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Taito_F2/Taito_F2_Pocket.zip) and included Windows GUI ROM Builder. Supply your own lawful matching game archives, run the builder and install the generated assets. Read the [standard ROM Builder guide](../docs/ROM_BUILDER_GUIDE.md) for the installation process. No game ROMs are distributed here.

## Arcade gallery

These are development simulator captures, not photographs of a Pocket running the game.

### Don Doko Don — colourful castle intro

<img src="../docs/assets/arcade/taito-f2/don-doko-don.png" alt="Don Doko Don — colourful castle intro" width="480">

*P041 simulator capture.*

### Cameltry — rotate the maze, guide the ball

<img src="../docs/assets/arcade/taito-f2/cameltry.png" alt="Cameltry — rotate the maze, guide the ball" width="480">

*P041 simulator capture.*

### Final Blow — repaired fighter sprites

<img src="../docs/assets/arcade/taito-f2/final-blow.png" alt="Final Blow — repaired fighter sprites" width="480">

*P052 simulator capture.*

[Original Don Doko Don sales flyer](https://flyers.arcade-museum.com/videogames/show/3186) · [Taito official corporate logo reference](https://taito.co.jp/en/corporate/mission-vision)

## Developer information

- Build source/framework_P101/ap_core.qpf with Quartus Prime Lite 17.0, target ap_core. The matching QSF/QIP, APF wrapper, constraints, source HDL and CPU implementation microcode are included; the latter are not arcade game ROMs.
- From source/framework_P101, run quartus_sh --flow compile ap_core -c ap_core. Bit-reverse each byte of the resulting compressed output_files/ap_core.rbf for Pocket bitstream.rbf_r. See [release receipt](RELEASE_RECEIPT.json) for exact tested hashes.
- Native GUI builder corresponding source and manifest: [source/rom_builder](source/rom_builder/).

## Credits

Original games and imagery: Taito and their respective rights holders. The colour marquee was supplied by BAZSET and features Don Doko Don characters. FPGA development builds on the [MiSTer-devel Taito F2 core](https://github.com/MiSTer-devel/Arcade-TaitoF2_MiSTer) and its contributors. Pocket adaptation and validation: BAZSET. [Corresponding source](source/) and [license notices](Licenses/) accompany this release. Original imagery and trademarks remain with their respective rights holders; this is not an official Taito product.

[Compatibility](../docs/COMPATIBILITY.md) · [What's new](../docs/WHATS_NEW.md) · [BAZSET arcade](https://bazset.github.io/OpenFPGA_BAZSET/#taito_f2)

## Follow BAZSET

[Patreon](https://www.patreon.com/c/bazset) · [X](https://x.com/bazset_)

**Happy Gaming!**


## Compatibility update

Compatibility update 1.0.1: Cameltry (Japan), Dino Rex (Japan), Don Doko Don (Japan), Drift Out (Japan), Euro Champ '92 (Japan), Final Blow (Japan), Hat Trick Hero (USA), Runark (Japan), Gun & Frontier (Japan), Mizubaku Daibouken (Japan), Mega Blast (Japan), Metal Black (Japan), PuLiRuLa (Japan), Majestic Twelve (Japan), The Ninja Kids (Japan), Thunder Fox (Japan). Existing FPGA bitstream unchanged. New ROMs are produced by the included Windows builder from your own MAME archives. No game ROMs included.
