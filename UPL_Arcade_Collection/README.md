<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET"></a> &nbsp; **OPENFPGA COLLECTION**

<img src="../docs/assets/arcade/upl-arcade-collection.svg?v=robokid-3" width="800" alt="UPL Arcade Collection">

# UPL Arcade Collection

**UPL • 1987–1989 • ANALOGUE POCKET**

![Platform](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![Status](https://img.shields.io/badge/STATUS-IN%20DEVELOPMENT-d97706?style=for-the-badge) ![Games](https://img.shields.io/badge/GAMES-5-395f9f?style=for-the-badge)

**In development · P002 engineering candidate · No public release yet**

[Arcade website](https://bazset.github.io/OpenFPGA_BAZSET/#upl_arcade_collection) · [All cores](../) · [Follow BAZSET](https://www.patreon.com/c/bazset)

[Games](#games) · [Controls](#play-controls) · [Availability](#pocket-setup) · [Development](#development) · [Arcade history](#arcade-board)

</div>

---

## Games

Five UPL arcade classics in a single planned Arcade Multi core: colorful platforming, multidirectional combat, mechanical worlds and vertical shooting.

| Game | Year | MAME parent ZIP | Display | Genre |
| --- | --- | --- | --- | --- |
| **Ninja-Kid II** | 1987 | `ninjakd2.zip` | Horizontal | Action platformer |
| **Mutant Night** | 1987 | `mnight.zip` | Horizontal | Action platformer |
| **Ark Area** | 1988 | `arkarea.zip` | Horizontal | Multidirectional shooter |
| **Atomic Robo-Kid** | 1988 | `robokid.zip` | Horizontal | Scrolling shooter |
| **Omega Fighter** | 1989 | `omegaf.zip` | Vertical | Vertical shooter |

The development manifest also recognizes eleven additional sets: `ninjakd2a`, `ninjakd2b`, `ninjakd2c`, `rdaction`, `jt104`, `mnightj`, `robokidj`, `robokidj2`, `robokidj3`, `omegafa`, `omegafs`. Those variants have not yet been individually qualified.

### Ninja-Kid II (1987)

<img src="https://assets.nintendo.com/image/upload/ar_16%3A9%2Cb_auto%3Aborder%2Cc_lpad/b_white/f_auto/q_auto/dpr_1.5/c_scale%2Cw_500/store/software/switch/70010000006264/0e91e1164708e4341d3d62311ca1692fcff06d9e4f07b846aa7569421be00b75" alt="Ninja-Kid II historical gameplay reference" width="480">

Leap between ledges, use wall rebounds and tackle the monsters in every arena. [MAME hardware reference](https://adb.arcadeitalia.net/dettaglio_mame.php?game_name=ninjakd2).

*Reference imagery: Nintendo / HAMSTER; not a Pocket capture.*

### Mutant Night (1987)

<img src="https://www.nintendo.com/eu/media/images/06_screenshots/games_5/nintendo_switch_download_software_2/nswitchds_arcadearchivesmutantnight/NSwitchDS_ArcadeArchivesMutantNight_02.jpg" alt="Mutant Night historical gameplay reference" width="480">

Guide the unusual one-eyed hero through surreal alien stages and use power-ups to overcome enemies. [MAME hardware reference](https://adb.arcadeitalia.net/dettaglio_mame.php?game_name=mnight).

*Reference imagery: Nintendo / HAMSTER; not a Pocket capture.*

### Ark Area (1988)

<img src="https://www.nintendo.com/eu/media/images/10_share_images/games_15/nintendo_switch_download_software_1/2x1_NSwitchDS_ArcadeArchivesArkArea_image1280w.jpg" alt="Ark Area historical gameplay reference" width="480">

Survive waves of enemies across arena-like science-fiction battlefields. [MAME hardware reference](https://adb.arcadeitalia.net/dettaglio_mame.php?game_name=arkarea).

*Reference imagery: Nintendo / HAMSTER; not a Pocket capture.*

### Atomic Robo-Kid (1988)

<img src="https://i0.wp.com/thekingofgrabs.com/wp-content/uploads/2020/06/atomic-robo-kid-arcade-wide.png?fit=1200%2C900&amp;ssl=1" alt="Atomic Robo-Kid historical gameplay reference" width="480">

Fly through branching mechanical worlds, collect weapons and take on enormous bosses. [MAME hardware reference](https://adb.arcadeitalia.net/dettaglio_mame.php?game_name=robokid).

*Reference imagery: The King of Grabs; not a Pocket capture.*

### Omega Fighter (1989)

<img src="https://image.api.playstation.com/cdn/UP0571/CUSA13109_00/FREE_CONTENTmYFsshW08fOofH7nfG1K/RrBYlZUs_PREVIEW_SCREENSHOT4_175782.jpg" alt="Omega Fighter historical gameplay reference" width="480">

Risk point-blank attacks against giant enemy craft for higher scores. [MAME hardware reference](https://adb.arcadeitalia.net/dettaglio_mame.php?game_name=omegaf).

*Reference imagery: PlayStation / HAMSTER; not a Pocket capture.*

## Play controls

Planned Pocket controls: D-pad for movement, two action buttons (A/B, game-specific), Select for coin and Start for start. Omega Fighter uses its original vertical orientation. Physical Pocket and Dock controls remain unverified.

## Pocket setup

No public installable ZIP or ROM Builder is available yet. The planned core will use the standard BAZSET Arcade Multi layout and a ROM Builder for your own lawful MAME archives. Parent ROM conversion has been tested locally with all five games; the remaining variants still need testing. No game ROMs are distributed here.

## Development

- All five parent games completed a ten-frame real-ROM SDRAM-model simulation.
- Ninja-Kid II, Mutant Night, Ark Area and rotated Omega Fighter matched the sampled MAME frame 600 pixel-for-pixel.
- Atomic Robo-Kid matched frame 720 exactly and frame 3600 at 99.57% (48,943 of 49,152 pixels). No missed lines or frames in the checked run.
- FPGA fitting, timing, hardware tests, audio and extended gameplay qualification remain outstanding. This is not an installable release or a claim of full MAME parity.

## Arcade board

The games share a related UPL hardware family with framebuffer-based video. Atomic Robo-Kid and Omega Fighter extend the original platform with more elaborate scrolling and shooter gameplay. The collection uses the friendlier family name rather than the engineering label “UPL Framebuffer.”

[Atomic Robo-Kid historical flyer](https://flyers.arcade-museum.com/videogames/show/5085) · [MAME UPL hardware reference](https://github.com/mamedev/mame/blob/master/src/mame/upl/ninjakd2.cpp)

The marquee incorporates the original [Atomic Robo-Kid Japanese Mega Drive box art](https://gamesdb.launchbox-app.com/games/images/3655-atomic-robo-kid) character illustration (UPL/Treco).

Artwork and game images belong to their respective rights holders; reference screenshots are not BAZSET Pocket captures.

**Happy Gaming!**
