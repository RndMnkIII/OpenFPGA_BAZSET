<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#sega_system_1_2"><img src="../docs/assets/readme/segasys12.jpg" alt="Sega System 1 / System 2 arcade marquee" width="800"></a>

# Sega System 1 / System 2

**SEGA · 1983–1987 ARCADE ERA · ANALOGUE POCKET**

![CORE](https://img.shields.io/badge/CORE-B01%20(P001)-238636?style=for-the-badge) ![PLATFORM](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![STATUS](https://img.shields.io/badge/STATUS-PUBLIC%20BETA-238636?style=for-the-badge)

[![Download](https://img.shields.io/badge/DOWNLOAD-Public_beta_B01-238636?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Sega_System_1_2/SegaSystem12_Pocket.zip) [![How to install](https://img.shields.io/badge/START_HERE-ROM_Builder_Tutorial-f5bc2b?style=for-the-badge&logo=bookstack&logoColor=0b1727)](../docs/ROM_BUILDER_GUIDE.md)

[MiSTer source and history](https://github.com/bazset/BAZSET_CORES/tree/main/Sega_System_1_2) · [Full ROM catalogue](#game-and-mame-rom-catalogue) · [All BAZSET Cores](../)

[Controls](#play-controls) &nbsp; · &nbsp; [Setup](#pocket-setup) &nbsp; · &nbsp; [Playing tips](#play-tips) &nbsp; · &nbsp; [Hardware](#arcade-board) &nbsp; · &nbsp; [Gallery](#arcade-gallery)

</div>

---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/#sega_system_1_2) · [Compatibility](../docs/COMPATIBILITY.md)

**Released · 1.0.1 (P001) · Varies by title**

Owner smoke test passed; full catalogue and multiplayer unverified.

**One-credit challenge**

In Wonder Boy in Monster Land, explore the first stretch for doors. Compare what you can buy on a careful run with a straight sprint.

## 🕹️ Welcome to Sega System 1 / System 2!

I spent a long time developing and refining my Sega System 1/2 core for MiSTer FPGA, building on the excellent original work by MiSTer-X and Blackwine. From Wonder Boy to Monster Land, I have worked on sound, sprite behaviour, scrolling, game-specific compatibility and lots of fun optional extras. Now it's time to bring that work to the Analogue Pocket!

This is one **Arcade Multi** core, covering a whole family of Sega arcade classics rather than separate downloads for every game. Rescue hostages in Choplifter, gather little birds in Flicky, race against the clock in Wonder Boy and equip your hero for the next boss in Monster Land.

**1.0.1 (P001) public beta is available!** Owner reported successful Pocket operation on December 11, 2026. All 59 ROM asset checksums passed; individual catalogue gameplay and timing closure are not fully qualified.

**[Download SegaSystem12_Pocket.zip](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Sega_System_1_2/SegaSystem12_Pocket.zip)** (ROM-free).

| Pocket guide | Arcade Multi · 1.0.1 (P001) |
| :--- | :--- |
| Original display | Varies by title |
| Multiplayer | Owner smoke test passed. Full catalogue and multiplayer unverified |
| ROM input | [59 game/version profiles](#game-and-mame-rom-catalogue) |

[Compatibility dashboard](../docs/COMPATIBILITY.md) · [What’s new](../docs/WHATS_NEW.md) · [Report a core issue](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-gallery"></a>

## 📸 Screenshots & arcade artwork

<details>
<summary>View the original arcade artwork</summary>

<p align="center">
<a href="https://gamesdb.launchbox-app.com/games/images/8425-wonder-boy-monster-land"><img src="../docs/assets/sega-system12/wbml-flyer.jpg" alt="Wonder Boy in Monster Land original North American arcade promotional flyer" width="420"></a>
</p>

</details>

<table>
<tr>
<td align="center" width="50%"><a href="https://gamesdb.launchbox-app.com/games/images/8425-wonder-boy-monster-land"><img src="../docs/assets/sega-system12/wbml-gameplay.png" alt="Wonder Boy in Monster Land original arcade gameplay" width="320"></a><br><b>Wonder Boy in Monster Land</b><br>Buy equipment, discover doors and battle monsters.</td>
<td align="center" width="50%"><a href="https://gamesdb.launchbox-app.com/games/images/8423-wonder-boy"><img src="../docs/assets/sega-system12/wboy-gameplay.png" alt="Wonder Boy original arcade gameplay" width="320"></a><br><b>Wonder Boy</b><br>Jump, throw axes and grab fruit before your vitality runs out.</td>
</tr>
<tr>
<td align="center" width="50%"><a href="https://gamesdb.launchbox-app.com/games/images/29046-flicky"><img src="../docs/assets/sega-system12/flicky-gameplay.png" alt="Flicky original arcade gameplay" width="320"></a><br><b>Flicky</b><br>Gather chicks and carry them to safety.</td>
<td align="center" width="50%"><a href="https://gamesdb.launchbox-app.com/games/images/8481-choplifter"><img src="../docs/assets/sega-system12/choplift-gameplay.png" alt="Choplifter original arcade gameplay" width="320"></a><br><b>Choplifter</b><br>Rescue hostages and return them to base.</td>
</tr>
</table>

*Original arcade references, not captures of this Pocket port. The artwork and screenshots link to their respective LaunchBox arcade entries. Original artwork belongs to Sega and the respective rights holders.*

<a name="guide-history"></a>

## 💡 Did you know?

- **A whole arcade family:** Sega introduced System 1 in 1983, followed by System 2 in 1985. The boards hosted many genres, from shooters to platform games.
- **From platformer to adventure:** The 1987 Monster Land sequel added gold, shops, equipment and a journey through twelve rounds, ending with the MEKA Dragon.
- **Two sound chips:** The original hardware uses two SN76496-family PSGs at different clock rates, giving its music and effects their distinctive character.
- **Shared hardware:** The same family powered Flicky, Choplifter, Sega Ninja and Wonder Boy.

*History sources: [System 16](https://www.system16.com/hardware.php?id=693) · [Monster Land arcade history](https://arcades.world/games/sega/wonder-boy-monster-land) · [MAME System 1/2 driver](https://github.com/mamedev/mame/blob/master/src/mame/sega/system1.cpp).*

<a name="play-tips"></a>

<a name="guide-tips"></a>

## 🎯 Playing tips

- **Wonder Boy in Monster Land:** Look for doors, collect gold, and buy useful equipment as you go. Don't let the hourglass run down.
- **Wonder Boy:** Pick up fruit to replenish vitality and keep moving. Learn the jumps before trying speedier routes.
- **Flicky:** Build up a train of chicks, then bring them to the exit. Avoid enemies until the group is safe.
- **Choplifter:** Land near hostages, let them board, and return to base. Avoid unnecessary fire around the people you're rescuing.

[Report a bug](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-board"></a>

<a name="guide-board"></a>

## 🛠️ Inside the arcade hardware

<a href="https://gamesdb.launchbox-app.com/games/images/8425-wonder-boy-monster-land"><img src="../docs/assets/sega-system12/wbml-pcb.png" alt="Original Wonder Boy in Monster Land arcade PCB" width="380"></a>

*Original arcade circuitry reference: [LaunchBox Games Database](https://gamesdb.launchbox-app.com/games/images/8425-wonder-boy-monster-land).*

- **Processors:** Zilog Z80 main and sound CPUs.
- **Audio:** Two SN76496-family PSGs, clocked at different rates.
- **Video:** Tile layers, sprites and hardware collision detection. Native image dimensions and orientation differ by game; System 2 incorporates additional scrolling capabilities.
- **Protected versions:** Certain boards rely on encrypted CPUs or protection hardware. A game profile does not establish that every protected variant works on the Pocket.

## 📋 Game information

| | Details |
| --- | --- |
| Original arcade hardware | Sega System 1 / System 2 |
| Arcade era | 1983–1987 |
| Genres | Platformer, puzzle, shooter, action and more |
| Target platform | Analogue Pocket / openFPGA |
| Core format | Arcade Multi |
| MiSTer baseline | BAZSET B24 (October 2026 source preview) |
| Pocket development snapshot | P001 |
| Current ROM catalogue | 59 game/version profiles |
| Status | **Released - B01 public beta; owner smoke test passed** |

## Game and MAME ROM catalogue

The actual B01 instance catalogue contains 59 game/version profiles (55 ordinary, two experimental special-control entries: Dakkochan House and Water Match). MAME parent archives may also be required for split/merged sets; the builder discovers them recursively. A filename alone does not guarantee the required checksums match.

| Game / revision | MAME set | Pocket asset |
|---|---|---|
| 4-D Warriors (315-5162) | `4dwarrio.zip` | `4dwarrio.rom` |
| Brain | `brain.zip` | `brain.rom` |
| Bullfight (315-5065) | `bullfgt.zip` | `bullfgt.rom` |
| Choplifter (unprotected) | `chopliftu.zip` | `chopliftu.rom` |
| Dakkochan House | `dakkochn.zip` | `dakkochn.rom` |
| Flicky (128k Version (B22 source-only candidate) | `flickya.zip` | `flickya.rom` |
| Flicky (128k Version (B22 source-only candidate) | `flickys2.zip` | `flickys2.rom` |
| Flicky (128k Version, 315-5051) | `flicky.zip` | `flicky.rom` |
| Flicky (64k Version (B22 source-only candidate) | `flickyo.zip` | `flickyo.rom` |
| Flicky (64k Version (B22 source-only candidate) | `flickys1.zip` | `flickys1.rom` |
| Flicky (64k Version (B22 source-only candidate) | `flickyup.zip` | `flickyup.rom` |
| Gardia (317-0006) | `gardia.zip` | `gardia.rom` |
| Gardia (317-0007_ (B22 source-only candidate) | `gardiab.zip` | `gardiab.rom` |
| Gonbee no I'm Sorry (315-5110 (B22 source-only candidate) | `imsorryj.zip` | `imsorryj.rom` |
| Heavy Metal (315-5135) | `hvymetal.zip` | `hvymetal.rom` |
| I'm Sorry | `imsorry.zip` | `imsorry.rom` |
| Mister Viking (315-5041 (B22 source-only candidate) | `mrvikingj.zip` | `mrvikingj.rom` |
| Mister Viking (315-5041) | `mrviking.zip` | `mrviking.rom` |
| My Hero (bootleg (B22 source-only candidate) | `myherobl.zip` | `myherobl.rom` |
| My Hero | `myhero.zip` | `myhero.rom` |
| Ninja (315-5102) (B22 source-only candidate) | `ninja.zip` | `ninja.rom` |
| Noboranka (bootleg) | `nobb.zip` | `nobb.rom` |
| Pitfall II (315-5093 (B22 source-only candidate) | `pitfall2a.zip` | `pitfall2a.rom` |
| Pitfall II (315-5093) | `pitfall2.zip` | `pitfall2.rom` |
| Pitfall II (not encrypted) (B22 source-only candidate) | `pitfall2u.zip` | `pitfall2u.rom` |
| Rafflesia (315-5162) | `raflesia.zip` | `raflesia.rom` |
| Rafflesia (not encrypted) (B22 source-only candidate) | `raflesiau.zip` | `raflesiau.rom` |
| Regulus (315-5033) (B22 source-only candidate) | `reguluso.zip` | `reguluso.rom` |
| Regulus (315-5033, Rev A.) | `regulus.zip` | `regulus.rom` |
| Regulus (not encrypted) (B22 source-only candidate) | `regulusu.zip` | `regulusu.rom` |
| Sanrin San Chan (Japan (B22 source-only candidate) | `ssanchan.zip` | `ssanchan.rom` |
| Sega Ninja (315-5102) | `seganinj.zip` | `seganinj.rom` |
| Spatter (315-5099) (B22 source-only candidate) | `spattera.zip` | `spattera.rom` |
| Spatter (315-5xxx) | `spatter.zip` | `spatter.rom` |
| Star Jacker (Sega) | `starjack.zip` | `starjack.rom` |
| Star Jacker | `starjacks.zip` | `starjacks.rom` |
| SWAT (315-5048) | `swat.zip` | `swat.rom` |
| TeddyBoy Blues (315-5115 (B22 source-only candidate) | `teddybbo.zip` | `teddybbo.rom` |
| TeddyBoy Blues (315-5115, New Ver.) | `teddybb.zip` | `teddybb.rom` |
| The Togyu (315-5065 (B22 source-only candidate) | `thetogyu.zip` | `thetogyu.rom` |
| Toki no Senshi - Chrono Soldier (MC-8123, 317-0040) - source staged | `tokisens.zip` | `tokisens.rom` |
| Toki no Senshi - Chrono Soldier (prototype_) (B22 source-only candidate) | `tokisensa.zip` | `tokisensa.rom` |
| UFO Senshi Yohko Chan (MC-8123, 317-0064) - source staged | `ufosensi.zip` | `ufosensi.rom` |
| Up'n Down (not encrypted) (B22 source-only candidate) | `upndownu.zip` | `upndownu.rom` |
| Up_n Down (315-5030) | `upndown.zip` | `upndown.rom` |
| Water Match (315-5064) | `wmatch.zip` | `wmatch.rom` |
| Wonder Boy (315-5162 (B22 source-only candidate) | `wboy4.zip` | `wboy4.rom` |
| Wonder Boy (prototype_) (B22 source-only candidate) | `wboyu.zip` | `wboyu.rom` |
| Wonder Boy (set 1, 315-5177) | `wboy.zip` | `wboy.rom` |
| Wonder Boy (set 2 (B22 source-only candidate) | `wboy2.zip` | `wboy2.rom` |
| Wonder Boy (set 2 (B22 source-only candidate) | `wboyo.zip` | `wboyo.rom` |
| Wonder Boy (set 3 (B22 source-only candidate) | `wboy3.zip` | `wboy3.rom` |
| Wonder Boy Deluxe (B22 source-only candidate) | `wbdeluxe.zip` | `wbdeluxe.rom` |
| Wonder Boy in Monster Land (English - Virtual Console Decrypted) | `wbmlvcd.zip` | `wbmlvcd.rom` |
| Wonder Boy in Monster Land (Japan New Ver., MC-8123) | `wbml.zip` | `wbml.rom` |
| Wonder Boy_ Monster Land (English (B22 source-only candidate) | `wbmlvc.zip` | `wbmlvc.rom` |
| Wonder Boy_ Monster Land (Japan Old Ver. (B22 source-only candidate) | `wbmljo.zip` | `wbmljo.rom` |


<a name="play-controls"></a>

<a name="guide-buttons"></a>

## Pocket controls and Monster Land cheats

Per-game controls and DIP options use the supplied APF instances. The seven optional Monster Land cheats are beta, off by default, and nonpersistent; the supported cheat instance is `wbmlvcd`, not `wbmlvc`. Other games do not expose the cheat menu. Jukebox, replays and high-score extras are omitted. Special controls and multiplayer are not fully tested.

<a name="pocket-setup"></a>

<a name="guide-install"></a>

## Batch ROM Builder & installation

1. [Download the ROM-free Pocket ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Sega_System_1_2/SegaSystem12_Pocket.zip).
2. Extract to your Pocket SD root.
3. Run **ROM Builder / Build All Games.bat** on Windows, choose your own MAME ROM collection folder and the SD root; click **BUILD ALL GAMES** once.
4. Run **Verify Pocket ROMs.bat** against the SD root. Files must be in `Assets/segasys12/common/`; missing files trigger framework ROM ID 1. Matching existing files are preserved; incompatible files are not silently overwritten.
5. Eject safely and choose the Sega System 1 / 2 Arcade Multi entry in openFPGA.

No copyrighted ROMs are included. See [BUILD.md](BUILD.md), [qualification](BUILD_QUALIFICATION.json) and [compatibility](COMPATIBILITY.txt). The fitted build has positive global setup/hold and SDRAM margins, but unresolved reset recovery (-13.210 ns); it is not fully timing-closed.

<a name="guide-source"></a>

## 🔧 Developer information

### From MiSTer to the Pocket

My earlier MiSTer work included the following enhancements and investigations:

- System 2 sound-command handshake and addressing, original mono balance and optional enhanced stereo.
- Native picture-width corrections, flipped scrolling and cocktail-mode sprite orientation work.
- Wonder Boy and Monster Land game-specific optional cheats and high-score handling.
- ROM configuration and decryption verification for Chrono Soldier and UFO Senshi Yohko Chan, and investigations into Choplifter and protected titles.
- Raster and memory efficiency improvements.

These are historical MiSTer development features, **not a promise that they are already available on the Pocket**. The goal is to preserve the original arcade behaviour first, then qualify useful optional features.

### Current Pocket release

B01 public beta (P001); owner smoke test passed. 57 assets verified, full gameplay checks pending. See BUILD.md.

## Follow BAZSET

[Watch BAZSET Sundays on Patreon](https://www.patreon.com/collection/2550315?view=expanded) · My FPGA video roundup

<a href="https://discord.gg/epjZXhukK"><img src="../docs/assets/slop-goblin.svg" alt="Join Slop Goblins on Discord" width="54"></a>

Follow my arcade builds on [Patreon](https://www.patreon.com/c/bazset) for Quips and previews, catch new releases on [X](https://x.com/bazset_), or join me in [Slop Goblins](https://discord.gg/epjZXhukK) to talk arcade hardware.

[![Patreon](https://img.shields.io/badge/CHAT%20%26%20QUIPS-Patreon-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/c/bazset) [![Discord](https://img.shields.io/badge/JOIN-Slop_Goblins-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/epjZXhukK) [![X](https://img.shields.io/badge/FOLLOW-%40bazset__-181818?style=for-the-badge&logo=x&logoColor=white)](https://x.com/bazset_)

[Explore the arcade](https://bazset.github.io/OpenFPGA_BAZSET/) · [All cores](../) · [Back to the top](#cabinet)

**Happy Gaming!**

</div>

Two additional selectable Japanese titles: Ninja Princess (Japan), Seishun Scandal (Japan). All 59 game definition ROM hashes verified with the native Windows builder. Original FPGA bitstream unchanged.
