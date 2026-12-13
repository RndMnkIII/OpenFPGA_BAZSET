<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#seta_68k"><img src="../docs/assets/readme/seta-68k-collection-marquee.jpg" alt="Seta 68K collection marquee adapted from original Dragon Unit/Castle of Dragon artwork" width="960"></a>

# Seta 68K Arcade Collection

**Seta hardware and partner developers · 1989–1995 · ANALOGUE POCKET**

![Platform](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![Status](https://img.shields.io/badge/STATUS-IN%20DEVELOPMENT-d97706?style=for-the-badge) ![Targets](https://img.shields.io/badge/TARGETS-27%20arcade%20sets-395f9f?style=for-the-badge)

**Under development · No public installable release.**

[All BAZSET Cores](../) · [Arcade collection](https://bazset.github.io/OpenFPGA_BAZSET/#seta_68k) · [Compatibility](../docs/COMPATIBILITY.md)

[Game targets](#planned-game-targets) · [Controls](#play-controls) · [Availability](#pocket-setup) · [Artwork](#arcade-gallery) · [Engineering](#development-status)

</div>

---

## At a glance

| | Details |
| --- | --- |
| Status | In development; simulation and implementation testing |
| Hardware family | Seta X1 custom chipset with Motorola 68000 |
| Candidate game profiles | 27 primary arcade sets, not a hardware-qualified compatibility list |
| Original display | Mixed horizontal and vertical |
| Physical Pocket / Dock | Not verified |
| Download | None |

## 🕹️ Welcome to Seta 68K!

An arcade multi-core project for Analogue Pocket spanning side-scrolling action, shoot-'em-ups, fighters, puzzles and arcade sports/racing games. Dragon Unit / Castle of Dragon, Daioh, J. J. Squawkers and Gundhara illustrate the varied games on this hardware family.

The design is an adaptation of ppriest's Seta MiSTer core, with Pocket-specific memory, video, audio, input and openFPGA interface work. The 27 games below are targets, not a promise of complete playability.

<a name="arcade-gallery"></a>

## 📸 Original arcade artwork & reference screenshots

<details>
<summary>View the original Dragon Unit arcade marquee and flyer</summary>
<p align="center"><a href="https://images.launchbox-app.com/4ba42157-60d0-475d-97c0-94667f77a940.jpg"><img src="../docs/assets/readme/seta-68k-dragon-unit.jpg" width="800" alt="Original Dragon Unit / Castle of Dragon arcade marquee"></a></p>
<p align="center"><img src="https://images.launchbox-app.com/16df4232-acb5-4221-b08d-87cebb675401.jpg" width="360" alt="Dragon Unit / Castle of Dragon original North American arcade advertisement flyer"></p>
</details>

<table>
<tr>
<td align="center" width="50%"><img src="https://raw.githubusercontent.com/ppriest/Arcade-Seta_MiSTer/53db7d86194da6d9e248c4dbf49691bc38ee9634/docs/screenshots/drgnunit/20260913_165328-screen.png" alt="Dragon Unit / Castle of Dragon - MiSTer reference" width="350"><br><b>Dragon Unit / Castle of Dragon</b></td>
<td align="center" width="50%"><img src="https://raw.githubusercontent.com/ppriest/Arcade-Seta_MiSTer/53db7d86194da6d9e248c4dbf49691bc38ee9634/docs/screenshots/daioh/20260912_184844-screen.png" alt="Daioh - MiSTer reference" width="350"><br><b>Daioh</b></td>
</tr>
<tr>
<td align="center" width="50%"><img src="https://raw.githubusercontent.com/ppriest/Arcade-Seta_MiSTer/53db7d86194da6d9e248c4dbf49691bc38ee9634/docs/screenshots/gundhara/20260912_185014-screen.png" alt="Gundhara - MiSTer reference" width="350"><br><b>Gundhara</b></td>
<td align="center" width="50%"><img src="https://raw.githubusercontent.com/ppriest/Arcade-Seta_MiSTer/53db7d86194da6d9e248c4dbf49691bc38ee9634/docs/screenshots/jjsquawk/20260912_185112-screen.png" alt="J. J. Squawkers - MiSTer reference" width="350"><br><b>J. J. Squawkers</b></td>
</tr>
</table>

*The collection header is a BAZSET-adapted Seta 68K marquee based on original Dragon Unit / Castle of Dragon artwork, with modified lettering; it is not the unaltered historic marquee. The original arcade marquee (preserved separately above) and flyer are from the [LaunchBox Games Database](https://gamesdb.launchbox-app.com/games/images/28876-dragon-unit). Screenshots are from [ppriest's upstream MiSTer project](https://github.com/ppriest/Arcade-Seta_MiSTer/tree/53db7d86194da6d9e248c4dbf49691bc38ee9634/docs/screenshots), not Pocket captures. Historical game imagery belongs to its respective rights holders.*

<a name="guide-history"></a>

## 💡 Did you know?

- The 1989 Dragon Unit / Castle of Dragon boards are listed under Athena / Seta in the arcade hardware driver.
- The Seta X1-010 has 16 sound voices, with PCM and wavetable modes.
- The family uses Motorola 68000 variants running at 8 or 16 MHz, with different sprite, tilemap and memory configurations.
- The original Wit's board supports four players; the Zombie Raid board uses a light-gun ADC. Those unusual input configurations remain Pocket qualification items.

*Sources: [MAME hardware driver](https://github.com/mamedev/mame/blob/master/src/mame/seta/seta.cpp) · [Upstream hardware and games notes](https://github.com/ppriest/Arcade-Seta_MiSTer/blob/53db7d86194da6d9e248c4dbf49691bc38ee9634/README.md) · [Dragon Unit arcade metadata](https://arcade.vastheman.com/minimaws/machine/drgnunit).*

<a name="play-tips"></a>
<a name="guide-tips"></a>

## 🏆 Playing tips

For Dragon Unit, experiment with attack, jump and crouch in short bursts against the original arcade enemies. In Daioh, the original six-button configuration lets you choose different shots and bombs. These are original arcade control references; they do not imply Pocket gameplay has been qualified.

<a name="arcade-board"></a>
<a name="guide-board"></a>

## 🛠️ Inside the arcade hardware

| Component | Role |
| --- | --- |
| Motorola 68000 (fx68k implementation) | 8/16 MHz game CPU |
| X1-001A / X1-002A | Sprite and floating-tilemap circuitry |
| X1-006 / X1-007 | Palette and blanking |
| X1-010 | 16-voice PCM and wavetable audio |
| X1-012 | Tilemap graphics |
| uPD71054C / ADC0834 | Timer and selected board-specific input functions |

The upstream reference uses a nominal 8 MHz pixel clock, 512 dots per line and 272 lines per frame (approximately 57.44 Hz); original board timings vary. The planned Pocket profiles use horizontal and rotated vertical output, with 320/384 by 224/240 active source geometries. Physical display alignment and refresh remain unverified.

The separate Seta DownTown / Twin Eagle / Thundercade boards with the W65C02 sub-CPU are outside this project's present scope.

<a name="planned-game-targets"></a>

## 📋 Planned game targets

The current development metadata contains 27 primary MRA-derived ROM profiles. The target archive names are provided for identification only. Alternate sets and clones are not promised.

| Game | Year | Manufacturer | MAME input ZIP | Display |
| --- | --- | --- | --- | --- |
| Athena no Hatena? | 1993 | Athena | `atehate.zip` | Horizontal |
| Blandia | 1992 | Allumer | `blandia.zip` | Horizontal |
| Block Carnival / Thunder & Lightning 2 | 1992 | Visco | `blockcar.zip` | Vertical |
| Daioh | 1993 | Athena | `daioh.zip` | Vertical |
| Dragon Unit / Castle of Dragon | 1989 | Athena / Seta | `drgnunit.zip` | Horizontal |
| Eight Forces | 1994 | Tecmo | `eightfrc.zip` | Vertical |
| Extreme Downhill (v1.5) | 1995 | Sammy Industries Japan | `extdwnhl.zip` | Horizontal |
| Gundhara | 1995 | Banpresto | `gundhara.zip` | Vertical |
| J. J. Squawkers | 1993 | Athena / Able | `jjsquawk.zip` | Horizontal |
| Mad Shark | 1993 | Allumer | `madshark.zip` | Vertical |
| Magical Speed | 1994 | Allumer | `magspeed.zip` | Horizontal |
| Masked Riders Club Battle Race / Kamen Rider Club Battle Racer | 1993 | Banpresto | `kamenrid.zip` | Horizontal |
| Mobile Suit Gundam | 1993 | Banpresto / Allumer | `msgundam.zip` | Horizontal |
| Oishii Puzzle Ha Irimasenka | 1993 | Sunsoft / Atlus | `oisipuzl.zip` | Horizontal |
| Pairs Love | 1991 | Athena / Nihon System | `pairlove.zip` | Vertical |
| Quiz Kokology | 1992 | Tecmo | `qzkklogy.zip` | Horizontal |
| Quiz Kokology 2 | 1993 | Tecmo | `qzkklgy2.zip` | Horizontal |
| Rezon | 1992 | Allumer | `rezon.zip` | Horizontal |
| SD Gundam Neo Battling (Japan) | 1992 | Banpresto | `neobattl.zip` | Vertical |
| Sokonuke Taisen Game (Japan) | 1995 | Sammy Industries | `sokonuke.zip` | Horizontal |
| Strike Gunner S.T.G | 1991 | Athena / Tecmo | `stg.zip` | Vertical |
| Thunder & Lightning (set 1) | 1990 | Seta | `thunderl.zip` | Vertical |
| Ultraman Club - Tatakae! Ultraman Kyoudai!! | 1992 | Banpresto | `umanclub.zip` | Horizontal |
| War of Aero - Project MEIOU | 1993 | Yang Cheng | `wrofaero.zip` | Vertical |
| Wit's (Japan) | 1989 | Athena (Visco license) | `wits.zip` | Horizontal |
| Zing Zing Zip (World) / Zhen Zhen Ji Pao (China?) | 1992 | Allumer / Tecmo | `zingzip.zip` | Vertical |
| Zombie Raid (9/28/95, US) | 1995 | American Sammy | `zombraid.zip` | Horizontal |

<a name="play-controls"></a>
<a name="guide-buttons"></a>

## 🎮 Pocket controls

The engineering scaffold specifies game-dependent A/B/X/Y/L/R actions and D-pad movement; Start starts play, Select inserts a credit for P1/P2. Physical buttons, Dock, multiplayer and analog controls are not hardware verified.

| Function | Planned configuration |
| --- | --- |
| D-pad | Direction / game-specific movement |
| A/B/X/Y/L/R | Title-specific arcade buttons |
| Start | Start |
| Select | Coin (players 1 and 2) |
| Pause | P1 R except Daioh and Magical Speed; use the system menu or Dock L2 for those titles |
| Service | Dock R2 |
| Zombie Raid | Dock analog aiming planned; no gun accessory or handheld aiming qualification |

Per-title input labels have been staged. Daioh uses six actions, Magical Speed uses six card/action inputs, Dragon Unit uses attack/jump/crouch-special, and four-player input definitions remain untested on actual hardware. No sleep or save-state support is promised.

<a name="development-status"></a>

## 🧪 Development status

This is an announcement for the development lab, **not a public FPGA build**.

| Milestone | Current engineering evidence |
| --- | --- |
| 27 primary profiles | Startup-screen simulations exercised; not full game completion |
| ROM conversion | Private Windows GUI builder revalidated: 27/27 primary ST69 ROM conversions and GUI smoke passed (December 13, 2026). This does not qualify FPGA gameplay. |
| Integrated testing | CPU, sprite/tile, ROM ingress, audio and input simulation regressions |
| FPGA resources | P035 fits at 7,099 ALMs |
| Timing | P035 still has a reported -0.028 ns input-hold violation; not timing closed |
| Physical Pocket / Dock | Not verified |
| Public package / builder / source snapshot | Not available |

Dragon Unit simulation includes credit/button reads and PCM activity, but simulation is not proof of gameplay on hardware. Remaining work includes timing closure, hardware boot and SDRAM tests, display orientation, per-game controls/audio and end-to-end validation. No game ROMs, bitstream, builder executable or upstream code snapshot are offered on this page.

<a name="pocket-setup"></a>
<a name="guide-install"></a>

## 📥 Installation and availability

**No public installable package or ROM Builder is available.** Do not copy engineering scaffolds to an SD card as releases. A release, if qualified, will require your own lawful arcade ROM archives and matching per-title conversion instructions.

For existing released BAZSET cores, see the [illustrated ROM Builder tutorial](../docs/ROM_BUILDER_GUIDE.md).

<a name="guide-source"></a>

## ⚙️ Developer information

### Source and credits

- Original FPGA hardware implementation: [ppriest / Arcade-Seta_MiSTer](https://github.com/ppriest/Arcade-Seta_MiSTer), reference snapshot [53db7d8](https://github.com/ppriest/Arcade-Seta_MiSTer/commit/53db7d86194da6d9e248c4dbf49691bc38ee9634) licensed GPLv3. The upstream project maintains component-specific notices.
- [fx68k](https://github.com/ijor/fx68k) (Jorge Cwik), 68000 CPU implementation.
- Sorgelig and MiSTer-devel, MAME developers including Luca Elia and David Haywood, Tobias Gubener (TobiFlex, legacy upstream TG68K.C), Umberto Parisi (rmonic79), and other contributors acknowledged by the upstream project.
- Pocket adaptation and validation: BAZSET. No source or bitstream is published with this development announcement. Any future distribution must retain applicable license notices and meet provenance and source requirements.
- Original game names, artwork and ROMs remain their respective owners' material. No game ROMs are included.

[Upstream GPLv3 license](https://github.com/ppriest/Arcade-Seta_MiSTer/blob/53db7d86194da6d9e248c4dbf49691bc38ee9634/LICENSE) · [Analogue openFPGA documentation](https://www.analogue.co/developer/docs/overview) · [Compatibility dashboard](../docs/COMPATIBILITY.md) · [What's new](../docs/WHATS_NEW.md)

<div align="center">

## Follow BAZSET

[Watch BAZSET Sundays on Patreon](https://www.patreon.com/collection/2550315?view=expanded) · My FPGA video roundup

<a href="https://discord.gg/epjZXhukK"><img src="../docs/assets/slop-goblin.svg" alt="Join Slop Goblins on Discord" width="54"></a>

Follow my arcade builds on [Patreon](https://www.patreon.com/c/bazset) for Quips and previews, catch new releases on [X](https://x.com/bazset_), or join me in [Slop Goblins](https://discord.gg/epjZXhukK) to talk arcade hardware.

[![Patreon](https://img.shields.io/badge/CHAT%20%26%20QUIPS-Patreon-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/c/bazset) [![Discord](https://img.shields.io/badge/JOIN-Slop_Goblins-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/epjZXhukK) [![X](https://img.shields.io/badge/FOLLOW-%40bazset__-181818?style=for-the-badge&logo=x&logoColor=white)](https://x.com/bazset_)

[Explore the arcade](https://bazset.github.io/OpenFPGA_BAZSET/) · [All cores](../) · [Back to the top](#cabinet)

**Happy Gaming!**

</div>
