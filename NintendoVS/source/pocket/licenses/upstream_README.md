<p align="center">
  <img src="Useful Information/vsRBIBaseball.png" width="260">
  <img src="Useful Information/vsBattleCity.png" width="260">
  <img src="Useful Information/vsCastlevania.png" width="260">
  <img src="Useful Information/vsCluCluLand.png" width="260">
  <img src="Useful Information/vsDrMario.png" width="260">
  <img src="Useful Information/vsDuckHunt.png" width="260">
  <img src="Useful Information/vsExciteBike.png" width="260">
  <img src="Useful Information/vsFreedomForce.png" width="260">
  <img src="Useful Information/vsTheGoonies.png" width="260">
  <img src="Useful Information/vsGradius.png" width="260">
  <img src="Useful Information/vsGumShoe.png" width="260">
  <img src="Useful Information/vsHogansAlley.png" width="260">
  <img src="Useful Information/vsIceClimber.png" width="260">
  <img src="Useful Information/vsMachRider.png" width="260">
  <img src="Useful Information/vsMightyBombJack.png" width="260">
  <img src="Useful Information/vsNinjaJajamaruKun.png" width="260">
  <img src="Useful Information/vsPinball.png" width="260">
  <img src="Useful Information/vsPlatoon.png" width="260">
  <img src="Useful Information/vsRaidOnBunglingBay.png" width="260">
  <img src="Useful Information/vsSlalom.png" width="260">
  <img src="Useful Information/vsSoccer.png" width="260">
  <img src="Useful Information/vsStarLuster.png" width="260">
  <img src="Useful Information/vsStrokeAndMatchGolf.png" width="260">
  <img src="Useful Information/vsSuperMarioBros.png" width="260">
  <img src="Useful Information/vsSuperSkyKid.png" width="260">
  <img src="Useful Information/vsSuperXevious.png" width="260">
  <img src="Useful Information/vsTKOBoxing.png" width="260">
  <img src="Useful Information/vsTetris.png" width="260">
  <img src="Useful Information/vsTopGun.png" width="260">
  <img src="Useful Information/vsBalloonFight.png" width="260">
  <img src="Useful Information/vsBaseball.png" width="260">
  <img src="Useful Information/vsIceClimberDual.png" width="260">
  <img src="Useful Information/vsMahjong.png" width="260">
  <img src="Useful Information/vsTennis.png" width="260">
  <img src="Useful Information/vsWreckingCrew.png" width="260">
</p>

<h1 align="center">NintendoVS FPGA Core</h1>

<p align="center">
  Arcade hardware implementation for MiSTer FPGA
</p>

---

## Overview

FPGA implementation of the **Nintendo Vs. System** (1984–1990): Nintendo's NES-based arcade hardware, in both its
forms. The **Vs. UniSystem** is one game on one monitor; the **Vs. DualSystem** is two complete systems on one board,
each with its own monitor and controls, linked so that two players or teams can play against each other. Games come
from Nintendo and its licensees (Konami, Namco, Jaleco, Sunsoft, Tecmo and others), several of them in their original
arcade form before the Famicom / NES versions.

One core runs them all; the .mra you launch selects the game and its board.

This core targets MiSTer FPGA and aims for accurate gameplay behavior, video timing, and sound reproduction.

---

## Core Information

| Field        | Value |
|--------------|--------|
| Core Name    | NintendoVS   |
| Developer    | Nintendo and licensees |
| Players      | 1–2 alternating (UniSystem); up to 4, on two screens (DualSystem) |

## Games

35 games, plus 21 other versions in `_alternatives`:

| Game | Year | Genre | MAME set | Other versions (`_alternatives`) |
|------|------|-------|----------|----------------------------------|
| Vs. Atari R.B.I. Baseball | 1986 | Sports | `rbibb` | Vs. Atari R.B.I. Baseball (Set 2) |
| Vs. Battle City | 1985 | Shooter | `btlecity` | – |
| Vs. Castlevania | 1987 | Platform | `cstlevna` | – |
| Vs. Clu Clu Land | 1984 | Maze | `cluclu` | – |
| Vs. Dr. Mario | 1990 | Puzzle | `drmario` | – |
| Vs. Duck Hunt | 1985 | Shooter | `duckhunt` | – |
| Vs. Excitebike | 1984 | Racing | `excitebk` | Vs. Excitebike (Set EB4-3 ?), Vs. Excitebike (Set EB4-4 A) |
| Vs. Freedom Force | 1988 | Shooter | `vsfdf` | – |
| Vs. The Goonies | 1986 | Platform | `goonies` | – |
| Vs. Gradius | 1986 | Shooter | `vsgradus` | – |
| Vs. Gumshoe | 1986 | Shooter | `vsgshoe` | – |
| Vs. Hogan's Alley | 1985 | Shooter | `hogalley` | Vs. Hogan's Alley (Italian Bootleg) |
| Vs. Ice Climber | 1984 | Platform | `iceclimb` | Vs. Ice Climber (Set IC4-4 ?) |
| Vs. Mach Rider | 1985 | Racing | `nvs_machrider` | Vs. Mach Rider (Fighting Course Version, Set MR4-1 A) |
| Vs. Mighty Bomb Jack | 1986 | Platform | `nvs_mightybj` | – |
| Vs. Ninja Jajamaru Kun | 1985 | Platform | `jajamaru` | – |
| Vs. Pinball | 1984 | Pinball | `vspinbal` | Vs. Pinball (Japan, Set PN3 B) |
| Vs. Platoon | 1987 | Shooter | `nvs_platoon` | – |
| Vs. Raid On Bungeling Bay | 1985 | Shooter | `bnglngby` | – |
| Vs. Slalom | 1986 | Sports | `vsslalom` | – |
| Vs. Soccer | 1985 | Sports | `vssoccer` | Vs. Soccer (Set SC4-3 ?) |
| Vs. Star Luster | 1985 | Shooter | `starlstr` | – |
| Vs. Stroke & Match Golf | 1984 | Sports | `smgolf` | Vs. Stroke & Match Golf (Ladies Version, Set LG4 ?), Vs. Stroke & Match Golf (Ladies Version, Set LG4 E), Vs. Stroke & Match Golf (Men Version) (Japan, Set GF3 B), Vs. Stroke & Match Golf (Men Version, Set GF4-2 ?) |
| Vs. Super Mario Bros. | 1986 | Platform | `suprmrio` | Vs. Skate Kids. (Graphic Hack Of Super Mario Bros.), Vs. Super Mario Bros. (Bootleg With Z80, Set 1), Vs. Super Mario Bros. (Bootleg With Z80, Set 2), Vs. Super Mario Bros. (Set ?, Harder) |
| Vs. Super SkyKid | 1985 | Shooter | `vsskykid` | – |
| Vs. Super Xevious | 1986 | Shooter | `supxevs` | – |
| Vs. T.K.O. Boxing | 1987 | Sports | `tkoboxng` | – |
| Vs. Tetris | 1987 | Puzzle | `vstetris` | – |
| Vs. Top Gun | 1987 | Shooter | `topgun` | – |
| Vs. Balloon Fight | 1984 | Platform | `balonfgt` | – |
| Vs. Baseball | 1984 | Sports | `vsbball` | Vs. Baseball (Japan, Set BA A-1), Vs. Baseball (Japan, Set BA A-2), Vs. Baseball (Japan, Set BA A-3) |
| Vs. Ice Climber Dual | 1984 | Platform | `iceclmrd` | – |
| Vs. Mahjong | 1984 | Mahjong | `vsmahjng` | – |
| Vs. Tennis | 1984 | Sports | `vstennis` | Vs. Tennis (Japan/USA, Set 2), Vs. Tennis (Japan/USA, Set 3) |
| Vs. Wrecking Crew | 1984 | Platform | `wrecking` | – |

---

## Controls

Default MiSTer gamepad mapping:

| Games | D-Pad / Joystick | A | B | Select | Start | Right Shoulder | Left Shoulder |
|-------|------------------|---|---|--------|-------|----------------|---------------|
| Atari R.B.I. Baseball, Battle City, Castlevania, Clu Clu Land, Dr. Mario, Excitebike, The Goonies, Gradius, Ice Climber, Mach Rider, Mighty Bomb Jack, Ninja Jajamaru Kun, Pinball, Platoon, Raid On Bungeling Bay, Slalom, Soccer, Star Luster, Stroke & Match Golf, Super Mario Bros., Super SkyKid, Super Xevious, T.K.O. Boxing, Tetris, Top Gun | Move (8-way) | A | B | Insert Coin | 1 Player Start | 2 Player Start | Pause |
| Duck Hunt, Freedom Force, Gumshoe, Hogan's Alley (light gun) | Aim (also the mouse or the left stick) | Fire (also the left mouse button) | – | Insert Coin | 1 Player Start | 2 Player Start | Pause |
| Balloon Fight, Baseball, Ice Climber Dual, Mahjong, Tennis, Wrecking Crew (DualSystem: pads 1–2 play on screen 1, pads 3–4 on screen 2) | Move (8-way) | A | B | Insert Coin (each pad its own coin) | Select 1 (pads 1, 3) / Select 2 (pads 2, 4) | Select 3 (pads 1, 3) / Select 4 (pads 2, 4) | Pause |

Vs. Hogan's Alley (Italian Bootleg) runs one game on each DualSystem screen: gun 1 (screen 1) is aimed with the mouse,
pad 1's left stick or D-pad and fires with the left mouse button or pad 1's A; gun 2 (screen 2) is aimed with pad 3's
left stick or D-pad and fires with pad 3's A. Coins 1–2 play screen 1, coins 3–4 screen 2.

---

## Features

- Arcade-accurate CPU timing
- The PPU types (RP2C04 palettes, RC2C05 register swaps) and the cartridge mappers / protection the supported games use
- DualSystem games on two screens: "Screen Layout" option (stacked, side by side, one screen only, or split between
  HDMI and the analog output)
- Light-gun games playable with the mouse or a stick, with an optional crosshair
- Battery RAM (NVRAM) saved per game: "Autosave NVRAM" option
- High scores saved, in the same save file as the battery RAM; games without battery RAM: "Autosave Hiscores" option
- The Vs. Super Mario Bros. bootleg on its own board: discrete-logic video (no Nintendo PPU) and a Z80 with two SN76489
  sound chips
- Flip Screen option: the whole picture turned 180° in the core (HDMI and analog)
- MiSTer-compatible .mra provided
- Verified ROM definitions with checksums

---

## ROM Requirements

ROM files are **not included**.

To use this arcade core, you must provide legally obtained ROM files.

To simplify setup:

- `.mra` files are provided in the **Releases** section.
- The `.mra` specifies all required ROM files along with checksums.
- The ROM `.zip` filename corresponds to the naming convention used by the MAME project.

For setup instructions and environment configuration, refer to:

MiSTer Arcade ROM guide:  
https://github.com/MiSTer-devel/Main_MiSTer/wiki/Arcade-Roms

---

## Installation

1. Copy the core `.rbf` file to your MiSTer `/_Arcade/cores` folder.
2. Copy the `.mra` files to your MiSTer `/_Arcade` folder, including the `_alternatives` folder (other versions of
   the games).
3. Place the appropriate ROM `.zip` files in your `/games/mame` directory.
4. Launch the core from the MiSTer Arcade menu.

---

## Legal Notice

This project contains **no copyrighted game data**.

Users are responsible for obtaining and using ROM files in accordance with applicable laws.

Do not request ROM files in issues or discussions.

---

## Credits

FPGA core development: RodimusFVC  
Original arcade games © Nintendo and the respective publishers
