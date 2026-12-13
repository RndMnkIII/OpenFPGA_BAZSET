<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#taito_f2"><img src="../docs/assets/arcade/taito-f2/marquee-color.png" alt="Taito F2 Arcade Collection — authentic Don Doko Don characters" width="800"></a>

# Taito F2 Arcade Collection

**TAITO · 1988–1993 · ANALOGUE POCKET**

![Platform](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![Status](https://img.shields.io/badge/STATUS-IN%20DEVELOPMENT-d97706?style=for-the-badge)

**In development · Arcade Multi · 26 selectable arcade sets · No public release**

[Arcade website](https://bazset.github.io/OpenFPGA_BAZSET/#taito_f2) · [All BAZSET cores](../README.md) · [Follow BAZSET](https://www.patreon.com/c/bazset)

[Controls](#play-controls) · [Availability](#pocket-setup) · [Game catalogue](#game-and-mame-rom-catalogue) · [Playing tips](#play-tips) · [Hardware](#arcade-board) · [Gallery](#arcade-gallery)

</div>

---

## Welcome to Taito F2!

Taito's late-1980s and early-1990s arcade family covers a wonderfully varied range of games: boxing, platforming, beat 'em ups, overhead rally racing, football, quiz games and shooting. I'm bringing the existing MiSTer FPGA implementation to Analogue Pocket as a single Arcade Multi core. Pick up a hammer in Don Doko Don, roll through twisting mazes in Cameltry, fight poachers in Growl, or take on the dramatic space battles of Metal Black.

| Pocket guide | Taito F2 Arcade Multi |
| --- | --- |
| Catalogue | 26 primary MAME 0.277 sets, 25 distinct hardware modes |
| Original display | Mixed horizontal and vertical (three CCW titles) |
| ROM input | Your own matching MAME ZIPs, listed below |
| Current status | In development; private Pocket testing |
| Public downloads | None yet |

## Development status

- P041 private hardware feedback: Don Doko Don, Growl, Dead Connection, Liquid Kids, Cameltry and Metal Black were reported working well; the earlier background/sprite flicker has been addressed in those tests.
- Final Blow had vertical black stripes on character selection and transparent stripes through fighters. P052 reproduces corruption under an injected SDRAM-delay model and restores all 52 compared screenshots exactly to the clean simulation reference. Both 766-frame runs completed without scan or memory faults.
- P052 is an experimental hardware candidate. Final Blow's repair, full game coverage, Dock and multiplayer functionality remain to be verified on physical Pocket hardware. The simulation does not prove board-level timing or the cause on real hardware.
- Earlier reports include Drift Out orientation and Dino Rex logo artifacts; these remain on the test checklist until independently confirmed cleared.

## Game and MAME ROM catalogue

The planned selection is the exact primary-set library from the upstream MRA descriptors, not a claim that every game has passed hardware validation. Years are as listed in those descriptors; regional copyright/release dates can differ.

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

## Play tips

- **Don Doko Don:** line up enemies before using the hammer; make the most of each platform.
- **Cameltry:** rotate the maze gradually to build momentum without overshooting turns.
- **Final Blow:** watch the other boxer's guard and timing before committing to a punch.
- **Metal Black:** collect energy and plan when to fire the beam.
- **Liquid Kids:** use the water attack to clear space and work through the platforms.
- **Growl:** keep moving and avoid being surrounded by enemies.

## Arcade board

The platform combines scrolling and scaling sprite hardware, multiple scrolling tile backgrounds, rotation/zoom effects on supported games, and Yamaha sound hardware. The Pocket port adapts the original memory architecture to the handheld's SDRAM and native video/controller interfaces. The original arcade orientation varies per title; rotation behavior is still undergoing hardware validation.

[Upstream MiSTer core and hardware notes](https://github.com/MiSTer-devel/Arcade-TaitoF2_MiSTer) · [System 16 F2 hardware reference](https://www.system16.com/hardware.php?id=661)

## Play controls

| Pocket | Development mapping |
| --- | --- |
| D-pad | Direction / game-specific movement |
| A / B / X / Y | Actions 1–4; per-title mapping |
| L | Action 5, where used |
| R | Pause |
| Select | Coin |
| Start | Start |

Actions, analog conversion and multi-player layouts vary by game. Individual mappings, orientation and Dock controllers require final testing.

## Pocket setup

**Not publicly released.** An engineering Windows GUI ROM Builder has been tested locally with the 26 primary entries, but the public builder and installable ROM-free ZIP are not available yet. At release, users will supply their own lawful matching game archives, run the builder and install the generated assets. Read the [standard ROM Builder guide](../docs/ROM_BUILDER_GUIDE.md) to see the general process. No game ROMs are distributed here.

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

## Credits

Original games and imagery: Taito and their respective rights holders. The marquee uses genuine Don Doko Don flyer artwork and the existing approved Taito lettering, with a matching colour website variant. FPGA development builds on the [MiSTer-devel Taito F2 core](https://github.com/MiSTer-devel/Arcade-TaitoF2_MiSTer) and its contributors. Pocket adaptation and validation: BAZSET. Source and dependency notices will accompany any future public distribution.

[Compatibility](../docs/COMPATIBILITY.md) · [What's new](../docs/WHATS_NEW.md) · [BAZSET arcade](https://bazset.github.io/OpenFPGA_BAZSET/#taito_f2)

**Happy Gaming!**
