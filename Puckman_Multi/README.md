<div align="center">
<img src="../docs/assets/bazset-logo-transparent.png" alt="BAZSET" width="180">

# Puckman Multi

**Pac-Man hardware multicore Â· 159 games Â· Analogue Pocket**

<img src="../docs/assets/arcade/puckman_multi/marquee-color.jpg" width="720" alt="Puckman Multi marquee">

![Released](https://img.shields.io/badge/STATUS-RELEASED-16a34a?style=for-the-badge) ![Core](https://img.shields.io/badge/CORE-1.1.1-555?style=for-the-badge)

[![Download core](https://img.shields.io/badge/DOWNLOAD-CORE_ZIP-238636?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Puckman_Multi/Puckman_Multi_Pocket.zip) [![ROM Builder EXE](https://img.shields.io/badge/DOWNLOAD-Windows_ROM_Builder-238636?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Puckman_Multi/BAZSET_PuckmanMulti_ROM_Builder.exe)

[ROM Builder guide](../docs/ROM_BUILDER_GUIDE.md) Â· [MRA recipes](mra/README.md) Â· [Controls](#play-controls) Â· [Source](source/) Â· [All BAZSET cores](../)

</div>

**Released Â· 1.1.1.** Replaces the single-game [Pac-Man core](../Pac_Man/). Pick a game from the list when the core opens: Pac-Man, Puck Man, Ms. Pac-Man and many other games, hacks and bootlegs that run on the same board family.

## Did you know?

- Namco released the game in Japan as Puck Man. Midway licensed it for North America as Pac-Man.
- Ms. Pac-Man began as an add-on board made by General Computer Corporation.

## Pocket setup

1. Download the ROM-free ZIP and extract it to the root of your Pocket SD card.
2. Run BAZSET_PuckmanMulti_ROM_Builder.exe. Choose your MAME ROM folder with **Find in folder**, choose the SD card root, then **BUILD ALL GAMES**. Games you do not have are skipped and listed.
3. Open openFPGA > Arcade > Puckman Multi and pick a game.

If you had the Pac-Man core, you can delete `Cores/bazset.PacMan`. No game ROMs are included.

## Play controls

| Pocket | Game action |
|---|---|
| D-pad | Move (also drives the trackball in Shoot the Bull) |
| A / Y / B / X | Buttons 1 / 2 / 3 / 4, where the game has them |
| Select | Coin |
| Start | Player 1 start |
| R | Player 2 start |
| L | Rack test |

## Testing and known limits

The owner confirmed this exact bitstream works on Analogue Pocket, including Ms. Pac-Man. The other sets have not been checked one by one on hardware. Screen rotation for non-vertical games, Dock and player 2 are not verified. All 159 ROM images build from real archives and match their MRA recipes. Internal timing passes at all four corners with +0.121 ns worst slack; external I/O ports have no timing constraints.

DIP switches are fixed at each game's defaults. There is no DIP menu, pause, save state or high score save. MTV Rock-N-Roll Trivia, Big Bucks, the two Super ABC sets, the Crazy Otto / Otto Project sets and Pac-Manic Miner are not included.

## Supported games

| Game | Required local archives |
|---|---|
| Abscam | abscam.zip puckman.zip |
| Ali Baba And 40 Thieves | alibaba.zip |
| Atlantic City Action | acitya.zip bwcasino.zip |
| Barracuda | baracuda.zip puckman.zip |
| Birdiy | birdiy.zip |
| Boardwalk Casino | bwcasino.zip |
| Cannon Ball | cannonbp.zip |
| Caterpillar Pacman Hack | ctrpllrp.zip puckman.zip |
| Crock-Man | crockman.zip puckman.zip |
| Crush Roller | crush.zip |
| Dream Shopper | dremshpr.zip |
| Driving Force | drivfrcp.zip |
| Eggor | eggor.zip |
| Eyes | eyes.zip |
| Gorkans | gorkans.zip mrtnt.zip |
| Joyman | joyman.zip puckman.zip |
| Jr. Pac-Man | jrpacman.zip |
| Jump Shot | jumpshot.zip |
| Jump Shot Engineering Sample | jumpshotp.zip jumpshot.zip |
| Lizard Wizard | lizwiz.zip |
| Miss Packman Plus | mspackpls.zip mspacman.zip |
| Mr. TNT | mrtnt.zip |
| Ms Pac Man Twin | mspactwin.zip |
| Ms. Pac Attack | mspacmat.zip mspacman.zip |
| Ms. Pac-Man | mspacman.zip |
| Ms. Pac-Man Heart Burn | msheartb.zip mspacman.zip |
| Ms. Pac-Man Plus | mspacpls.zip mspacman.zip |
| Ms. Pacman Champion Edition - Super Zola-Puc Gal | mschamps.zip mspacman.zip |
| Ms. Pacman Champion Edition - Zola-Puc Gal | mschamp.zip mspacman.zip |
| Naughty Mouse | nmouse.zip |
| New Puck-X | newpuckx.zip puckman.zip |
| Number Crash | numcrash.zip |
| Pac-Man Plus | pacplus.zip |
| Pacman Club - Club Lambada | clubpacm.zip |
| Pengo | pengo.zip |
| Piranha | piranha.zip puckman.zip |
| Ponpoko | ponpoko.zip |
| Popeye-Man | popeyeman.zip puckman.zip |
| Porky | porky.zip |
| Puck Man | puckman.zip |
| Shoot The Bull | shootbul.zip |
| Super Chick | schick.zip |
| Van-Van Car | vanvan.zip |
| Woodpecker | woodpeck.zip |
| Beastie Feastie (Pac-Man Conversion, Set 1) | beastfp.zip suprglob.zip |
| Beastie Feastie (Pac-Man Conversion, Set 2) | beastfpa.zip suprglob.zip |
| Buccaneer (Set 1) | bucaner.zip puckman.zip |
| Buccaneer (Set 2) | bucanera.zip puckman.zip |
| Candory (Ponpoko Bootleg With Mario) | candory.zip ponpoko.zip |
| Come Come (Petaco SA Bootleg Of Puck Man) | pacmanpe.zip puckman.zip |
| Come-Cocos (Ms. Pac-Man) ('Made In Greece' Herle SA Bootleg) | mspacmanbhe.zip mspacman.zip |
| Come-Cocos (Ms. Pac-Man) ('Made In Greece' Tecnausa Bootleg) | mspacmanbcc.zip mspacman.zip |
| Come-Cocos (Ms. Pac-Man) ('Made In Greece' Triunvi Bootleg, Set 1) | mspacmanblt.zip mspacman.zip |
| Come-Cocos (Ms. Pac-Man) ('Made In Greece' Triunvi Bootleg, Set 2) | mspacmanblt2.zip mspacman.zip |
| Come-Cocos (Ms. Pac-Man) ('Made In Greece' Triunvi Bootleg, Set 3) | mspacmanblt3.zip mspacman.zip |
| Come-Cocos (Ms. Pac-Man) (Cocamatic Bootleg) | mspacmanbco.zip mspacman.zip |
| Crock-Man (Marti Colls Bootleg Of Rene Pierre Crock-Man) | crockmnf.zip puckman.zip |
| Crush Roller (Bootleg, Set 1) | crushbl.zip crush.zip |
| Crush Roller (Bootleg, Set 2) | crushbl2.zip crush.zip |
| Crush Roller (Bootleg, Set 3) | crushbl3.zip crush.zip |
| Crush Roller (Bootleg, Set 4) | crushs.zip crush.zip |
| Crush Roller (Famare SA PCB) | crushrlf.zip crush.zip |
| Crush Roller (Set 2) | crush2.zip crush.zip |
| Crush Roller (Set 3) | crush3.zip crush.zip |
| Crush Roller (Set 4) | crush4.zip crush.zip |
| Crush Roller (Set 5) | crush5.zip crush.zip |
| Eeekk! (Pac-Man Conversion) | eeekkp.zip eeekk.zip |
| Eight Ball Action (Pac-Man Conversion) | 8bpm.zip 8ballact.zip |
| Eyes (Bootleg, Set 1) | eyesb.zip eyes.zip |
| Eyes (Bootleg, Set 2, Decrypted) | eyeszacb.zip eyes.zip |
| Eyes (Italy) | eyeszac.zip eyes.zip |
| Eyes (US, Set 2) | eyes2.zip eyes.zip |
| Hangly-Man (Set 1) | hangly.zip puckman.zip |
| Hangly-Man (Set 2) | hangly2.zip puckman.zip |
| Hangly-Man (Set 3) | hangly3.zip puckman.zip |
| Jr. Pac-Man (Pengo Hardware, Bootleg) | jrpacmbl.zip jrpacman.zip |
| Jr. Pac-Man (Speedup Hack) | jrpacmanf.zip jrpacman.zip |
| Korosuke Roller (Japan) | korosuke.zip crush.zip |
| Magic Brush (Bootleg Of Crush Roller) | mbrush.zip crush.zip |
| Make Trax (US Set 1) | maketrax.zip crush.zip |
| Make Trax (US Set 2) | maketrxb.zip crush.zip |
| Miss Pukman ('Made In Greece' Datamat Bootleg) | mspacmanbgd.zip mspacman.zip |
| Mr Pac-Turbo ('Made In Greece' Fermin Bootleg) | mspacmanbgf.zip mspacman.zip |
| Ms Pac Man Twin (Argentina, Set 2) | mspactwina.zip mspactwin.zip |
| Ms. Pac-Man ('Made In Greece' Bootleg, Set 1) | mspacmanbg.zip mspacman.zip |
| Ms. Pac-Man ('Made In Greece' Bootleg, Set 2) | mspacmanbg2.zip mspacman.zip |
| Ms. Pac-Man ('Made In Greece' Enavi Bootleg) | mspacmanbgc.zip mspacman.zip |
| Ms. Pac-Man ('Made In Greece' Triunvi Bootleg) | mspacmanblt4.zip mspacman.zip |
| Ms. Pac-Man (Bootleg On Crush Roller Hardware) | mspacmancr.zip mspacman.zip |
| Ms. Pac-Man (Bootleg, Encrypted) | mspacmbe.zip mspacman.zip |
| Ms. Pac-Man (Bootleg, Set 1) | mspacmab.zip mspacman.zip |
| Ms. Pac-Man (Bootleg, Set 2) | mspacmab2.zip mspacman.zip |
| Ms. Pac-Man (Bootleg, Set 3) | mspacmab3.zip puckman.zip |
| Ms. Pac-Man (Bootleg, Set 4) | mspacmab4.zip mspacman.zip |
| Ms. Pac-Man (Bootleg, Set 5) | mspacmab5.zip puckman.zip |
| Ms. Pac-Man (Bootleg, Set 6) | mspacmab6.zip mspacman.zip |
| Ms. Pac-Man (Elmac Bootleg, Earlier) | mspacmane.zip mspacman.zip |
| Ms. Pac-Man (Elmac Bootleg, Later) | mspacmane2.zip mspacman.zip |
| Ms. Pac-Man (Impeuropex Bootleg) | mspacmanbi.zip mspacman.zip |
| Ms. Pac-Man (Leisure And Allied Bootleg) | mspacmanlai.zip mspacman.zip |
| Ms. Pac-Man (Marti Colls Bootleg) | mspacmbmc.zip mspacman.zip |
| Ms. Pac-Man (Novatronic Bootleg) | mspacmbn.zip mspacman.zip |
| Ms. Pac-Man (Playmark Bootleg) | mspacmanbpl.zip mspacman.zip |
| Ms. Pac-Man (Speedup Hack) | mspacmnf.zip mspacman.zip |
| Ms. Pac-Man II (Orca Bootleg, Set 1) | mspacii.zip mspacman.zip |
| Ms. Pac-Man II (Orca Bootleg, Set 2) | mspacii2.zip mspacman.zip |
| Mustafa And 40 Thieves (Bootleg) | alibabab.zip alibaba.zip |
| Naughty Mouse (Set 2) | nmouseb.zip nmouse.zip |
| Newpuc2 (Set 1) | newpuc2.zip puckman.zip |
| Newpuc2 (Set 2) | newpuc2b.zip puckman.zip |
| Pac Man (FAMARE S.A. Bootleg Of Puck Man) | pacmanfm.zip puckman.zip |
| Pac Man (U.Games Bootleg Of Puck Man) | pacmanug.zip puckman.zip |
| Pac-Gal (Set 1) | pacgal.zip mspacman.zip |
| Pac-Gal (Set 2) | pacgal2.zip mspacman.zip |
| Pac-Man (Hearts) | pacheart.zip puckman.zip |
| Pac-Man (JPM Bootleg) | pacmanjpm.zip puckman.zip |
| Pac-Man (Midway) | pacman.zip puckman.zip |
| Pac-Man (Midway, Harder) | pacmod.zip puckman.zip |
| Pac-Man (Midway, Speedup Hack) | pacmanf.zip puckman.zip |
| Pac-Man (Model Racing Bootleg) | pacmanmr.zip puckman.zip |
| Pac-Man (SegaSA - Sonic) | pacmanso.zip puckman.zip |
| Pac-Man (Video Game SA Bootleg) | pacmanvg.zip puckman.zip |
| Pacman Club (Argentina) | clubpacma.zip clubpacm.zip |
| Pacu-Man (Spanish Bootleg Of Puck Man) | pacuman.zip puckman.zip |
| Paint Roller (Bootleg Of Crush Roller) | paintrlr.zip crush.zip |
| Painter (Hack Of Crush Roller) | painter.zip crush.zip |
| Pengo (Bootleg On Pac-Man Hardware, Set 1) | pengojpm.zip pengo.zip |
| Pengo (Bootleg On Pac-Man Hardware, Set 2) | pengopac.zip pengo.zip |
| Pengo (Japan, 315-5007 Type, Rev A) | pengojb.zip pengo.zip |
| Pengo (Japan, 315-5010 Type, Rev C) | pengoja.zip pengo.zip |
| Pengo (Japan, Bootleg) | pengojbl.zip pengo.zip |
| Pengo (Japan, Not Encrypted) | pengoj.zip pengo.zip |
| Pengo (Marti Colls Bootleg On Pac-Man Hardware, Set 1) | pengomc1.zip pengo.zip |
| Pengo (Marti Colls Bootleg On Pac-Man Hardware, Set 2) | pengomc2.zip pengo.zip |
| Pengo (World, 315-5010 Type, Set 1) | pengoa.zip pengo.zip |
| Pengo (World, 315-5010 Type, Set 2) | pengob.zip pengo.zip |
| Pengo (World, 315-5010 Type, Set 3) | pengoc.zip pengo.zip |
| Penta (Bootleg) | penta.zip pengo.zip |
| Pinguinos (Spanish Bootleg On Pac-Man Hardware) | pinguinos.zip pengo.zip |
| Piranha (Hack) | piranhah.zip puckman.zip |
| Piranha (Older) | piranhao.zip puckman.zip |
| Ponpoko (Venture Line) | ponpokov.zip ponpoko.zip |
| Puck Man (Alca Bootleg) | puckmana.zip puckman.zip |
| Puck Man (Bootleg, Set 1) | puckmanb.zip puckman.zip |
| Puck Man (Bootleg, Set 2) | puckmanh.zip puckman.zip |
| Puck Man (Bootleg, Set 3) | puckmanb3.zip puckman.zip |
| Puck Man (Japan, Set 2) | puckmod.zip puckman.zip |
| Puck Man (Spanish, 'Made In Greece' Bootleg) | pacmansp.zip puckman.zip |
| Puck Man (Speedup Hack) | puckmanf.zip puckman.zip |
| Super Glob (Pac-Man Hardware) | sprglobp.zip suprglob.zip |
| Super Glob (Pac-Man Hardware, German Bootleg) | sprglbpg.zip suprglob.zip |
| Super Ms. Pac-Man (Turbo Hack, NVC284 - NVC285 Hardware) | mspacmanhnc.zip mspacman.zip |
| The Glob (Pac-Man Hardware, Magic Electronics) | theglobme.zip suprglob.zip |
| The Glob (Pac-Man Hardware, Set 1) | theglobp.zip suprglob.zip |
| The Glob (Pac-Man Hardware, Set 2) | theglobpa.zip suprglob.zip |
| Titan (Hack Of Pac-Man) | titanpac.zip puckman.zip |
| Van-Van Car (Karateco, Set 1) | vanvank.zip vanvan.zip |
| Van-Van Car (Karateco, Set 2) | vanvanb.zip vanvan.zip |
| Woodpecker (Set 2) | woodpeca.zip woodpeck.zip |

## Credits

Arcade hardware HDL by [RodimusFVC](https://github.com/RodimusFVC/Arcade-Pacman_MiSTer), MIT license, based on MAME research. BAZFRAME Pocket framework, Pocket adaptation and Windows ROM Builder by BAZSET.

[Build instructions](BUILD.md) Â· [Notices](NOTICE.txt) Â· [Release receipt](RELEASE_RECEIPT.json) Â· [Compatibility](../docs/COMPATIBILITY.md)

## Follow BAZSET

[Patreon](https://www.patreon.com/c/bazset) Â· [Slop Goblins Discord](https://discord.gg/epjZXhukK) Â· [X](https://x.com/bazset_)

**Happy Gaming!**
