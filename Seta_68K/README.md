<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#seta_68k"><img src="../docs/assets/readme/seta-68k-collection-marquee.jpg" alt="Seta 68K collection marquee adapted from original Dragon Unit/Castle of Dragon artwork" width="960"></a>

# Seta 68K Arcade Collection

**Seta hardware and partner developers · 1989–1995 · ANALOGUE POCKET**

![Platform](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![Status](https://img.shields.io/badge/STATUS-IN%20DEVELOPMENT-d97706?style=for-the-badge) ![Targets](https://img.shields.io/badge/TARGETS-27%20arcade%20sets-395f9f?style=for-the-badge)

**Under development · No public installable release.**

[All BAZSET Cores](../) · [Arcade collection](https://bazset.github.io/OpenFPGA_BAZSET/#seta_68k) · [Compatibility](../docs/COMPATIBILITY.md)

[Game targets](#planned-game-targets) · [Screenshots & game bios](#game-screenshots) · [Controls](#play-controls) · [Availability](#pocket-setup) · [Artwork](#arcade-gallery) · [Engineering](#development-status)

</div>


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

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
<p align="center"><img src="../docs/assets/references/seta_68k/dragon-unit-castle-of-dragon-original-north-amer-135dfe22.webp" width="360" alt="Dragon Unit / Castle of Dragon original North American arcade advertisement flyer"></p>
</details>

**[Browse screenshots and game bios for all 27 titles](#game-screenshots).**


*The collection header is a BAZSET-adapted Seta 68K marquee based on original Dragon Unit / Castle of Dragon artwork, with modified lettering; it is not the unaltered historic marquee. The original arcade marquee (preserved separately above) and flyer are from the [LaunchBox Games Database](https://gamesdb.launchbox-app.com/games/images/28876-dragon-unit). The individual game gallery uses reference screenshots from [ppriest's upstream MiSTer project](https://github.com/ppriest/Arcade-Seta_MiSTer/tree/53db7d86194da6d9e248c4dbf49691bc38ee9634/docs/screenshots), not Pocket captures. Historical game imagery belongs to its respective rights holders.*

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
| [Athena no Hatena?](#game-atehate) | 1993 | Athena | `atehate.zip` | Horizontal |
| [Blandia](#game-blandia) | 1992 | Allumer | `blandia.zip` | Horizontal |
| [Block Carnival / Thunder & Lightning 2](#game-blockcar) | 1992 | Visco | `blockcar.zip` | Vertical |
| [Daioh](#game-daioh) | 1993 | Athena | `daioh.zip` | Vertical |
| [Dragon Unit / Castle of Dragon](#game-drgnunit) | 1989 | Athena / Seta | `drgnunit.zip` | Horizontal |
| [Eight Forces](#game-eightfrc) | 1994 | Tecmo | `eightfrc.zip` | Vertical |
| [Extreme Downhill (v1.5)](#game-extdwnhl) | 1995 | Sammy Industries Japan | `extdwnhl.zip` | Horizontal |
| [Gundhara](#game-gundhara) | 1995 | Banpresto | `gundhara.zip` | Vertical |
| [J. J. Squawkers](#game-jjsquawk) | 1993 | Athena / Able | `jjsquawk.zip` | Horizontal |
| [Mad Shark](#game-madshark) | 1993 | Allumer | `madshark.zip` | Vertical |
| [Magical Speed](#game-magspeed) | 1994 | Allumer | `magspeed.zip` | Horizontal |
| [Masked Riders Club Battle Race / Kamen Rider Club Battle Racer](#game-kamenrid) | 1993 | Banpresto | `kamenrid.zip` | Horizontal |
| [Mobile Suit Gundam](#game-msgundam) | 1993 | Banpresto / Allumer | `msgundam.zip` | Horizontal |
| [Oishii Puzzle Ha Irimasenka](#game-oisipuzl) | 1993 | Sunsoft / Atlus | `oisipuzl.zip` | Horizontal |
| [Pairs Love](#game-pairlove) | 1991 | Athena / Nihon System | `pairlove.zip` | Vertical |
| [Quiz Kokology](#game-qzkklogy) | 1992 | Tecmo | `qzkklogy.zip` | Horizontal |
| [Quiz Kokology 2](#game-qzkklgy2) | 1993 | Tecmo | `qzkklgy2.zip` | Horizontal |
| [Rezon](#game-rezon) | 1992 | Allumer | `rezon.zip` | Horizontal |
| [SD Gundam Neo Battling (Japan)](#game-neobattl) | 1992 | Banpresto | `neobattl.zip` | Vertical |
| [Sokonuke Taisen Game (Japan)](#game-sokonuke) | 1995 | Sammy Industries | `sokonuke.zip` | Horizontal |
| [Strike Gunner S.T.G](#game-stg) | 1991 | Athena / Tecmo | `stg.zip` | Vertical |
| [Thunder & Lightning (set 1)](#game-thunderl) | 1990 | Seta | `thunderl.zip` | Vertical |
| [Ultraman Club - Tatakae! Ultraman Kyoudai!!](#game-umanclub) | 1992 | Banpresto | `umanclub.zip` | Horizontal |
| [War of Aero - Project MEIOU](#game-wrofaero) | 1993 | Yang Cheng | `wrofaero.zip` | Vertical |
| [Wit's (Japan)](#game-wits) | 1989 | Athena (Visco license) | `wits.zip` | Horizontal |
| [Zing Zing Zip (World) / Zhen Zhen Ji Pao (China?)](#game-zingzip) | 1992 | Allumer / Tecmo | `zingzip.zip` | Vertical |
| [Zombie Raid (9/28/95, US)](#game-zombraid) | 1995 | American Sammy | `zombraid.zip` | Horizontal |

<a name="game-screenshots"></a>

## 📸 Game screenshots & bios

Explore all **27 arcade titles**, with a short description of the original game and two genuine reference captures for each. Click either image to view its full resolution.

**Capture credit:** [Paul Priest (ppriest), Arcade-Seta MiSTer](https://github.com/ppriest/Arcade-Seta_MiSTer/tree/53db7d86194da6d9e248c4dbf49691bc38ee9634/docs/screenshots). These are original game screens captured on the upstream MiSTer core, not screenshots of this Pocket port. See the [image-by-image source record](../docs/assets/references/seta_68k/games/SOURCES.md). Game imagery remains the property of its respective rights holders.

<a name="game-atehate"></a>

### Athena no Hatena?

**1993 · Athena · Trivia / board game · Horizontal** · `atehate.zip`

A Japanese quiz adventure that turns a fantasy board into a series of challenges. Choose cards to advance along the path, then answer timed questions to defeat opponents and reach the goal. It is one of the more unusual uses of the Seta hardware.

<p align="center"><a href="../docs/assets/references/seta_68k/games/atehate-1.png"><img src="../docs/assets/references/seta_68k/games/atehate-1.png" alt="Athena no Hatena? — MiSTer reference screen 1" width="310"></a> &nbsp; <a href="../docs/assets/references/seta_68k/games/atehate-2.png"><img src="../docs/assets/references/seta_68k/games/atehate-2.png" alt="Athena no Hatena? — MiSTer reference screen 2" width="310"></a></p>

[Game history](https://www.mobygames.com/game/130049/athena-no-hatena/) · [More reference captures](https://github.com/ppriest/Arcade-Seta_MiSTer/tree/53db7d86194da6d9e248c4dbf49691bc38ee9634/docs/screenshots/atehate) · [Back to game list](#planned-game-targets)

---

<a name="game-blandia"></a>

### Blandia

**1992 · Allumer · One-on-one fighting · Horizontal** · `blandia.zip`

Six warriors enter a fantasy tournament in this weapon-based fighter. Armour is more than decoration: attacks can break it away, leaving combatants exposed. The game later received computer conversions for Japanese systems.

<p align="center"><a href="../docs/assets/references/seta_68k/games/blandia-1.png"><img src="../docs/assets/references/seta_68k/games/blandia-1.png" alt="Blandia — MiSTer reference screen 1" width="310"></a> &nbsp; <a href="../docs/assets/references/seta_68k/games/blandia-2.png"><img src="../docs/assets/references/seta_68k/games/blandia-2.png" alt="Blandia — MiSTer reference screen 2" width="310"></a></p>

[Game history](https://www.mobygames.com/game/54872/blandia/) · [More reference captures](https://github.com/ppriest/Arcade-Seta_MiSTer/tree/53db7d86194da6d9e248c4dbf49691bc38ee9634/docs/screenshots/blandia) · [Back to game list](#planned-game-targets)

---

<a name="game-blockcar"></a>

### Block Carnival / Thunder & Lightning 2

**1992 · Visco · Ball-and-paddle action · Vertical** · `blockcar.zip`

Visco's sequel to Thunder & Lightning puts brick-breaking action into a colourful vertical arcade presentation. Keep the ball in play, clear the blocks and negotiate changing layouts as the stages become more demanding.

<p align="center"><a href="../docs/assets/references/seta_68k/games/blockcar-1.png"><img src="../docs/assets/references/seta_68k/games/blockcar-1.png" alt="Block Carnival / Thunder &amp; Lightning 2 — MiSTer reference screen 1" width="210"></a> &nbsp; <a href="../docs/assets/references/seta_68k/games/blockcar-2.png"><img src="../docs/assets/references/seta_68k/games/blockcar-2.png" alt="Block Carnival / Thunder &amp; Lightning 2 — MiSTer reference screen 2" width="210"></a></p>

[Game history](https://www.gamesdatabase.org/game/arcade/block-carnival-thunder-and-lightning-2) · [More reference captures](https://github.com/ppriest/Arcade-Seta_MiSTer/tree/53db7d86194da6d9e248c4dbf49691bc38ee9634/docs/screenshots/blockcar) · [Back to game list](#planned-game-targets)

---

<a name="game-daioh"></a>

### Daioh

**1993 · Athena · Vertical shoot-'em-up · Vertical** · `daioh.zip`

Athena's fast-paced space shooter pits players against waves of aircraft and imposing bosses. Its US configuration is distinctive for offering six buttons with dedicated shot and bomb choices; the Japanese configuration uses two.

<p align="center"><a href="../docs/assets/references/seta_68k/games/daioh-1.png"><img src="../docs/assets/references/seta_68k/games/daioh-1.png" alt="Daioh — MiSTer reference screen 1" width="210"></a> &nbsp; <a href="../docs/assets/references/seta_68k/games/daioh-2.png"><img src="../docs/assets/references/seta_68k/games/daioh-2.png" alt="Daioh — MiSTer reference screen 2" width="210"></a></p>

[Game history](https://www.mobygames.com/game/122347/daioh/) · [More reference captures](https://github.com/ppriest/Arcade-Seta_MiSTer/tree/53db7d86194da6d9e248c4dbf49691bc38ee9634/docs/screenshots/daioh) · [Back to game list](#planned-game-targets)

---

<a name="game-drgnunit"></a>

### Dragon Unit / Castle of Dragon

**1989 · Athena / Seta · Side-scrolling action · Horizontal** · `drgnunit.zip`

A medieval knight fights through timed stages full of monsters, hazards and bosses. Weapon pickups and armour upgrades change the rhythm of the adventure, combining platforming, swordplay and defensive moves. The game is also known as Castle of Dragon.

<p align="center"><a href="../docs/assets/references/seta_68k/games/drgnunit-1.png"><img src="../docs/assets/references/seta_68k/games/drgnunit-1.png" alt="Dragon Unit / Castle of Dragon — MiSTer reference screen 1" width="310"></a> &nbsp; <a href="../docs/assets/references/seta_68k/games/drgnunit-2.png"><img src="../docs/assets/references/seta_68k/games/drgnunit-2.png" alt="Dragon Unit / Castle of Dragon — MiSTer reference screen 2" width="310"></a></p>

[Game history](https://www.youtube.com/watch?v=Y_igD9YNLVI) · [More reference captures](https://github.com/ppriest/Arcade-Seta_MiSTer/tree/53db7d86194da6d9e248c4dbf49691bc38ee9634/docs/screenshots/drgnunit) · [Back to game list](#planned-game-targets)

---

<a name="game-eightfrc"></a>

### Eight Forces

**1994 · Tecmo · Vertical shoot-'em-up · Vertical** · `eightfrc.zip`

Tecmo's colourful 1994 overhead shooter features a choice of fighters, two-player action and the familiar shoot-and-bomb controls. Dense enemy formations and large bosses make it a distinctive entry among the collection's fleet of vertical shooters.

<p align="center"><a href="../docs/assets/references/seta_68k/games/eightfrc-1.png"><img src="../docs/assets/references/seta_68k/games/eightfrc-1.png" alt="Eight Forces — MiSTer reference screen 1" width="210"></a> &nbsp; <a href="../docs/assets/references/seta_68k/games/eightfrc-2.png"><img src="../docs/assets/references/seta_68k/games/eightfrc-2.png" alt="Eight Forces — MiSTer reference screen 2" width="210"></a></p>

[Game history](https://www.arcade-history.com/game/742/) · [More reference captures](https://github.com/ppriest/Arcade-Seta_MiSTer/tree/53db7d86194da6d9e248c4dbf49691bc38ee9634/docs/screenshots/eightfrc) · [Back to game list](#planned-game-targets)

---

<a name="game-extdwnhl"></a>

### Extreme Downhill (v1.5)

**1995 · Sammy Industries Japan · Sports / downhill racing · Horizontal** · `extdwnhl.zip`

An unusual arcade skiing game in which the player races down twisting snowy courses against the clock. Its isometric viewpoint and rapid changes of direction make the descent a test of timing and route choice rather than sheer speed.

<p align="center"><a href="../docs/assets/references/seta_68k/games/extdwnhl-1.png"><img src="../docs/assets/references/seta_68k/games/extdwnhl-1.png" alt="Extreme Downhill (v1.5) — MiSTer reference screen 1" width="310"></a> &nbsp; <a href="../docs/assets/references/seta_68k/games/extdwnhl-2.png"><img src="../docs/assets/references/seta_68k/games/extdwnhl-2.png" alt="Extreme Downhill (v1.5) — MiSTer reference screen 2" width="310"></a></p>

[Game history](https://www.gamesdatabase.org/game/arcade/extreme-downhill) · [More reference captures](https://github.com/ppriest/Arcade-Seta_MiSTer/tree/53db7d86194da6d9e248c4dbf49691bc38ee9634/docs/screenshots/extdwnhl) · [Back to game list](#planned-game-targets)

---

<a name="game-gundhara"></a>

### Gundhara

**1995 · Banpresto · Overhead run-and-gun · Vertical** · `gundhara.zip`

Also titled Juudan Arashi, this Banpresto action game follows two heroes, Jerry and Jinn, through jungles and enemy territory. Rescue hostages, collect weapon upgrades and battle enormous bosses in its frantic overhead shooting stages.

<p align="center"><a href="../docs/assets/references/seta_68k/games/gundhara-1.png"><img src="../docs/assets/references/seta_68k/games/gundhara-1.png" alt="Gundhara — MiSTer reference screen 1" width="210"></a> &nbsp; <a href="../docs/assets/references/seta_68k/games/gundhara-2.png"><img src="../docs/assets/references/seta_68k/games/gundhara-2.png" alt="Gundhara — MiSTer reference screen 2" width="210"></a></p>

[Game history](https://www.mobygames.com/game/66389/gundhara-juudan-arashi/) · [More reference captures](https://github.com/ppriest/Arcade-Seta_MiSTer/tree/53db7d86194da6d9e248c4dbf49691bc38ee9634/docs/screenshots/gundhara) · [Back to game list](#planned-game-targets)

---

<a name="game-jjsquawk"></a>

### J. J. Squawkers

**1993 · Athena / Able · Run-and-gun platformer · Horizontal** · `jjsquawk.zip`

Athena's colourful bird heroes leap and shoot their way across a surreal cartoon world. Strange enemies, elaborate backgrounds and comically oversized bosses make it a wonderfully eccentric two-player action-platformer.

<p align="center"><a href="../docs/assets/references/seta_68k/games/jjsquawk-1.png"><img src="../docs/assets/references/seta_68k/games/jjsquawk-1.png" alt="J. J. Squawkers — MiSTer reference screen 1" width="310"></a> &nbsp; <a href="../docs/assets/references/seta_68k/games/jjsquawk-2.png"><img src="../docs/assets/references/seta_68k/games/jjsquawk-2.png" alt="J. J. Squawkers — MiSTer reference screen 2" width="310"></a></p>

[Game history](https://www.mobygames.com/game/64548/j-j-squawkers/) · [More reference captures](https://github.com/ppriest/Arcade-Seta_MiSTer/tree/53db7d86194da6d9e248c4dbf49691bc38ee9634/docs/screenshots/jjsquawk) · [Back to game list](#planned-game-targets)

---

<a name="game-madshark"></a>

### Mad Shark

**1993 · Allumer · Vertical shoot-'em-up · Vertical** · `madshark.zip`

A military-themed overhead shooter in the tradition of Raiden. Players weave through incoming fire while picking up different weapon types, from wide-reaching volleys to concentrated lasers, and tackling increasingly intense enemy formations.

<p align="center"><a href="../docs/assets/references/seta_68k/games/madshark-1.png"><img src="../docs/assets/references/seta_68k/games/madshark-1.png" alt="Mad Shark — MiSTer reference screen 1" width="210"></a> &nbsp; <a href="../docs/assets/references/seta_68k/games/madshark-2.png"><img src="../docs/assets/references/seta_68k/games/madshark-2.png" alt="Mad Shark — MiSTer reference screen 2" width="210"></a></p>

[Game history](https://www.mobygames.com/game/175442/mad-shark/) · [More reference captures](https://github.com/ppriest/Arcade-Seta_MiSTer/tree/53db7d86194da6d9e248c4dbf49691bc38ee9634/docs/screenshots/madshark) · [Back to game list](#planned-game-targets)

---

<a name="game-magspeed"></a>

### Magical Speed

**1994 · Allumer · Competitive card game · Horizontal** · `magspeed.zip`

Allumer transforms the quick reflexes of the card game Speed into a magical arcade adventure. Nicole and Claire race to empty their cards while consecutive plays can unleash mischievous interference against their opponent.

<p align="center"><a href="../docs/assets/references/seta_68k/games/magspeed-1.png"><img src="../docs/assets/references/seta_68k/games/magspeed-1.png" alt="Magical Speed — MiSTer reference screen 1" width="310"></a> &nbsp; <a href="../docs/assets/references/seta_68k/games/magspeed-2.png"><img src="../docs/assets/references/seta_68k/games/magspeed-2.png" alt="Magical Speed — MiSTer reference screen 2" width="310"></a></p>

[Game history](https://www.nintendo.com/us/store/products/arcade-archives-magical-speed-switch/) · [More reference captures](https://github.com/ppriest/Arcade-Seta_MiSTer/tree/53db7d86194da6d9e248c4dbf49691bc38ee9634/docs/screenshots/magspeed) · [Back to game list](#planned-game-targets)

---

<a name="game-kamenrid"></a>

### Masked Riders Club Battle Race / Kamen Rider Club Battle Racer

**1993 · Banpresto · Action racing · Horizontal** · `kamenrid.zip`

Based on the Kamen Rider television series, this overhead motorcycle racer lets players choose a hero with a distinct bike and weapon. Riders race through scrolling stages, fight enemies and try to reach the finish before time expires.

<p align="center"><a href="../docs/assets/references/seta_68k/games/kamenrid-1.png"><img src="../docs/assets/references/seta_68k/games/kamenrid-1.png" alt="Masked Riders Club Battle Race / Kamen Rider Club Battle Racer — MiSTer reference screen 1" width="310"></a> &nbsp; <a href="../docs/assets/references/seta_68k/games/kamenrid-2.png"><img src="../docs/assets/references/seta_68k/games/kamenrid-2.png" alt="Masked Riders Club Battle Race / Kamen Rider Club Battle Racer — MiSTer reference screen 2" width="310"></a></p>

[Game history](https://www.mobygames.com/game/73507/masked-riders-club-battle-race/) · [More reference captures](https://github.com/ppriest/Arcade-Seta_MiSTer/tree/53db7d86194da6d9e248c4dbf49691bc38ee9634/docs/screenshots/kamenrid) · [Back to game list](#planned-game-targets)

---

<a name="game-msgundam"></a>

### Mobile Suit Gundam

**1993 · Banpresto / Allumer · One-on-one fighting · Horizontal** · `msgundam.zip`

Allumer and Banpresto bring the original Mobile Suit Gundam series to the fighting-game arena. Choose from familiar Federation and Zeon mobile suits and battle with each machine's distinctive attacks and reach.

<p align="center"><a href="../docs/assets/references/seta_68k/games/msgundam-1.png"><img src="../docs/assets/references/seta_68k/games/msgundam-1.png" alt="Mobile Suit Gundam — MiSTer reference screen 1" width="310"></a> &nbsp; <a href="../docs/assets/references/seta_68k/games/msgundam-2.png"><img src="../docs/assets/references/seta_68k/games/msgundam-2.png" alt="Mobile Suit Gundam — MiSTer reference screen 2" width="310"></a></p>

[Game history](https://www.mobygames.com/game/65687/mobile-suit-gundam/) · [More reference captures](https://github.com/ppriest/Arcade-Seta_MiSTer/tree/53db7d86194da6d9e248c4dbf49691bc38ee9634/docs/screenshots/msgundam) · [Back to game list](#planned-game-targets)

---

<a name="game-oisipuzl"></a>

### Oishii Puzzle Ha Irimasenka

**1993 · Sunsoft / Atlus · Puzzle / mini-games · Horizontal** · `oisipuzl.zip`

This Japanese arcade puzzler uses a board-game format to lead players into different challenges, including picture matching and spot-the-difference rounds. Its later Super Famicom adaptation featured Sunsoft's Hebereke mascot.

<p align="center"><a href="../docs/assets/references/seta_68k/games/oisipuzl-1.png"><img src="../docs/assets/references/seta_68k/games/oisipuzl-1.png" alt="Oishii Puzzle Ha Irimasenka — MiSTer reference screen 1" width="310"></a> &nbsp; <a href="../docs/assets/references/seta_68k/games/oisipuzl-2.png"><img src="../docs/assets/references/seta_68k/games/oisipuzl-2.png" alt="Oishii Puzzle Ha Irimasenka — MiSTer reference screen 2" width="310"></a></p>

[Game history](https://goood.games/game/oishii-puzzle-ha-irimasen-ka) · [More reference captures](https://github.com/ppriest/Arcade-Seta_MiSTer/tree/53db7d86194da6d9e248c4dbf49691bc38ee9634/docs/screenshots/oisipuzl) · [Back to game list](#planned-game-targets)

---

<a name="game-pairlove"></a>

### Pairs Love

**1991 · Athena / Nihon System · Card-matching puzzle · Vertical** · `pairlove.zip`

A timed card puzzle in which matching cards of the same value or suit must be connected along a clear line. Successful matches restore time, while undoing a move costs time; clearing the board reveals the illustration beneath.

<p align="center"><a href="../docs/assets/references/seta_68k/games/pairlove-1.png"><img src="../docs/assets/references/seta_68k/games/pairlove-1.png" alt="Pairs Love — MiSTer reference screen 1" width="210"></a> &nbsp; <a href="../docs/assets/references/seta_68k/games/pairlove-2.png"><img src="../docs/assets/references/seta_68k/games/pairlove-2.png" alt="Pairs Love — MiSTer reference screen 2" width="210"></a></p>

[Game history](https://www.arcade-history.com/game/1925/pairs-love) · [More reference captures](https://github.com/ppriest/Arcade-Seta_MiSTer/tree/53db7d86194da6d9e248c4dbf49691bc38ee9634/docs/screenshots/pairlove) · [Back to game list](#planned-game-targets)

---

<a name="game-qzkklogy"></a>

### Quiz Kokology

**1992 · Tecmo · Trivia / personality quiz · Horizontal** · `qzkklogy.zip`

Tecmo's Japanese-language quiz game features playful bee characters representing the participants. Its combination of questions and psychological-test themes offers a very different pace from the collection's action titles.

<p align="center"><a href="../docs/assets/references/seta_68k/games/qzkklogy-1.png"><img src="../docs/assets/references/seta_68k/games/qzkklogy-1.png" alt="Quiz Kokology — MiSTer reference screen 1" width="310"></a> &nbsp; <a href="../docs/assets/references/seta_68k/games/qzkklogy-2.png"><img src="../docs/assets/references/seta_68k/games/qzkklogy-2.png" alt="Quiz Kokology — MiSTer reference screen 2" width="310"></a></p>

[Game history](https://www.arcade-museum.com/Videogame/quiz-kokology-quiz-shinri-game) · [More reference captures](https://github.com/ppriest/Arcade-Seta_MiSTer/tree/53db7d86194da6d9e248c4dbf49691bc38ee9634/docs/screenshots/qzkklogy) · [Back to game list](#planned-game-targets)

---

<a name="game-qzkklgy2"></a>

### Quiz Kokology 2

**1993 · Tecmo · Trivia / personality quiz · Horizontal** · `qzkklgy2.zip`

Tecmo followed its original Kokology arcade game with this 1993 sequel. It continues the Japanese quiz-and-self-discovery format with a fresh presentation and four-choice input, designed for players who enjoy answering questions rather than fighting enemies.

<p align="center"><a href="../docs/assets/references/seta_68k/games/qzkklgy2-1.png"><img src="../docs/assets/references/seta_68k/games/qzkklgy2-1.png" alt="Quiz Kokology 2 — MiSTer reference screen 1" width="310"></a> &nbsp; <a href="../docs/assets/references/seta_68k/games/qzkklgy2-2.png"><img src="../docs/assets/references/seta_68k/games/qzkklgy2-2.png" alt="Quiz Kokology 2 — MiSTer reference screen 2" width="310"></a></p>

[Game history](https://www.arcade-history.com/game/2124/quiz-kokology-2-quiz-and-shinri-game) · [More reference captures](https://github.com/ppriest/Arcade-Seta_MiSTer/tree/53db7d86194da6d9e248c4dbf49691bc38ee9634/docs/screenshots/qzkklgy2) · [Back to game list](#planned-game-targets)

---

<a name="game-rezon"></a>

### Rezon

**1992 · Allumer · Horizontal shoot-'em-up · Horizontal** · `rezon.zip`

A science-fiction side-scroller featuring a fighter with detachable weapon attachments for covering different firing angles and blocking shots. MAME dates the target parent set to 1992 and an earlier revision to 1991.

<p align="center"><a href="../docs/assets/references/seta_68k/games/rezon-1.png"><img src="../docs/assets/references/seta_68k/games/rezon-1.png" alt="Rezon — MiSTer reference screen 1" width="310"></a> &nbsp; <a href="../docs/assets/references/seta_68k/games/rezon-2.png"><img src="../docs/assets/references/seta_68k/games/rezon-2.png" alt="Rezon — MiSTer reference screen 2" width="310"></a></p>

[Game history](https://arcade.vastheman.com/minimaws/machine/rezon) · [More reference captures](https://github.com/ppriest/Arcade-Seta_MiSTer/tree/53db7d86194da6d9e248c4dbf49691bc38ee9634/docs/screenshots/rezon) · [Back to game list](#planned-game-targets)

---

<a name="game-neobattl"></a>

### SD Gundam Neo Battling (Japan)

**1992 · Banpresto · Vertical shoot-'em-up · Vertical** · `neobattl.zip`

Banpresto turns the Gundam universe into an overhead shooter featuring super-deformed mobile suits. Choose a machine, battle enemy units and use a charged special attack to survive the scrolling stages.

<p align="center"><a href="../docs/assets/references/seta_68k/games/neobattl-1.png"><img src="../docs/assets/references/seta_68k/games/neobattl-1.png" alt="SD Gundam Neo Battling (Japan) — MiSTer reference screen 1" width="210"></a> &nbsp; <a href="../docs/assets/references/seta_68k/games/neobattl-2.png"><img src="../docs/assets/references/seta_68k/games/neobattl-2.png" alt="SD Gundam Neo Battling (Japan) — MiSTer reference screen 2" width="210"></a></p>

[Game history](https://buttonmasher.org/games/sd-gundam-neo-battling) · [More reference captures](https://github.com/ppriest/Arcade-Seta_MiSTer/tree/53db7d86194da6d9e248c4dbf49691bc38ee9634/docs/screenshots/neobattl) · [Back to game list](#planned-game-targets)

---

<a name="game-sokonuke"></a>

### Sokonuke Taisen Game (Japan)

**1995 · Sammy Industries · Party / mini-games · Horizontal** · `sokonuke.zip`

Sammy's Japanese party game packs a collection of rapid, comic challenges into a single arcade cabinet. Players compete in eccentric activities such as inflating balloons while trying to outpace opponents and avoid hazards.

<p align="center"><a href="../docs/assets/references/seta_68k/games/sokonuke-1.png"><img src="../docs/assets/references/seta_68k/games/sokonuke-1.png" alt="Sokonuke Taisen Game (Japan) — MiSTer reference screen 1" width="310"></a> &nbsp; <a href="../docs/assets/references/seta_68k/games/sokonuke-2.png"><img src="../docs/assets/references/seta_68k/games/sokonuke-2.png" alt="Sokonuke Taisen Game (Japan) — MiSTer reference screen 2" width="310"></a></p>

[Game history](https://www.gamesdatabase.org/game/arcade/sokonuke-taisen-game) · [More reference captures](https://github.com/ppriest/Arcade-Seta_MiSTer/tree/53db7d86194da6d9e248c4dbf49691bc38ee9634/docs/screenshots/sokonuke) · [Back to game list](#planned-game-targets)

---

<a name="game-stg"></a>

### Strike Gunner S.T.G

**1991 · Athena / Tecmo · Vertical shoot-'em-up · Vertical** · `stg.zip`

Athena's futuristic shooter gives players a strategic weapon choice before every stage. Each of its ten special weapon units can only be selected once per run, so deciding when to deploy each one adds another layer to the two-player action.

<p align="center"><a href="../docs/assets/references/seta_68k/games/stg-1.png"><img src="../docs/assets/references/seta_68k/games/stg-1.png" alt="Strike Gunner S.T.G — MiSTer reference screen 1" width="210"></a> &nbsp; <a href="../docs/assets/references/seta_68k/games/stg-2.png"><img src="../docs/assets/references/seta_68k/games/stg-2.png" alt="Strike Gunner S.T.G — MiSTer reference screen 2" width="210"></a></p>

[Game history](https://en.wikipedia.org/wiki/Strike_Gunner_S.T.G) · [More reference captures](https://github.com/ppriest/Arcade-Seta_MiSTer/tree/53db7d86194da6d9e248c4dbf49691bc38ee9634/docs/screenshots/stg) · [Back to game list](#planned-game-targets)

---

<a name="game-thunderl"></a>

### Thunder & Lightning (set 1)

**1990 · Seta · Ball-and-paddle action · Vertical** · `thunderl.zip`

Seta's 1990 arcade interpretation of brick-breaking challenges players to maintain control of a bouncing ball while clearing patterns of blocks. The game offers a different kind of reflex challenge from its shooting-game stablemates and inspired Block Carnival.

<p align="center"><a href="../docs/assets/references/seta_68k/games/thunderl-1.png"><img src="../docs/assets/references/seta_68k/games/thunderl-1.png" alt="Thunder &amp; Lightning (set 1) — MiSTer reference screen 1" width="210"></a> &nbsp; <a href="../docs/assets/references/seta_68k/games/thunderl-2.png"><img src="../docs/assets/references/seta_68k/games/thunderl-2.png" alt="Thunder &amp; Lightning (set 1) — MiSTer reference screen 2" width="210"></a></p>

[Game history](https://www.arcade-museum.com/Videogame/thunder-lightning) · [More reference captures](https://github.com/ppriest/Arcade-Seta_MiSTer/tree/53db7d86194da6d9e248c4dbf49691bc38ee9634/docs/screenshots/thunderl) · [Back to game list](#planned-game-targets)

---

<a name="game-umanclub"></a>

### Ultraman Club - Tatakae! Ultraman Kyoudai!!

**1992 · Banpresto · Single-screen arena action · Horizontal** · `umanclub.zip`

Banpresto gives Ultraman and his fellow heroes a super-deformed makeover. Choose from several Ultraman characters and clear compact arenas of monsters in this overhead action game based on the popular Japanese television franchise.

<p align="center"><a href="../docs/assets/references/seta_68k/games/umanclub-1.png"><img src="../docs/assets/references/seta_68k/games/umanclub-1.png" alt="Ultraman Club - Tatakae! Ultraman Kyoudai!! — MiSTer reference screen 1" width="310"></a> &nbsp; <a href="../docs/assets/references/seta_68k/games/umanclub-2.png"><img src="../docs/assets/references/seta_68k/games/umanclub-2.png" alt="Ultraman Club - Tatakae! Ultraman Kyoudai!! — MiSTer reference screen 2" width="310"></a></p>

[Game history](https://www.mobygames.com/game/81484/ultraman-club-tatakae-ultraman-kyoudai/) · [More reference captures](https://github.com/ppriest/Arcade-Seta_MiSTer/tree/53db7d86194da6d9e248c4dbf49691bc38ee9634/docs/screenshots/umanclub) · [Back to game list](#planned-game-targets)

---

<a name="game-wrofaero"></a>

### War of Aero - Project MEIOU

**1993 · Yang Cheng · Vertical shoot-'em-up · Vertical** · `wrofaero.zip`

Allumer's futuristic shooter, published by Yang Cheng, takes the player through cities and hostile territory. Upgrade the ship's firepower, dodge obstacles and tackle giant bosses in tightly packed vertical stages.

<p align="center"><a href="../docs/assets/references/seta_68k/games/wrofaero-1.png"><img src="../docs/assets/references/seta_68k/games/wrofaero-1.png" alt="War of Aero - Project MEIOU — MiSTer reference screen 1" width="210"></a> &nbsp; <a href="../docs/assets/references/seta_68k/games/wrofaero-2.png"><img src="../docs/assets/references/seta_68k/games/wrofaero-2.png" alt="War of Aero - Project MEIOU — MiSTer reference screen 2" width="210"></a></p>

[Game history](https://www.mobygames.com/game/73923/war-of-aero-project-meiou/) · [More reference captures](https://github.com/ppriest/Arcade-Seta_MiSTer/tree/53db7d86194da6d9e248c4dbf49691bc38ee9634/docs/screenshots/wrofaero) · [Back to game list](#planned-game-targets)

---

<a name="game-wits"></a>

### Wit's (Japan)

**1989 · Athena (Visco license) · Maze / competitive action · Horizontal** · `wits.zip`

A fast-paced arena game reminiscent of light-cycle duels. Players leave trails behind them and must outmanoeuvre each other, using jumps and bursts of speed to escape traps. The original hardware supports up to four simultaneous players.

<p align="center"><a href="../docs/assets/references/seta_68k/games/wits-1.png"><img src="../docs/assets/references/seta_68k/games/wits-1.png" alt="Wit's (Japan) — MiSTer reference screen 1" width="310"></a> &nbsp; <a href="../docs/assets/references/seta_68k/games/wits-2.png"><img src="../docs/assets/references/seta_68k/games/wits-2.png" alt="Wit's (Japan) — MiSTer reference screen 2" width="310"></a></p>

[Game history](https://www.mobygames.com/game/87064/wits/) · [More reference captures](https://github.com/ppriest/Arcade-Seta_MiSTer/tree/53db7d86194da6d9e248c4dbf49691bc38ee9634/docs/screenshots/wits) · [Back to game list](#planned-game-targets)

---

<a name="game-zingzip"></a>

### Zing Zing Zip (World) / Zhen Zhen Ji Pao (China?)

**1992 · Allumer / Tecmo · Vertical shoot-'em-up · Vertical** · `zingzip.zip`

Allumer and Tecmo's military-styled shooter stands out for its barrel-roll mechanic, which can make an aircraft temporarily invulnerable. The two player aircraft handle differently, encouraging distinct approaches to dodging and attacking.

<p align="center"><a href="../docs/assets/references/seta_68k/games/zingzip-1.png"><img src="../docs/assets/references/seta_68k/games/zingzip-1.png" alt="Zing Zing Zip (World) / Zhen Zhen Ji Pao (China?) — MiSTer reference screen 1" width="210"></a> &nbsp; <a href="../docs/assets/references/seta_68k/games/zingzip-2.png"><img src="../docs/assets/references/seta_68k/games/zingzip-2.png" alt="Zing Zing Zip (World) / Zhen Zhen Ji Pao (China?) — MiSTer reference screen 2" width="210"></a></p>

[Game history](https://www.nintendo.com/en-ca/store/products/arcade-archives-zing-zing-zip-switch/) · [More reference captures](https://github.com/ppriest/Arcade-Seta_MiSTer/tree/53db7d86194da6d9e248c4dbf49691bc38ee9634/docs/screenshots/zingzip) · [Back to game list](#planned-game-targets)

---

<a name="game-zombraid"></a>

### Zombie Raid (9/28/95, US)

**1995 · American Sammy · Light-gun horror shooter · Horizontal** · `zombraid.zip`

Set in 1918 England, American Sammy's horror-themed arcade rail shooter takes one or two players through gloomy environments filled with supernatural enemies. The original cabinet uses light guns, making its aiming and reload behaviour distinct from the other Seta titles.

<p align="center"><a href="../docs/assets/references/seta_68k/games/zombraid-1.png"><img src="../docs/assets/references/seta_68k/games/zombraid-1.png" alt="Zombie Raid (9/28/95, US) — MiSTer reference screen 1" width="310"></a> &nbsp; <a href="../docs/assets/references/seta_68k/games/zombraid-2.png"><img src="../docs/assets/references/seta_68k/games/zombraid-2.png" alt="Zombie Raid (9/28/95, US) — MiSTer reference screen 2" width="310"></a></p>

[Game history](https://www.mobygames.com/game/63735/zombie-raid/) · [More reference captures](https://github.com/ppriest/Arcade-Seta_MiSTer/tree/53db7d86194da6d9e248c4dbf49691bc38ee9634/docs/screenshots/zombraid) · [Back to game list](#planned-game-targets)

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
