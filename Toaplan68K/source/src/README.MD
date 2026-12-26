<p align="center">
  <img src="Useful Information/ComeBackToto.png" width="260">
  <img src="Useful Information/CookieAndBibi2.png" width="260">
  <img src="Useful Information/CookieAndBibi3.png" width="260">
  <img src="Useful Information/DemonsWorld.png" width="260">
  <img src="Useful Information/FinalTetris.png" width="260">
  <img src="Useful Information/FireShark.png" width="260">
  <img src="Useful Information/FlyingShark.png" width="260">
  <img src="Useful Information/GulfWarII.png" width="260">
  <img src="Useful Information/Hellfire.png" width="260">
  <img src="Useful Information/HyperPacman.png" width="260">
  <img src="Useful Information/Macheonlu.png" width="260">
  <img src="Useful Information/NewHyperMan.png" width="260">
  <img src="Useful Information/OutZone.png" width="260">
  <img src="Useful Information/PuzzleBreak.png" width="260">
  <img src="Useful Information/PuzzleExpressMoreMore.png" width="260">
  <img src="Useful Information/PuzzleExpressMoreMorePlus.png" width="260">
  <img src="Useful Information/PuzzleKing.png" width="260">
  <img src="Useful Information/RallyBike.png" width="260">
  <img src="Useful Information/SnowBros.png" width="260">
  <img src="Useful Information/Suhoseong.png" width="260">
  <img src="Useful Information/ToppyAndRappy.png" width="260">
  <img src="Useful Information/Truxton.png" width="260">
  <img src="Useful Information/TwinCobra.png" width="260">
  <img src="Useful Information/Twinkle.png" width="260">
  <img src="Useful Information/Vimana.png" width="260">
  <img src="Useful Information/ZeroWing.png" width="260">
</p>

<h1 align="center">Toaplan68K FPGA Core</h1>

<p align="center">
  Arcade hardware implementation for MiSTer FPGA
</p>

---

## Overview

FPGA implementation of the 68000-based Toaplan arcade boards of 1987-1991: **Truxton (1988)**, Hellfire, Zero Wing, Demon's World,
Out Zone, Vimana, Fire Shark, Rally Bike, Flying Shark, Twin Cobra, Gulf War II, Snow Bros., Come Back Toto and SemiCom's
games on copies of the Snow Bros. board. One core runs them all; the .mra you launch
selects the game and its board.

This core targets MiSTer FPGA and aims for accurate gameplay behavior, video timing, and sound reproduction.

---

## Core Information

| Field        | Value |
|--------------|--------|
| Core Name    | Toaplan68K |
| Developer    | Toaplan (Gulf War II: Comad; Come Back Toto: SoftClub; Hyper Pacman and the other puzzle games: SemiCom and partners) |
| Players      | 1–2 (alternating or together, by game) |

## Games

26 games, plus 48 other versions in `_alternatives`:

| Game | Year | Genre | MAME set | Other versions (`_alternatives`) |
|------|------|-------|----------|----------------------------------|
| Come Back Toto | 1996 | Platform | `toto` | – |
| Cookie & Bibi 2 | 1996 | Puzzle | `cookbib2` | Cookie & Bibi 2 (English - Korean), Cookie & Bibi 2 (English, Set 2), Cookie & Bibi 2 (English, Set 3) |
| Cookie & Bibi 3 | 1997 | Puzzle | `cookbib3` | – |
| Demon's World | 1990 | Shooter | `demonwld` | Demon's World (World) - Horror Story (Japan) (Set 2), Demon's World (World) - Horror Story (Japan) (Set 3), Demon's World (World) - Horror Story (Japan) (Set 4), Demon's World (World) - Horror Story (Japan) (Set 5), Demon's World (World) - Horror Story (Japan) (Set 6) |
| Final Tetris | 1993 | Puzzle | `finalttr` | – |
| Fire Shark | 1990 | Shooter | `fireshrk` | Fire Shark (Earlier), Fire Shark (Korea, Set 1, Easier), Fire Shark (Korea, Set 2, Harder), Jiao! Jiao! Jiao! (China), Same! Same! Same! (Japan, 1P Set), Same! Same! Same! (Japan, 1P Set, NEW VER! Hack), Same! Same! Same! (Japan, 2P Set) |
| Flying Shark | 1987 | Shooter | `fshark` | Flyin' Shark (Bootleg Of Hishou Zame), Flying Shark (Bootleg With 8741), Flying Shark (World, Bootleg), Hishou Zame (Japan), Hishou Zame (Japan, Bootleg), Sky Shark (Bootleg), Sky Shark (US, Set 1), Sky Shark (US, Set 2) |
| Gulf War II | 1991 | Shooter | `gulfwar2` | Gulf War II (Set 2) |
| Hellfire | 1989 | Shooter | `hellfire` | Hellfire (1P Set), Hellfire (1P Set, Older), Hellfire (2P Set, Older) |
| Hyper Pacman | 1995 | Maze | `hyperpac` | Hyper Pacman (Bootleg) |
| Macheonlu | 1999 | Puzzle | `mcheonru` | – |
| New HyperMan | 1998 | Puzzle | `3in1semi` | New HyperMan (3-In-1 With Cookie & Bibi & HyperMan) (Set 2) |
| Out Zone | 1990 | Shooter | `outzone` | Out Zone (Harder), Out Zone (Old Set), Out Zone (Older Set), Out Zone (Oldest Set), Out Zone (Zero Wing TP-015 PCB Conversion) |
| Puzzle Break | 1997 | Puzzle | `pzlbreak` | Puzzle Break (Set 2) |
| Puzzle Express More More Plus | 1999 | Puzzle | `moremorp` | – |
| Puzzle Express More More | 1999 | Puzzle | `moremore` | – |
| Puzzle King | 2002 | Puzzle | `4in1boot` | – |
| Rally Bike | 1988 | Driving | `rallybik` | – |
| Snow Bros. - Nick & Tom | 1990 | Platform | `snowbros` | Snow Bros. - Nick & Tom (Dooyong License), Snow Bros. - Nick & Tom (Japan), Snow Bros. - Nick & Tom (Set 2), Snow Bros. - Nick & Tom (Set 3), Snow Bros. - Nick & Tom (Set 4) |
| Suhoseong | 1997 | Card | `suhosong` | – |
| Toppy & Rappy | 1996 | Puzzle | `toppyrap` | – |
| Truxton | 1988 | Shooter | `truxton` | – |
| Twin Cobra | 1987 | Shooter | `twincobr` | Kyukyoku Tiger (Japan, 2 Player Alternate), Kyukyoku Tiger (Japan, 2 Player Cooperative), Twin Cobra (US) |
| Twinkle | 1997 | Puzzle | `twinkle` | Twinkle (Set 2) |
| Vimana | 1991 | Shooter | `vimana` | Vimana (Japan), Vimana (World) |
| Zero Wing | 1989 | Shooter | `zerowing` | Zero Wing (1P Set), Zero Wing (2P Set, Williams License) |

---

## Controls

Default MiSTer gamepad mapping:

| Games | D-Pad / Joystick | A | B | X | Select | Start | Right Shoulder | Left Shoulder |
|-------|------------------|---|---|---|--------|-------|----------------|---------------|
| Demon's World, Out Zone, Snow Bros., Come Back Toto, SemiCom games | Move (8-way) | Fire | Button 2 | Button 3 | Insert Coin | 1 Player Start | 2 Player Start | Pause |
| Suhoseong | – | High | Low | Hit / Go (Y: Stand / Take) | Insert Coin | Start / Call | Bet / Raise | Pause |
| All others | Move (8-way) | Fire | Button 2 | – | Insert Coin | 1 Player Start | 2 Player Start | Pause |

---

## Features

- Arcade-accurate CPU timing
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
Original arcade games © Toaplan, Taito, Comad, SoftClub, SemiCom
