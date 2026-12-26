<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="docs/assets/readme/arcade.png" alt="BAZSET OpenFPGA Collection — The arcade. In your pocket. Explore the arcade website." width="1200"></a>

# OpenFPGA COLLECTION

**[Explore the BAZSET arcade](https://bazset.github.io/OpenFPGA_BAZSET/)** &nbsp;·&nbsp; [Browse the arcade catalogue](#-browse-the-arcade) &nbsp;·&nbsp; [Development lab](#-development-lab) &nbsp;·&nbsp; [First install](#-getting-started)

**[Download BAZSET Pocket Manager for Windows](https://bazset.github.io/OpenFPGA_BAZSET/pocket-manager/)** — manage BAZSET cores and convert your own local game archives.

Classic arcade hardware on Analogue Pocket, one game at a time. Open a marquee for the game's story, controls and setup guide, or [search the full collection](https://bazset.github.io/OpenFPGA_BAZSET/).

![Platform](https://img.shields.io/badge/PLATFORM-Analogue_Pocket-2563eb?style=for-the-badge) ![Projects](https://img.shields.io/badge/PROJECTS-55-eab308?style=for-the-badge) ![ROMs](https://img.shields.io/badge/GAME_ROMS-Not_included-555?style=for-the-badge)

[![Patreon](https://img.shields.io/badge/CHAT%20%26%20QUIPS-Patreon-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/c/bazset) [![Discord](https://img.shields.io/badge/JOIN-Slop_Goblins-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/epjZXhukK) [![X](https://img.shields.io/badge/FOLLOW-%40bazset__-181818?style=for-the-badge&logo=x&logoColor=white)](https://x.com/bazset_)

[Join the community](#-join-the-community) · [ROM Builder tutorial](docs/ROM_BUILDER_GUIDE.md) · [MRA recipes](docs/MRA_COVERAGE.md) · [Compatibility](docs/COMPATIBILITY.md) · [Analogizer](#-analogizer-support) · [Developer information](#-developer-information)

</div>

---

## 🎮 New to Analogue Pocket? Start here!

**No FPGA compiling required.** If this is your first BAZSET arcade core, follow the illustrated guide. It shows how to install the core, choose your own arcade ZIP, run the ROM Builder, and put the generated game data on your Pocket SD card.

[![Start here](https://img.shields.io/badge/START_HERE-ROM_Builder_Tutorial-f5bc2b?style=for-the-badge&logo=bookstack&logoColor=0b1727)](docs/ROM_BUILDER_GUIDE.md)

**Download core → Extract to SD root → Build your ROM → Play!**

---

## 📊 Your arcade at a glance

[Compatibility dashboard](docs/COMPATIBILITY.md) · [What's new](docs/WHATS_NEW.md) · [Report a core bug](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

**54 public releases · 1 development / experimental projects · 55 total**

**525 selectable ROM sets across released packages** (including regional variants; individual hardware qualification is listed on each game page).

[![Visit the arcade website](https://img.shields.io/badge/VISIT-BAZSET_ARCADE-f5bc2b?style=for-the-badge)](https://bazset.github.io/OpenFPGA_BAZSET/)

The dashboard lists versions, original display orientation and controller test results. If something goes wrong, the bug report form walks you through what to capture.

---

## 🕹️ Browse the arcade

Every card lists the arcade publisher, year, genre, orientation, selectable ROM sets, current package version and qualification notes. Open a marquee for the full game guide. Gameplay and release posts on Patreon may require sign-in.

<table>
<tr>
<td align="center" valign="top" width="50%">
<a href="Asuka_and_Asuka/"><img src="docs/assets/readme/asuka.jpg" alt="Asuka Shoot &apos;em Up Collection marquee" width="480"></a><br>
<h3><a href="Asuka_and_Asuka/">Asuka Shoot ’em Up Collection</a></h3>
<strong>Taito / Visco · 1988–1993</strong><br>
<em>Shoot ’em up / maze · Vertical</em><br>
<strong>5 selectable ROM sets</strong><br><br>
Three owner-tested vertical shooters: Asuka &amp; Asuka, Earth Joker and Galmedes, plus bonus game Maze of Flott. Replaces the original Asuka core in place.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Asuka_and_Asuka/Asuka_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.3-238636?style=flat-square" alt="Download Asuka Shoot ’em Up Collection 1.0.3"></a><br>
<sub>Build: 1.0.3 (P011) · Four owner-tested game families; multiplayer not independently verified</sub><br><br>
<a href="Asuka_and_Asuka/">Game guide</a> · <a href="Asuka_and_Asuka/#pocket-setup">Setup</a> · <a href="Asuka_and_Asuka/#play-controls">Controls</a> · <a href="docs/assets/references/asuka_and_asuka/asuka-asuka-original-arcade-promotional-flyer-44a38478.webp">Artwork</a>
</td>
<td align="center" valign="top" width="50%">
<a href="B_Rap_Boys/"><img src="docs/assets/readme/brapboys.jpg" alt="B.Rap Boys arcade marquee" width="480"></a><br>
<h3><a href="B_Rap_Boys/">B.Rap Boys</a></h3>
<strong>Kaneko · 1992</strong><br>
<em>Beat ’em up · Horizontal</em><br>
<strong>1 selectable ROM set</strong><br><br>
Hip-hop, street brawls and three heroes on wheels.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/B_Rap_Boys/BRapBoys_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-0.1.0--m15-238636?style=flat-square" alt="Download B.Rap Boys 0.1.1-m15"></a><br>
<sub>Build: M15 (0.1.1-m15) · Three-player mapping documented; external controllers not independently verified</sub><br><br>
<a href="B_Rap_Boys/">Game guide</a> · <a href="B_Rap_Boys/#pocket-setup">Setup</a> · <a href="B_Rap_Boys/#play-controls">Controls</a> · <a href="docs/assets/references/b_rap_boys/street-action-72d0845e.webp">Artwork</a><br><a href="https://www.patreon.com/bazset/posts/b-rap-boys-1992-177829797">Gameplay / release post</a>
</td>
</tr>
<tr>
<td align="center" valign="top" width="50%">
<a href="Blood_Warrior/"><img src="docs/assets/readme/bloodwar.jpg" alt="Blood Warrior arcade marquee" width="480"></a><br>
<h3><a href="Blood_Warrior/">Blood Warrior</a></h3>
<strong>Kaneko · 1994</strong><br>
<em>Fighting · Horizontal</em><br>
<strong>2 selectable ROM sets</strong><br><br>
Digitized martial artists battle in an arcade tournament. Includes Blood Warrior (World) and Oedo Fight (Japan).<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Blood_Warrior/BloodWarrior_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-0.1.1-238636?style=flat-square" alt="Download Blood Warrior 0.1.1"></a><br>
<sub>Build: R16 (0.1.1) · Multiplayer not independently verified on Pocket</sub><br><br>
<a href="Blood_Warrior/">Game guide</a> · <a href="Blood_Warrior/#pocket-setup">Setup</a> · <a href="Blood_Warrior/#play-controls">Controls</a> · <a href="docs/assets/references/blood_warrior/arcade-combat-ninjataro-vs-kappa-ecd8ce4d.webp">Artwork</a><br><a href="https://www.patreon.com/bazset/posts/blood-warrior-177836765">Gameplay / release post</a>
</td>
<td align="center" valign="top" width="50%">
<a href="Bonks_Adventure/"><img src="docs/assets/readme/bonkadv.jpg" alt="Bonk's Adventure arcade marquee" width="480"></a><br>
<h3><a href="Bonks_Adventure/">Bonk's Adventure</a></h3>
<strong>Kaneko · 1994</strong><br>
<em>Action platformer · Horizontal</em><br>
<strong>1 selectable ROM set</strong><br><br>
Guide the prehistoric hero through short, colourful arcade stages, head-butting enemies, jumping over hazards and collecting bonuses.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Bonks_Adventure/BonksAdventure_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.0-238636?style=flat-square" alt="Download Bonk's Adventure 1.0.0"></a><br>
<sub>Build: 1.0.0 (B01/P001) · Owner-tested; multiplayer not independently verified</sub><br><br>
<a href="Bonks_Adventure/">Game guide</a> · <a href="Bonks_Adventure/#pocket-setup">Setup</a> · <a href="Bonks_Adventure/#play-controls">Controls</a> · <a href="docs/assets/references/bonks_adventure/bonk-s-adventure-original-european-arcade-flyer-adf1acfa.webp">Artwork</a>
</td>
</tr>
<tr>
<td align="center" valign="top" width="50%">
<a href="Bonze_Adventure/"><img src="docs/assets/readme/bonzeadv.jpg" alt="Bonze Adventure arcade marquee" width="480"></a><br>
<h3><a href="Bonze_Adventure/">Bonze Adventure</a></h3>
<strong>Taito · 1988</strong><br>
<em>Action platformer · Horizontal</em><br>
<strong>2 selectable ROM sets</strong><br><br>
A monk battles supernatural creatures through a colourful underworld. Includes Bonze Adventure and Jigoku Meguri (Japan). Owner-tested on Pocket.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Bonze_Adventure/BonzeAdventure_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.1-238636?style=flat-square" alt="Download Bonze Adventure 1.0.1"></a><br>
<sub>Build: 1.0.1 (P011) · Owner-tested; multiplayer not independently verified</sub><br><br>
<a href="Bonze_Adventure/">Game guide</a> · <a href="Bonze_Adventure/#pocket-setup">Setup</a> · <a href="Bonze_Adventure/#play-controls">Controls</a> · <a href="docs/assets/references/bonze_adventure/bonze-adventure-original-japanese-promotional-fl-cd144f62.webp">Artwork</a>
</td>
<td align="center" valign="top" width="50%">
<a href="CPS3/"><img src="docs/assets/readme/cps3.jpg" alt="Capcom CPS III arcade marquee" width="480"></a><br>
<h3><a href="CPS3/">Capcom CPS III</a></h3>
<strong>Capcom · 1996–1999</strong><br>
<em>Fighting system · Horizontal</em><br>
<strong>6 selectable ROM sets</strong><br><br>
All six CPS III games in one core, including Third Strike.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/CPS3/CPS3_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.0-238636?style=flat-square" alt="Download Capcom CPS III"></a><br>
<sub>Build: 1.0.0 (P1285)</sub><br><br>
<a href="CPS3/">Game guide</a> · <a href="CPS3/#pocket-setup">Setup</a> · <a href="CPS3/#play-controls">Controls</a> · <a href="docs/assets/cps3-third-strike-flyer.webp">Artwork</a><br><a href="https://www.patreon.com/bazset/posts/cps-3-system-177444858">Gameplay / release post</a>
</td>
</tr>
<tr>
<td align="center" valign="top" width="50%">
<a href="Chack_n_Pop/"><img src="docs/assets/readme/chaknpop.jpg" alt="Chack'n Pop arcade marquee" width="480"></a><br>
<h3><a href="Chack_n_Pop/">Chack'n Pop</a></h3>
<strong>Taito · 1983 (copyright)</strong><br>
<em>Maze / puzzle · Horizontal</em><br>
<strong>1 selectable ROM set</strong><br><br>
Escape the maze, rescue the hearts and watch the hatching eggs.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Chack_n_Pop/ChacknPop_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-B01-238636?style=flat-square" alt="Download Chack'n Pop B01"></a><br>
<sub>Build: B01 · Multiplayer not independently verified on Pocket</sub><br><br>
<a href="Chack_n_Pop/">Game guide</a> · <a href="Chack_n_Pop/#pocket-setup">Setup</a> · <a href="Chack_n_Pop/#play-controls">Controls</a> · <a href="docs/assets/references/chack_n_pop/chack-n-pop-arcade-artwork-a327ffe4.webp">Artwork</a><br><a href="https://www.patreon.com/bazset/posts/chackn-pop-taito-177447582">Gameplay / release post</a>
</td>
<td align="center" valign="top" width="50%">
<a href="Chase_HQ/"><img src="docs/assets/references/chase_hq/chase-h-q-original-arcade-marquee-48ba07dd.webp" alt="Chase H.Q. arcade marquee" width="480"></a><br>
<h3><a href="Chase_HQ/">Chase H.Q.</a></h3>
<strong>Taito · 1988</strong><br>
<em>Arcade racing · Horizontal</em><br>
<strong>1 game</strong><br><br>
Take the wheel of an undercover police car, race against the clock and stop fleeing criminals. Owner-tested on Analogue Pocket.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Chase_HQ/ChaseHQ_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.0-238636?style=flat-square" alt="Download Chase H.Q. 1.0.0"></a><br>
<sub>1.0.0 · Owner-tested; timing not fully closed</sub><br><br>
<a href="Chase_HQ/">Game guide</a> · <a href="Chase_HQ/#pocket-setup">Setup</a> · <a href="Chase_HQ/#play-controls">Controls</a> · <a href="Chase_HQ/mra/README.md">MRAs</a> · <a href="docs/assets/references/chase_hq/original-north-american-flyer-026e05ac.webp">Artwork</a>
</td>
</tr>
<tr>
<td align="center" valign="top" width="50%">
<a href="Diamond_Run/"><img src="docs/assets/references/diamond_run/diamond-run-original-arcade-marquee-374f9de4.webp" alt="Diamond Run arcade marquee" width="480"></a><br>
<h3><a href="Diamond_Run/">Diamond Run</a></h3>
<strong>KH Video · 1989</strong><br>
<em>Maze / Digging · Horizontal</em><br>
<strong>1 selectable ROM set</strong><br><br>
Dig underground, collect gems and outsmart falling rocks. BAZSET’s MiSTer core is now on Analogue Pocket; owner-tested P001.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Diamond_Run/Diamond_Run_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.0-238636?style=flat-square" alt="Download Diamond Run 1.0.0"></a><br>
<sub>Build: 1.0.0 (P001) · Owner-tested; timing passed; Dock and alternate-player operation not independently verified</sub><br><br>
<a href="Diamond_Run/">Game guide</a> · <a href="Diamond_Run/#pocket-setup">Setup</a> · <a href="Diamond_Run/#play-controls">Controls</a> · <a href="docs/assets/references/diamond_run/diamond-run-original-arcade-marquee-374f9de4.webp">Artwork</a>
</td>
<td align="center" valign="top" width="50%">
<a href="Diver_Boy/"><img src="docs/assets/arcade/diver_boy/marquee-color.jpg" alt="Diver Boy marquee" width="480"></a><br>
<h3><a href="Diver_Boy/">Diver Boy</a></h3>
<strong>Gamart · 1992</strong><br>
<em>Platform action · Horizontal</em><br>
<strong>1 game</strong><br><br>
Dive through single-screen underwater stages, grab every pearl and stay away from the sea life. Owner-tested on Analogue Pocket.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Diver_Boy/DiverBoy_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.0-238636?style=flat-square" alt="Download Diver Boy 1.0.0"></a><br>
<sub>1.0.0 (P001) · Owner-tested</sub><br><br>
<a href="Diver_Boy/">Game guide</a> · <a href="Diver_Boy/#pocket-setup">Setup</a> · <a href="Diver_Boy/#play-controls">Controls</a> · <a href="Diver_Boy/mra/README.md">MRAs</a> · <a href="docs/assets/arcade/diver_boy/marquee-color.jpg">Artwork</a>
</td>
</tr>
<tr>
<td align="center" valign="top" width="50%">
<a href="Dooyong_Arcade/"><img src="docs/assets/arcade/dooyong-bazset.webp" alt="Dooyong Arcade original fighter jet marquee" width="480"></a><br>
<h3><a href="Dooyong_Arcade/">Dooyong Arcade</a></h3>
<strong>Dooyong · 1990–1996</strong><br>
<em>Arcade Multi · Horizontal and vertical</em><br>
<strong>25 selectable ROM sets</strong><br><br>
10 game families and 25 selectable variants. Vertical shooters and puzzle games; owner-tested P004, experimental timing.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Dooyong_Arcade/Dooyong_Arcade_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.1-238636?style=flat-square" alt="Download Dooyong Arcade 1.0.1"></a><br>
<sub>Build: 1.0.1 (P004) · Owner-tested; formal timing failed (-10.791 ns); Dock/multiplayer not independently verified</sub><br><br>
<a href="Dooyong_Arcade/">Game guide</a> · <a href="Dooyong_Arcade/#pocket-setup">Setup</a> · <a href="Dooyong_Arcade/#play-controls">Controls</a> · <a href="docs/assets/arcade/dooyong-bazset.webp">Artwork</a>
</td>
<td align="center" valign="top" width="50%">
<a href="Dragon_Gun/"><img src="docs/assets/readme/dragngun.jpg" alt="Dragon Gun arcade marquee" width="480"></a><br>
<h3><a href="Dragon_Gun/">Dragon Gun</a></h3>
<strong>Data East · 1992</strong><br>
<em>Arcade shooter | Horizontal</em><br>
<strong>Released | 1.0.0 (Q205)</strong><br><br>
Enter a magical world in Data East’s fantasy gun game. Owner-tested Pocket release; internal timing closed.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-238636?style=flat-square" alt="Released"><br>
<sub>1.0.0 | Owner-tested | Timing closed</sub><br><br>
<a href="Dragon_Gun/Dragon_Gun_Pocket.zip">Download ZIP</a> | <a href="Dragon_Gun/">Game guide</a> · <a href="Dragon_Gun/#pocket-setup">Availability</a> · <a href="Dragon_Gun/#play-controls">Control notes</a> · <a href="docs/assets/references/dragon_gun/dragon-gun-original-north-american-promotional-f-d6d88b78.webp">Artwork</a>
</td>
</tr>
<tr>
<td align="center" valign="top" width="50%">
<a href="Dyger/"><img src="docs/assets/readme/dyger.jpg" alt="Dyger arcade marquee" width="480"></a><br>
<h3><a href="Dyger/">Dyger</a></h3>
<strong>Philko · 1989</strong><br>
<em>Scrolling shooter · Vertical (ROT270)</em><br>
<strong>1 selectable ROM set</strong><br><br>
Vertical scrolling shooter, tested on Pocket with the correct ROT270 orientation. Standalone core using the shared Turtle Ship FPGA logic.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Dyger/Dyger_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.0-238636?style=flat-square" alt="Download Dyger 1.0.0"></a><br>
<sub>Build: 1.0.0 · Owner-tested; substituted PROMs</sub><br><br>
<a href="Dyger/">Game guide</a> · <a href="Dyger/#pocket-setup">Setup</a> · <a href="Dyger/#hardware-and-controls">Controls</a> · <a href="docs/assets/readme/dyger.jpg">Artwork</a>
</td>
<td align="center" valign="top" width="50%">
<a href="Fantasia/"><img src="docs/assets/references/expro02/expro02-title.webp" alt="EXPRO-02 Arcade Collection title screen" width="480"></a><br>
<h3><a href="Fantasia/">EXPRO-02 Arcade Collection</a></h3>
<strong>Kaneko / Comad · 1990–2002</strong><br>
<em>Qix-style territory puzzle collection · Horizontal and vertical</em><br>
<strong>34 game/revision profiles · 1.0.0</strong><br><br>
Gals Panic, Fantasia, Fantasy '95, Miss World, Super Model, Zip &amp; Zap and more in one Arcade Multi core. Tested on a real Analogue Pocket; build your ROMs with the included Windows ROM Builder. No ROMs included.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Fantasia/EXPRO02_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.0-238636?style=flat-square" alt="Download EXPRO-02 Arcade Collection 1.0.0"></a><br>
<sub>Known issue: Fantasia CONTINUE text is upside down</sub><br><br>
<a href="Fantasia/">Game guide</a> · <a href="Fantasia/#installation">Install</a> · <a href="Fantasia/mra/README.md">MRA / EXP2 notes</a> · <a href="Fantasia/source/">Source</a>
</td>
</tr>
<tr>
<td align="center" valign="top" width="50%">
<a href="Galaxian_Hardware/"><img src="docs/assets/readme/galaxian-hardware-marquee.webp" alt="Galaxian Hardware marquee" width="480"></a><br>
<h3><a href="Galaxian_Hardware/">Galaxian Hardware</a></h3>
<strong>Namco and related hardware · 1979 onward</strong><br>
<em>Arcade Multi · Vertical</em><br>
<strong>23 selectable ROM sets</strong><br><br>
23 selectable sets covering 21 named arcade games, including Galaxian, Moon Cresta, Sky Base and Victory. One compact shared FPGA hardware core, owner-tested on Analogue Pocket.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Galaxian_Hardware/Galaxian_Hardware_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.1-238636?style=flat-square" alt="Download Galaxian Hardware 1.0.1"></a><br>
<sub>Build: 1.0.1 (P117, branding only) · Owner-tested; 23/23 exact-ROM simulated startup; Dock not separately verified</sub><br><br>
<a href="Galaxian_Hardware/">Game guide</a> · <a href="Galaxian_Hardware/#pocket-setup">Setup</a> · <a href="Galaxian_Hardware/#play-controls">Controls</a> · <a href="docs/assets/readme/galaxian-hardware-marquee.webp">Artwork</a><br><a href="Galaxian_Hardware/#games">All 23 game sets</a>
</td>
<td align="center" valign="top" width="50%">
<a href="Gals_Panic_II/"><img src="docs/assets/readme/galpani2.jpg" alt="Gals Panic II arcade marquee" width="480"></a><br>
<h3><a href="Gals_Panic_II/">Gals Panic II</a></h3>
<strong>Kaneko · 1993</strong><br>
<em>Territory puzzle · Vertical</em><br>
<strong>4 selectable ROM sets</strong><br><br>
Released with known issues: the percentage counter can be wrong, some backgrounds fail to load and crashes are possible.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-2ea44f?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Gals_Panic_II/GalsPanicII_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.0-2ea44f?style=flat-square" alt="Download 1.0.0"></a><br>
<sub>1.0.0 · Released with known issues</sub><br><br>
<a href="Gals_Panic_II/">Game guide</a> · <a href="Gals_Panic_II/#pocket-setup">Availability</a> · <a href="Gals_Panic_II/#play-controls">Control notes</a> · <a href="docs/assets/gals-panic-ii-flyer.webp">Artwork</a><br><a href="Gals_Panic_II/#preview-issues">Known issues</a>
</td>
</tr>
<tr>
<td align="center" valign="top" width="50%">
<a href="Gorf/"><img src="docs/assets/readme/gorf.jpg" alt="Gorf arcade marquee" width="480"></a><br>
<h3><a href="Gorf/">Gorf</a></h3>
<strong>Dave Nutting Associates / Midway · 1981</strong><br>
<em>Space shooter · Vertical</em><br>
<strong>1 selectable ROM set</strong><br><br>
Defend Earth across five space battles. Owner-tested on Pocket with synthesized speech restored.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="Gorf/Gorf_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.1.0-238636?style=flat-square" alt="Download Gorf 1.1.0"></a><br>
<sub>Build: 1.1.0 (B02) · Owner-tested with speech; multiplayer not independently verified</sub><br><br>
<a href="Gorf/">Game guide</a> · <a href="Gorf/#pocket-setup">Setup</a> · <a href="Gorf/#play-controls">Controls</a> · <a href="docs/assets/references/gorf/gorf-original-north-american-promotional-flyer-de6196c9.webp">Artwork</a>
</td>
<td align="center" valign="top" width="50%">
<a href="Great_1000_Miles_Rally_2/"><img src="docs/assets/readme/gtmr2.jpg" alt="Great 1000 Miles Rally 2 arcade marquee" width="480"></a><br>
<h3><a href="Great_1000_Miles_Rally_2/">Great 1000 Miles Rally 2</a></h3>
<strong>Kaneko · 1995</strong><br>
<em>Racing · Horizontal</em><br>
<strong>2 selectable ROM sets</strong><br><br>
Race classic sports cars along winding, timed courses in Kaneko's 1995 overhead racer. World and USA sets; owner-tested.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Great_1000_Miles_Rally_2/Great1000MilesRally2_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.1-238636?style=flat-square" alt="Download Great 1000 Miles Rally 2 1.0.1"></a><br>
<sub>Build: 1.0.1 (B01/P001) · Owner-tested; Dock/multiplayer not independently verified</sub><br><br>
<a href="Great_1000_Miles_Rally_2/">Game guide</a> · <a href="Great_1000_Miles_Rally_2/#pocket-setup">Setup</a> · <a href="Great_1000_Miles_Rally_2/#play-controls">Controls</a> · <a href="docs/assets/references/great_1000_miles_rally_2/great-1000-miles-rally-2-original-arcade-flyer-8feaf691.webp">Artwork</a>
</td>
</tr>
<tr>
<td align="center" valign="top" width="50%">
<a href="Irem_M62/"><img src="docs/assets/arcade/iremm62-kungfu.png" alt="Irem M62 — Kung-Fu Master fighting scene" width="480"></a><br>
<h3><a href="Irem_M62/">Irem M62</a></h3>
<strong>Irem · 1984–1986</strong><br>
<em>Arcade Multi · Horizontal and vertical</em><br>
<strong>15 selectable ROM sets</strong><br><br>
Eleven arcade classics plus four curated regional variants, including Kung-Fu Master / Spartan X, Kid Niki, Lode Runner I–IV and Spelunker I–II. Owner-tested on Pocket.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Irem_M62/IremM62_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.2-238636?style=flat-square" alt="Download Irem M62 1.0.2"></a><br>
<sub>Build: 1.0.2 (P014) · Owner-tested; multiplayer and Dock not independently verified</sub><br><br>
<a href="Irem_M62/">Game guide</a> · <a href="Irem_M62/#pocket-setup">Setup</a> · <a href="Irem_M62/#play-controls">Controls</a> · <a href="docs/assets/arcade/iremm62-kungfu.png">Artwork</a>
</td>
<td align="center" valign="top" width="50%">
<a href="IremM72/"><img src="docs/assets/arcade/irem_m72/marquee-color.jpg" alt="Irem M72 marquee" width="480"></a><br>
<h3><a href="IremM72/">Irem M72</a></h3>
<strong>Irem · 1987-1991</strong><br>
<em>Arcade Multi · Action</em><br>
<strong>49 sets</strong><br><br>
R-Type, R-Type II, Image Fight, Ninja Spirit, Hammerin' Harry and more of Irem M72, M81, M82, M84 and M85 in one Arcade Multi core. Owner-tested on Analogue Pocket.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/IremM72/IremM72_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.0-238636?style=flat-square" alt="Download Irem M72 1.0.0"></a><br>
<sub>1.0.0 · Owner-tested</sub><br><br>
<a href="IremM72/">Game guide</a> · <a href="IremM72/#pocket-setup">Setup</a> · <a href="IremM72/#play-controls">Controls</a> · <a href="IremM72/mra/README.md">MRAs</a> · <a href="docs/assets/arcade/irem_m72/marquee-color.jpg">Artwork</a>
</td>
</tr>
<tr>
<td align="center" valign="top" width="50%">
<a href="Krull/"><img src="docs/assets/readme/krull.jpg" alt="Krull original arcade marquee" width="480"></a><br>
<h3><a href="Krull/">Krull</a></h3>
<strong>Gottlieb · 1983</strong><br>
<em>Fantasy action · Vertical</em><br>
<strong>1 selectable ROM set</strong><br><br>
Enter Gottlieb's fantasy arcade adventure with four-direction combat. Hardware tested by BAZSET.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Krull/Krull_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.0-238636?style=flat-square" alt="Download Krull 1.0.0"></a><br>
<sub>Build: 1.0.0 (P020) · Owner-tested; Dock and multiplayer not independently verified</sub><br><br>
<a href="Krull/">Game guide</a> · <a href="Krull/#pocket-setup">Setup</a> · <a href="Krull/#play-controls">Controls</a> · <a href="https://flyers.arcade-museum.com/videogames/show/4452">Artwork</a>
</td>
<td align="center" valign="top" width="50%">
<a href="Kyugo_Arcade_Collection/"><img src="docs/assets/arcade/kyugo/marquee-color.png" alt="Kyugo Arcade Collection marquee" width="480"></a><br>
<h3><a href="Kyugo_Arcade_Collection/">Kyugo Arcade Collection</a></h3>
<strong>Kyugo / Orca · 1984–1987</strong><br>
<em>Arcade Multi · Mixed</em><br>
<strong>6 selectable games</strong><br><br>
Six original arcade titles in one owner-tested Pocket Arcade Multi core, featuring Airwolf, Flashgal, Gyrodine, Legend, Repulse and S.R.D. Mission.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Kyugo_Arcade_Collection/Kyugo_Arcade_Collection_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.1-238636?style=flat-square" alt="Download Kyugo Arcade Collection 1.0.1"></a><br>
<sub>1.0.1 (P001; artwork fix) · Owner-tested</sub><br><br>
<a href="Kyugo_Arcade_Collection/">Game guide</a> · <a href="Kyugo_Arcade_Collection/#pocket-setup">Setup</a> · <a href="Kyugo_Arcade_Collection/#play-controls">Controls</a> · <a href="Kyugo_Arcade_Collection/mra/README.md">MRAs</a> · <a href="docs/assets/arcade/kyugo/marquee-color.png">Artwork</a>
</td>
</tr>
<tr>
<td align="center" valign="top" width="50%">
<a href="Locked_n_Loaded/"><img src="docs/assets/readme/lockednloaded.png" alt="Locked 'n Loaded approved cropped marquee" width="480"></a><br>
<h3><a href="Locked_n_Loaded/">Locked 'n Loaded</a></h3>
<strong>Data East • 1994</strong><br>
<em>Arcade shooter • Horizontal</em><br>
<strong>Released | 1.0.0 (L002)</strong><br><br>
Two-player arcade shooting challenges on Dragon Gun-related hardware. Owner accepted L002 for release; four internal timing corners pass.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-238636?style=flat-square" alt="Released"><br>
<sub>1.0.0 · L002 · Internal timing closed</sub><br><br>
<a href="Locked_n_Loaded/Locked_n_Loaded_Pocket.zip">Download ZIP</a> | <a href="Locked_n_Loaded/BAZSET_Locked_n_Loaded_ROM_Builder.exe">ROM Builder</a> | <a href="Locked_n_Loaded/">Game guide</a> • <a href="Locked_n_Loaded/#pocket-setup">Installation</a> • <a href="Locked_n_Loaded/#play-controls">Control notes</a> • <a href="Locked_n_Loaded/#arcade-gallery">Artwork references</a>
</td>
<td align="center" valign="top" width="50%">
<a href="Mach_Breakers/"><img src="docs/assets/arcade/mach_breakers/marquee-color.jpg" alt="Mach Breakers marquee" width="480"></a><br>
<h3><a href="Mach_Breakers/">Mach Breakers</a></h3>
<strong>Namco · 1995</strong><br>
<em>Sports · Horizontal</em><br>
<strong>1 game</strong><br><br>
Seven superhuman athletes and a run of impossible events. Namco’s sequel to Numan Athletics, owner-tested on Analogue Pocket.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Mach_Breakers/MachBreakers_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.0-238636?style=flat-square" alt="Download Mach Breakers 1.0.0"></a><br>
<sub>1.0.0 (P001) · Owner-tested</sub><br><br>
<a href="Mach_Breakers/">Game guide</a> · <a href="Mach_Breakers/#pocket-setup">Setup</a> · <a href="Mach_Breakers/#play-controls">Controls</a> · <a href="Mach_Breakers/mra/README.md">MRAs</a> · <a href="docs/assets/arcade/mach_breakers/marquee-color.jpg">Artwork</a>
</td>
</tr>
<tr>
<td align="center" valign="top" width="50%">
<a href="Meikyu_Jima/"><img src="docs/assets/arcade/meikyu_jima/marquee-color.webp" alt="Meikyū Jima adapted Japanese-title marquee" width="480"></a><br>
<h3><a href="Meikyu_Jima/">Meikyū Jima</a></h3>
<strong>Irem · 1988</strong><br>
<em>Maze / puzzle · Horizontal</em><br>
<strong>1 selectable ROM set</strong><br><br>
Arrange icy blocks, dodge enemies and collect special bags. The original Japanese arcade edition, now owner-tested on Analogue Pocket.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Meikyu_Jima/MeikyuJima_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.0-238636?style=flat-square" alt="Download Meikyū Jima 1.0.0"></a><br>
<sub>Build: 1.0.0 (B01/P004) · Owner-tested P004; timing passed; Dock/alternate-player operation not independently verified</sub><br><br>
<a href="Meikyu_Jima/">Game guide</a> · <a href="Meikyu_Jima/#pocket-setup">Setup</a> · <a href="Meikyu_Jima/#play-controls">Controls</a> · <a href="Meikyu_Jima/#arcade-gallery">Artwork</a>
</td>
<td align="center" valign="top" width="50%">
<a href="Mr_Do/"><img src="docs/assets/arcade/mrdo-flyer.webp" alt="Mr. Do! — original striped Mr. Do! title" width="480"></a><br>
<h3><a href="Mr_Do/">Mr. Do!</a></h3>
<strong>Universal · 1982</strong><br>
<em>Maze / Digging · Vertical</em><br>
<strong>1 selectable ROM set</strong><br><br>
Dig tunnels, collect cherries, dodge monsters and use the power ball. Owner-tested P014 working perfectly.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Mr_Do/MrDo_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.0-238636?style=flat-square" alt="Download Mr. Do! 1.0.0"></a><br>
<sub>Build: 1.0.0 (P014) · Owner-tested; formal timing closure outstanding; Dock/multiplayer not independently verified</sub><br><br>
<a href="Mr_Do/">Game guide</a> · <a href="Mr_Do/#pocket-setup">Setup</a> · <a href="Mr_Do/#play-controls">Controls</a> · <a href="docs/assets/arcade/mrdo-flyer.webp">Artwork</a>
</td>
</tr>
<tr>
<td align="center" valign="top" width="50%">
<a href="Mug_Smashers/"><img src="docs/assets/readme/mugsmash.jpg" alt="Mug Smashers arcade marquee" width="480"></a><br>
<h3><a href="Mug_Smashers/">Mug Smashers</a></h3>
<strong>Electronic Devices · 1990</strong><br>
<em>Scrolling beat ’em up · Horizontal</em><br>
<strong>1 selectable ROM set</strong><br><br>
A colourful Italian street brawler with weapon pickups. Owner-tested Pocket release with corrected sound effects.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Mug_Smashers/MugSmashers_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.0-238636?style=flat-square" alt="Download Mug Smashers 1.0.0"></a><br>
<sub>Build: 1.0.0 (P012) · Owner-tested; multiplayer not independently verified</sub><br><br>
<a href="Mug_Smashers/">Game guide</a> · <a href="Mug_Smashers/#pocket-setup">Setup</a> · <a href="Mug_Smashers/#play-controls">Controls</a> · <a href="docs/assets/mug-smashers-title.webp">Artwork</a>
</td>
<td align="center" valign="top" width="50%">
<a href="Mysterious_Stones/"><img src="docs/assets/readme/mystston.jpg" alt="Mysterious Stones arcade marquee" width="480"></a><br>
<h3><a href="Mysterious_Stones/">Mysterious Stones</a></h3>
<strong>Technos Japan · 1984</strong><br>
<em>Action adventure · Portrait</em><br>
<strong>3 selectable ROM sets</strong><br><br>
Explore ancient temples in the original arcade adventure. Owner-tested P001 with three ROM revisions and mappable pause.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Mysterious_Stones/MysteriousStones_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.0-238636?style=flat-square" alt="Download Mysterious Stones 1.0.0"></a><br>
<sub>Build: 1.0.0 (P001) · Owner-tested; multiplayer and Dock not independently verified</sub><br><br>
<a href="Mysterious_Stones/">Game guide</a> · <a href="Mysterious_Stones/#pocket-setup">Setup</a> · <a href="Mysterious_Stones/#play-controls">Controls</a> · <a href="docs/assets/marquees/mystston.png">Artwork</a>
</td>
</tr>
<tr>
<td align="center" valign="top" width="50%">
<a href="NamcoSystem1/"><img src="docs/assets/arcade/namcosystem1/marquee-color.jpg" alt="Namco System 1 Multicore marquee" width="480"></a><br>
<h3><a href="NamcoSystem1/">Namco System 1 Multicore</a></h3>
<strong>Namco · 1986-1991</strong><br>
<em>Arcade Multi · Action</em><br>
<strong>51 sets</strong><br><br>
Rolling Thunder, Splatterhouse, Galaga '88, Pac-Mania, Dragon Spirit and more: Namco System 1 and System 86 in one Arcade Multi core. Owner-tested on Analogue Pocket.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/NamcoSystem1/NamcoSystem1_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.0-238636?style=flat-square" alt="Download Namco System 1 Multicore 1.0.0"></a><br>
<sub>1.0.0 · Owner-tested</sub><br><br>
<a href="NamcoSystem1/">Game guide</a> · <a href="NamcoSystem1/#pocket-setup">Setup</a> · <a href="NamcoSystem1/#play-controls">Controls</a> · <a href="NamcoSystem1/mra/README.md">MRAs</a> · <a href="docs/assets/arcade/namcosystem1/marquee-color.jpg">Artwork</a>
</td>
<td align="center" valign="top" width="50%">
<a href="Nintendo_8080/"><img src="docs/assets/arcade/nintendo8080-sheriff.png" alt="Nintendo 8080 Arcade Collection — Sheriff western artwork" width="480"></a><br>
<h3><a href="Nintendo_8080/">Nintendo 8080 Arcade Collection</a></h3>
<strong>Nintendo · 1979–1980</strong><br>
<em>Arcade Multi · Vertical</em><br>
<strong>6 selectable ROM sets</strong><br><br>
Five early Nintendo arcade classics plus Bandido in one selectable core. Owner-tested on Pocket.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Nintendo_8080/Nintendo8080_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.1-238636?style=flat-square" alt="Download Nintendo 8080 Arcade Collection 1.0.1"></a><br>
<sub>Build: 1.0.1 (P008) · Owner-tested; Dock and multiplayer not independently verified</sub><br><br>
<a href="Nintendo_8080/">Game guide</a> · <a href="Nintendo_8080/#pocket-setup">Setup</a> · <a href="Nintendo_8080/#play-controls">Controls</a> · <a href="docs/assets/arcade/nintendo8080-sheriff.png">Artwork</a>
</td>
</tr>
<tr>
<td align="center" valign="top" width="50%">
<a href="NintendoVS/"><img src="docs/assets/arcade/nintendovs/marquee-color.jpg" alt="Nintendo VS. System marquee" width="480"></a><br>
<h3><a href="NintendoVS/">Nintendo VS. System</a></h3>
<strong>Nintendo · 1984-1986</strong><br>
<em>Arcade Multi · Action</em><br>
<strong>28 sets</strong><br><br>
Vs. Super Mario Bros., Vs. Duck Hunt, Vs. Excitebike, Vs. Castlevania, Vs. Dr. Mario and more Nintendo VS. System arcade games in one Arcade Multi core. Owner-tested on Analogue Pocket.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/NintendoVS/NintendoVS_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.0-238636?style=flat-square" alt="Download Nintendo VS. System 1.0.0"></a><br>
<sub>1.0.0 · Owner-tested</sub><br><br>
<a href="NintendoVS/">Game guide</a> · <a href="NintendoVS/#pocket-setup">Setup</a> · <a href="NintendoVS/#play-controls">Controls</a> · <a href="NintendoVS/mra/README.md">MRAs</a> · <a href="docs/assets/arcade/nintendovs/marquee-color.jpg">Artwork</a>
</td>
<td align="center" valign="top" width="50%">
<a href="Pack_n_Bang_Bang/"><img src="docs/assets/readme/packbang.jpg" alt="Pack 'n Bang Bang arcade marquee" width="480"></a><br>
<h3><a href="Pack_n_Bang_Bang/">Pack 'n Bang Bang</a></h3>
<strong>Kaneko · 1994</strong><br>
<em>Action / puzzle · Vertical (original ROT90)</em><br>
<strong>1 selectable ROM set</strong><br><br>
A rare vertical arcade bomb-throwing adventure.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Pack_n_Bang_Bang/PackNBangBang_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.1-238636?style=flat-square" alt="Download Pack 'n Bang Bang 1.0.1"></a><br>
<sub>Build: B02 (1.0.1) · Original arcade supports 2; Pocket not verified</sub><br><br>
<a href="Pack_n_Bang_Bang/">Game guide</a> · <a href="Pack_n_Bang_Bang/#pocket-setup">Setup</a> · <a href="Pack_n_Bang_Bang/#play-controls">Controls</a> · <a href="docs/assets/references/pack_n_bang_bang/original-pack-n-bang-bang-arcade-flyer-9f426238.webp">Artwork</a><br><a href="https://www.patreon.com/bazset/posts/packn-bang-bang-177688956">Gameplay / release post</a>
</td>
</tr>
<tr>
<td align="center" valign="top" width="50%">
<a href="Puckman_Multi/"><img src="docs/assets/arcade/puckman_multi/marquee-color.jpg" alt="Puckman Multi marquee" width="480"></a><br>
<h3><a href="Puckman_Multi/">Puckman Multi</a></h3>
<strong>Namco / Midway and others · 1980</strong><br>
<em>Maze chase · Per game</em><br>
<strong>159 selectable ROM sets</strong><br><br>
Pac-Man, Ms. Pac-Man and many more: 159 games, hacks and bootlegs on Pac-Man hardware in one multicore.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Puckman_Multi/Puckman_Multi_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.1.1-238636?style=flat-square" alt="Download Puckman Multi 1.1.1"></a><br>
<sub>1.1.1 · Owner-tested</sub><br><br>
<a href="Puckman_Multi/">Game guide</a> · <a href="Puckman_Multi/#pocket-setup">Setup</a> · <a href="Puckman_Multi/#play-controls">Controls</a> · <a href="Puckman_Multi/mra/README.md">MRAs</a> · <a href="docs/assets/arcade/puckman_multi/marquee-color.jpg">Artwork</a>
</td>
<td align="center" valign="top" width="50%">
<a href="Qix/"><img src="docs/assets/arcade/qix/marquee-color.jpg" alt="Qix marquee" width="480"></a><br>
<h3><a href="Qix/">Qix</a></h3>
<strong>Taito · 1981</strong><br>
<em>Territory puzzle · Vertical</em><br>
<strong>1 game</strong><br><br>
The original Taito territory puzzle, owner-tested on Analogue Pocket. Draw boundaries to claim the screen while evading Qix and Sparx.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Qix/Qix_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.0-238636?style=flat-square" alt="Download Qix 1.0.0"></a><br>
<sub>1.0.0 (P015) · Owner-tested</sub><br><br>
<a href="Qix/">Game guide</a> · <a href="Qix/#pocket-setup">Setup</a> · <a href="Qix/#play-controls">Controls</a> · <a href="Qix/mra/README.md">MRAs</a> · <a href="docs/assets/arcade/qix/marquee-color.jpg">Artwork</a>
</td>
</tr>
<tr>
<td align="center" valign="top" width="50%">
<a href="Sega_System_1_2/"><img src="docs/assets/readme/segasys12.jpg" alt="Sega System 1 / System 2 arcade marquee" width="480"></a><br>
<h3><a href="Sega_System_1_2/">Sega System 1 / System 2</a></h3>
<strong>Sega · 1983–1987</strong><br>
<em>Arcade Multi · Varies by title</em><br>
<strong>59 selectable ROM sets</strong><br><br>
Wonder Boy, Monster Land, Flicky, Choplifter and more in a shared Arcade Multi core. Public beta with 59 selectable profiles; owner smoke test passed, full catalogue gameplay not verified.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Sega_System_1_2/SegaSystem12_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.1-238636?style=flat-square" alt="Download Sega System 1 / System 2 1.0.1"></a><br>
<sub>Build: 1.0.1 (P001) · Owner smoke test passed; full catalogue and multiplayer unverified</sub><br><br>
<a href="Sega_System_1_2/">Game guide</a> · <a href="Sega_System_1_2/#pocket-setup">Setup</a> · <a href="Sega_System_1_2/#play-controls">Controls</a> · <a href="docs/assets/sega-system12/wbml-flyer.jpg">Artwork</a>
</td>
<td align="center" valign="top" width="50%">
<a href="Sega_System_16/"><img src="docs/assets/arcade/sega_system_16/marquee-color.jpg" alt="Sega System 16 marquee" width="480"></a><br>
<h3><a href="Sega_System_16/">Sega System 16</a></h3>
<strong>Sega · 1985</strong><br>
<em>Arcade Multi · Action</em><br>
<strong>174 sets</strong><br><br>
Golden Axe, Altered Beast, Shinobi, Tetris and more of Sega System 16A and 16B in one Arcade Multi core. Owner-tested on Analogue Pocket.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Sega_System_16/SegaSystem16_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.0-238636?style=flat-square" alt="Download Sega System 16 1.0.0"></a><br>
<sub>1.0.0 · Owner-tested</sub><br><br>
<a href="Sega_System_16/">Game guide</a> · <a href="Sega_System_16/#pocket-setup">Setup</a> · <a href="Sega_System_16/#play-controls">Controls</a> · <a href="Sega_System_16/mra/README.md">MRAs</a> · <a href="docs/assets/arcade/sega_system_16/marquee-color.jpg">Artwork</a>
</td>
</tr>
<tr>
<td align="center" valign="top" width="50%">
<a href="Sega_System_E/"><img src="docs/assets/arcade/segasysteme-opa.png" alt="Sega System E Arcade Multi — Opa-Opa over the hills" width="480"></a><br>
<h3><a href="Sega_System_E/">Sega System E Arcade Multi</a></h3>
<strong>Sega · 1985–1988</strong><br>
<em>Arcade Multi · Horizontal and vertical</em><br>
<strong>9 selectable ROM sets</strong><br><br>
Includes Fantasy Zone II, Hang-On Jr., Opa Opa, Tetris, Transformer and its Japanese counterpart Astro Flash. Owner-tested on Pocket.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Sega_System_E/Sega_System_E_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.1-238636?style=flat-square" alt="Download Sega System E Arcade Multi 1.0.1"></a><br>
<sub>Build: 1.0.1 (P003) · Owner-tested; multiplayer and Dock not independently verified</sub><br><br>
<a href="Sega_System_E/">Game guide</a> · <a href="Sega_System_E/#pocket-setup">Setup</a> · <a href="Sega_System_E/#play-controls">Controls</a> · <a href="docs/assets/arcade/segasysteme-opa.png">Artwork</a>
</td>
<td align="center" valign="top" width="50%">
<a href="Seicross/"><img src="docs/assets/marquees/seicross-color.webp" alt="Seicross arcade artwork" width="480"></a><br>
<h3><a href="Seicross/">Seicross Arcade Multi</a></h3>
<strong>Nichibutsu / Alice · 1981–1984</strong><br>
<em>Arcade Multi · Horizontal and vertical</em><br>
<strong>5 selectable ROM sets</strong><br><br>
Three arcade game families: Seicross (including alternate title Sector Zone), Frisky Tom and Radical Radial (including its Japanese set). Owner-tested on Pocket.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Seicross/Seicross_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.2-238636?style=flat-square" alt="Download Seicross Arcade Multi 1.0.2"></a><br>
<sub>Build: 1.0.2 (P001) · Five selectable sets including Sector Zone and Radical Radial (Japan); owner-tested; multiplayer and Dock not independently verified</sub><br><br>
<a href="Seicross/">Game guide</a> · <a href="Seicross/#pocket-setup">Setup</a> · <a href="Seicross/#play-controls">Controls</a> · <a href="docs/assets/marquees/seicross-color.webp">Artwork</a>
</td>
</tr>
<tr>
<td align="center" valign="top" width="50%">
<a href="Seta_68K/"><img src="docs/assets/readme/seta-68k-collection-marquee.jpg" alt="Seta 68K collection marquee adapted from original Dragon Unit/Castle of Dragon artwork" width="480"></a><br>
<h3><a href="Seta_68K/">Seta 68K Arcade Collection</a></h3>
<strong>Seta hardware and partners · 1989–1995</strong><br>
<em>Arcade Multi · Mixed horizontal/vertical targets</em><br>
<strong>27 supported game profiles</strong><br><br>
27 candidate arcade game profiles for Analogue Pocket, from Dragon Unit to Gundhara. Timing-closed, owner-tested build.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-238636?style=flat-square" alt="Released"><br>
<sub>1.0.1 (P069R; artwork fix) · Owner-tested Pocket; Dock not separately verified</sub><br><br>
<a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Seta_68K/Seta_68K_Arcade_Collection_Pocket.zip">Download ZIP</a> ? <a href="Seta_68K/">Game guide</a> · <a href="Seta_68K/#pocket-setup">Installation</a> · <a href="Seta_68K/#play-controls">Control notes</a> · <a href="https://images.launchbox-app.com/4ba42157-60d0-475d-97c0-94667f77a940.jpg">Artwork</a><br><a href="Seta_68K/#supported-games">Game list</a>
</td>
<td align="center" valign="top" width="50%">
<a href="Solomons_Key/"><img src="docs/assets/readme/solomon.jpg" alt="Solomon's Key arcade marquee" width="480"></a><br>
<h3><a href="Solomons_Key/">Solomon's Key</a></h3>
<strong>Tecmo · 1986</strong><br>
<em>Action puzzle platformer · Horizontal</em><br>
<strong>1 selectable ROM set</strong><br><br>
Create and destroy blocks, collect the key, and reach the exit. Owner-tested P002; formal timing closure outstanding.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Solomons_Key/SolomonsKey_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.0-238636?style=flat-square" alt="Download Solomon's Key 1.0.0"></a><br>
<sub>Build: 1.0.0 (P002) · Owner-tested; timing unqualified; multiplayer not independently verified</sub><br><br>
<a href="Solomons_Key/">Game guide</a> · <a href="Solomons_Key/#pocket-setup">Setup</a> · <a href="Solomons_Key/#play-controls">Controls</a> · <a href="docs/assets/references/solomons_key/solomon-s-key-original-arcade-flyer-6808b2fc.webp">Artwork</a>
</td>
</tr>
<tr>
<td align="center" valign="top" width="50%">
<a href="Space_Gun/"><img src="docs/assets/readme/spacegun.jpg" alt="Space Gun arcade marquee" width="480"></a><br>
<h3><a href="Space_Gun/">Space Gun</a></h3>
<strong>Taito · 1990</strong><br>
<em>Arcade shooter · Horizontal</em><br>
<strong>1 game</strong><br><br>
Rescue hostages in an alien-infested spaceship. Taito’s first-person horror shooter, owner-tested on Analogue Pocket.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Space_Gun/SpaceGun_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.0-238636?style=flat-square" alt="Download Space Gun 1.0.0"></a><br>
<sub>1.0.0 (P077) · Owner-tested</sub><br><br>
<a href="Space_Gun/">Game guide</a> · <a href="Space_Gun/#pocket-setup">Setup</a> · <a href="Space_Gun/#play-controls">Controls</a> · <a href="Space_Gun/mra/README.md">MRAs</a> · <a href="docs/assets/references/space_gun/space-gun-original-north-american-flyer-fecc27e0.webp">Artwork</a>
</td>
<td align="center" valign="top" width="50%">
<a href="Sunsoft_Arcade_Collection/"><img src="docs/assets/arcade/sunsoft-markham.png" alt="Sunsoft Arcade Collection — Markham aircraft" width="480"></a><br>
<h3><a href="Sunsoft_Arcade_Collection/">Sunsoft Arcade Collection</a></h3>
<strong>Sun Electronics · 1983–1985</strong><br>
<em>Arcade Multi · Horizontal 240 x 224</em><br>
<strong>7 selectable ROM sets</strong><br><br>
Seven Sun Electronics arcade titles: Ikki, Markham, Strength &amp; Skill, BanBam, Farmers Rebellion, The Guiness and Pettan Pyuu. Owner-tested on Pocket.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Sunsoft_Arcade_Collection/SunsoftArcadeCollection_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.1-238636?style=flat-square" alt="Download Sunsoft Arcade Collection 1.0.1"></a><br>
<sub>Build: 1.0.1 (P004) · Owner-tested; seven titles; Pettan Pyuu HLE provisional; Dock/multiplayer not independently verified</sub><br><br>
<a href="Sunsoft_Arcade_Collection/">Game guide</a> · <a href="Sunsoft_Arcade_Collection/#pocket-setup">Setup</a> · <a href="Sunsoft_Arcade_Collection/#play-controls">Controls</a> · <a href="docs/assets/arcade/sunsoft-markham.png">Artwork</a>
</td>
</tr>
<tr>
<td align="center" valign="top" width="50%">
<a href="Taito_F2/"><img src="docs/assets/arcade/taito-f2/marquee-20261212.webp" alt="Taito F2 Arcade Collection marquee" width="480"></a><br>
<h3><a href="Taito_F2/">Taito F2 Arcade Collection</a></h3>
<strong>Taito · 1988–1993</strong><br>
<em>Arcade Multi · Horizontal and vertical</em><br>
<strong>42 selectable ROM sets</strong><br><br>
42 selectable arcade sets in one Pocket core: Don Doko Don, Liquid Kids, Metal Black, Growl, Final Blow, Cameltry and more. Owner-tested P101 is now released.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Taito_F2/Taito_F2_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.1-238636?style=flat-square" alt="Download Taito F2 Arcade Collection 1.0.1"></a><br>
<sub>Build: 1.0.1 (P101) · Owner-tested P101; timing and fitted sprite audit passed; Dock/multiplayer not separately verified</sub><br><br>
<a href="Taito_F2/">Game guide</a> · <a href="Taito_F2/#pocket-setup">Setup</a> · <a href="Taito_F2/#play-controls">Controls</a> · <a href="docs/assets/arcade/taito-f2/marquee-20261212.webp">Artwork</a><br><a href="Taito_F2/#game-and-mame-rom-catalogue">All games &amp; ROM names</a>
</td>
<td align="center" valign="top" width="50%">
<a href="Taito_L_System/"><img src="docs/assets/arcade/taitol-bazset.webp" alt="Taito L System — Raimais racing craft and mechanical insect" width="480"></a><br>
<h3><a href="Taito_L_System/">Taito L System</a></h3>
<strong>Taito · 1988–1993</strong><br>
<em>Arcade Multi · Horizontal and vertical</em><br>
<strong>35 selectable ROM sets</strong><br><br>
13 arcade game families and 35 selectable variants, including Plotting, Puzznic, Kuri Kinton and Fighting Hawk. Owner-tested on Pocket.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Taito_L_System/Taito_L_System_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.0-238636?style=flat-square" alt="Download Taito L System 1.0.0"></a><br>
<sub>Build: 1.0.0 (P005) · Owner-tested; formal timing closure outstanding; Dock/multiplayer not independently verified</sub><br><br>
<a href="Taito_L_System/">Game guide</a> · <a href="Taito_L_System/#pocket-setup">Setup</a> · <a href="Taito_L_System/#play-controls">Controls</a> · <a href="docs/assets/arcade/taitol-bazset.webp">Artwork</a>
</td>
</tr>
<tr>
<td align="center" valign="top" width="50%">
<a href="Technos6809/"><img src="docs/assets/arcade/technos6809/marquee-color.jpg" alt="Technos 6809 marquee" width="480"></a><br>
<h3><a href="Technos6809/">Technos 6809</a></h3>
<strong>Technos Japan · 1986-1993</strong><br>
<em>Arcade Multi · Action</em><br>
<strong>36 sets</strong><br><br>
Double Dragon, Double Dragon II, China Gate, Xain'd Sleena, Battle Lane and more in one Arcade Multi core. Owner-tested on Analogue Pocket.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Technos6809/Technos6809_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.0-238636?style=flat-square" alt="Download Technos 6809 1.0.0"></a><br>
<sub>1.0.0 · Owner-tested</sub><br><br>
<a href="Technos6809/">Game guide</a> · <a href="Technos6809/#pocket-setup">Setup</a> · <a href="Technos6809/#play-controls">Controls</a> · <a href="Technos6809/mra/README.md">MRAs</a> · <a href="docs/assets/arcade/technos6809/marquee-color.jpg">Artwork</a>
</td>
<td align="center" valign="top" width="50%">
<a href="The_Berlin_Wall/"><img src="docs/assets/readme/berlwall.jpg" alt="The Berlin Wall arcade marquee" width="480"></a><br>
<h3><a href="The_Berlin_Wall/">The Berlin Wall</a></h3>
<strong>Kaneko · 1991</strong><br>
<em>Arcade platformer · Horizontal</em><br>
<strong>1 selectable ROM set</strong><br><br>
Trap monsters, break blocks and collect fruit in Kaneko’s platform puzzle. Owner-tested Pocket release; crash and sprite snapshot corrections.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="The_Berlin_Wall/BerlinWall_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.0-238636?style=flat-square" alt="Download The Berlin Wall 1.0.0"></a><br>
<sub>Build: 1.0.0 (B01/P013) · Owner-tested; multiplayer not independently verified</sub><br><br>
<a href="The_Berlin_Wall/">Game guide</a> · <a href="The_Berlin_Wall/#pocket-setup">Setup</a> · <a href="The_Berlin_Wall/#play-controls">Controls</a> · <a href="docs/assets/references/the_berlin_wall/the-berlin-wall-original-promotional-flyer-a1019062.webp">Artwork</a>
</td>
</tr>
<tr>
<td align="center" valign="top" width="50%">
<a href="The_Outfoxies/"><img src="docs/assets/arcade/the_outfoxies/marquee-color.jpg" alt="The Outfoxies marquee" width="480"></a><br>
<h3><a href="The_Outfoxies/">The Outfoxies</a></h3>
<strong>Namco · 1994</strong><br>
<em>Arena fighter · Horizontal</em><br>
<strong>1 game</strong><br><br>
Two assassins, one arena, any weapon you can grab. Namco’s 1994 arena fighter with zooming stages, owner-tested on Analogue Pocket.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/The_Outfoxies/Outfoxies_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.0-238636?style=flat-square" alt="Download The Outfoxies 1.0.0"></a><br>
<sub>1.0.0 (P001) · Owner-tested</sub><br><br>
<a href="The_Outfoxies/">Game guide</a> · <a href="The_Outfoxies/#pocket-setup">Setup</a> · <a href="The_Outfoxies/#play-controls">Controls</a> · <a href="The_Outfoxies/mra/README.md">MRAs</a> · <a href="docs/assets/arcade/the_outfoxies/marquee-color.jpg">Artwork</a>
</td>
<td align="center" valign="top" width="50%">
<a href="Toaplan68K/"><img src="docs/assets/arcade/toaplan68k/marquee-color.jpg" alt="Toaplan 68k Multicore marquee" width="480"></a><br>
<h3><a href="Toaplan68K/">Toaplan 68k Multicore</a></h3>
<strong>Toaplan and licensees</strong><br>
<em>Arcade Multi · Shooters and action</em><br>
<strong>74 sets</strong><br><br>
Truxton, Zero Wing, Out Zone, Hellfire, Fire Shark, Twin Cobra, Snow Bros. and more Toaplan 68000-era hardware in one Arcade Multi core. Owner-tested on Analogue Pocket.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Toaplan68K/Toaplan68K_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.0-238636?style=flat-square" alt="Download Toaplan 68k Multicore 1.0.0"></a><br>
<sub>1.0.0 · Owner-tested</sub><br><br>
<a href="Toaplan68K/">Game guide</a> · <a href="Toaplan68K/#pocket-setup">Setup</a> · <a href="Toaplan68K/#play-controls">Controls</a> · <a href="Toaplan68K/mra/README.md">MRAs</a> · <a href="docs/assets/arcade/toaplan68k/marquee-color.jpg">Artwork</a>
</td>
</tr>
<tr>
<td align="center" valign="top" width="50%">
<a href="Toki/"><img src="docs/assets/readme/toki.jpg" alt="Toki arcade marquee" width="480"></a><br>
<h3><a href="Toki/">Toki</a></h3>
<strong>TAD Corporation · 1989</strong><br>
<em>Action platformer · Horizontal</em><br>
<strong>2 selectable ROM sets</strong><br><br>
Toki (World) and JuJu Densetsu (Japan), with owner-play-tested arcade accuracy, authentic slowdown and optional Cutting Room Floor extras.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Toki/Toki_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-0.24.4-238636?style=flat-square" alt="Download Toki 0.24.4"></a><br>
<sub>Build: P024 (0.24.4) · Owner-tested baseline; multiplayer not qualified</sub><br><br>
<a href="Toki/">Game guide</a> · <a href="Toki/#pocket-setup">Setup</a> · <a href="Toki/#play-controls">Controls</a> · <a href="docs/assets/toki-japanese-flyer.webp">Artwork</a>
</td>
<td align="center" valign="top" width="50%">
<a href="Turtle_Ship/"><img src="docs/assets/readme/turtship.jpg" alt="Turtle Ship arcade marquee" width="480"></a><br>
<h3><a href="Turtle_Ship/">Turtle Ship</a></h3>
<strong>Philko · 1988</strong><br>
<em>Shoot ’em up · Horizontal</em><br>
<strong>5 selectable ROM sets</strong><br><br>
A mythical warship takes to the skies in Philko's horizontal shooter. Five selectable regional sets of Turtle Ship.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Turtle_Ship/TurtleShip_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-B01-238636?style=flat-square" alt="Download Turtle Ship B01"></a><br>
<sub>Build: B01 · Multiplayer not independently verified on Pocket</sub><br><br>
<a href="Turtle_Ship/">Game guide</a> · <a href="Turtle_Ship/#pocket-setup">Setup</a> · <a href="Turtle_Ship/#play-controls">Controls</a> · <a href="docs/assets/references/turtle_ship/arcade-gameplay-reference-f64c9919.webp">Artwork</a><br><a href="https://www.patreon.com/bazset/posts/turtle-ship-1988-177458428">Gameplay / release post</a>
</td>
</tr>
<tr>
<td align="center" valign="top" width="50%">
<a href="Mr_Do_Castle_Family/"><img src="docs/assets/readme/docastlefamily.jpg" alt="Universal Do! Castle Family arcade marquee" width="480"></a><br>
<h3><a href="Mr_Do_Castle_Family/">Universal Do! Castle Family</a></h3>
<strong>Universal · 1983–1987</strong><br>
<em>Arcade Multi · Per-title portrait/landscape</em><br>
<strong>9 selectable ROM sets</strong><br><br>
Nine selectable arcade sets in one Arcade Multi core. Owner-tested B01/P005; switch games and pause without manually leaving the core.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Mr_Do_Castle_Family/DoCastleFamily_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.0-238636?style=flat-square" alt="Download Universal Do! Castle Family 1.0.0"></a><br>
<sub>Build: 1.0.0 (B01/P005) · Owner-tested; multiplayer and Dock not independently verified</sub><br><br>
<a href="Mr_Do_Castle_Family/">Game guide</a> · <a href="Mr_Do_Castle_Family/#pocket-setup">Setup</a> · <a href="Mr_Do_Castle_Family/#play-controls">Controls</a> · <a href="docs/assets/marquees/docastlefamily.png">Artwork</a>
</td>
<td align="center" valign="top" width="50%">
<a href="UPL_Arcade_Collection/"><img src="docs/assets/arcade/upl-arcade-collection-final.webp" alt="UPL Arcade Collection marquee" width="480"></a><br>
<h3><a href="UPL_Arcade_Collection/">UPL Arcade Collection</a></h3>
<strong>UPL · 1987–1989</strong><br>
<em>Arcade Multi · Horizontal and vertical</em><br>
<strong>16 selectable ROM sets</strong><br><br>
Five UPL arcade classics, from Ninja-Kid II to Atomic Robo-Kid and Omega Fighter, together in one owner-tested Analogue Pocket Arcade Multi core with 16 selectable sets.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/UPL_Arcade_Collection/UPL_Arcade_Collection_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.0-238636?style=flat-square" alt="Download UPL Arcade Collection 1.0.0"></a><br>
<sub>Build: 1.0.0 (P010) · Owner-tested; 16-set ROM loading and simulation passed; timing passed; Dock not separately verified</sub><br><br>
<a href="UPL_Arcade_Collection/">Game guide</a> · <a href="UPL_Arcade_Collection/#pocket-setup">Setup</a> · <a href="UPL_Arcade_Collection/#play-controls">Controls</a> · <a href="docs/assets/arcade/upl-arcade-collection-final.webp">Artwork</a>
</td>
</tr>
<tr>
<td align="center" valign="top" width="50%">
<a href="Wizard_of_Wor/"><img src="docs/assets/readme/wizardofwor.webp" alt="Wizard of Wor original marquee" width="480"></a><br>
<h3><a href="Wizard_of_Wor/">Wizard of Wor</a></h3>
<strong>Midway · 1980</strong><br>
<em>Maze shooter · Horizontal</em><br>
<strong>1 selectable ROM set</strong><br><br>
Battle the dungeon creatures in Midway's maze shooter. Standalone owner-tested Astrocade core with corrected start and fire controls.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Wizard_of_Wor/WizardOfWor_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-1.0.0-238636?style=flat-square" alt="Download Wizard of Wor 1.0.0"></a><br>
<sub>Build: 1.0.0 (P017) · Owner-tested; timing passed; Dock and multiplayer not independently verified</sub><br><br>
<a href="Wizard_of_Wor/">Game guide</a> · <a href="Wizard_of_Wor/#pocket-setup">Setup</a> · <a href="Wizard_of_Wor/#play-controls">Controls</a> · <a href="docs/assets/readme/wizardofwor.webp">Artwork</a><br><a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Wizard_of_Wor/BAZSET_Wizard_of_Wor_ROM_Builder.exe">ROM Builder</a>
</td>
<td align="center" valign="top" width="50%"><a href="Zero_Team_USA/"><img src="docs/assets/readme/zeroteamusa.webp" alt="Zero Team USA title artwork" width="480"></a><br>
<h3><a href="Zero_Team_USA/">Zero Team USA</a></h3>
<strong>Seibu Kaihatsu · 1993</strong><br><em>Beat 'em up · Horizontal</em><br><strong>1 selectable ROM set</strong><br><br>
A team-based arcade brawler.<br><br>
<img src="https://img.shields.io/badge/STATUS-RELEASED-22863a?style=flat-square" alt="Released"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Zero_Team_USA/ZeroTeamUSA_Pocket.zip"><img src="https://img.shields.io/badge/DOWNLOAD-0.1.0-238636?style=flat-square" alt="Download Zero Team USA"></a><br>
<sub>Build: 0.1.0 (P011ZA) · Owner-tested on Pocket</sub><br><br>
<a href="Zero_Team_USA/">Game guide</a> · <a href="Zero_Team_USA/#pocket-setup">Setup</a> · <a href="Zero_Team_USA/#play-controls">Controls</a> · <a href="docs/assets/readme/zeroteamusa.webp">Artwork</a></td>
</tr>
</table>

## 🧪 Development lab

Follow the projects in development. Historical previews may have known issues; source previews are not installable releases.

<table>
<tr>
<td align="center" valign="top" width="50%">
<a href="Primal_Rage_II/"><img src="docs/assets/readme/primalrage2.jpg" alt="Primal Rage II experimental marquee" width="480"></a><br>
<h3><a href="Primal_Rage_II/">Primal Rage II</a></h3>
<strong>Atari Games · 1996</strong><br>
<em>Fighting · Horizontal</em><br>
<strong>1 ROM set in experimental preview</strong><br><br>
In development. Boots and plays on Pocket, with animation, sound and graphics faults. Needs your own ZIPs and disk image.<br><br>
<img src="https://img.shields.io/badge/STATUS-IN%20DEVELOPMENT-b7791f?style=flat-square" alt="In development"> <a href="https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Primal_Rage_II/PrimalRageII_Pocket.zip"><img src="https://img.shields.io/badge/PREVIEW-0.83.0--experimental-b7791f?style=flat-square" alt="Download experimental preview 0.83.0-experimental"></a><br>
<sub>P083 (0.83.0-experimental) · Not fully qualified</sub><br><br>
<a href="Primal_Rage_II/">Game guide</a> · <a href="Primal_Rage_II/#pocket-setup">Availability</a> · <a href="Primal_Rage_II/#play-controls">Control notes</a> · <a href="docs/assets/readme/primalrage2.jpg">Artwork</a>
</td>
<td width="50%"></td>
</tr>
</table>

*Game and artwork images are historical references or identified adapted collection artwork, not claims of captures from the Pocket cores. Individual game pages provide attribution.*

---

## 🎛️ Analogizer support

Twelve cores in this collection are prepared for the [Analogizer](https://github.com/RndMnkIII/Analogizer/wiki) adapter on the Pocket's cartridge port for analog video (RGBS, RGsB, YPbPr, Y/C and scandoubler modes) and original SNAC controllers (including N64 pads). The game logic of every core is unchanged. Eleven of them have a community build that meets timing in GitHub Actions.

| Core | Analogizer support |
|---|---|
| [Blood Warrior](Blood_Warrior/) | Source integration; CI build meets timing (fitter seed 2) |
| [B.Rap Boys](B_Rap_Boys/) | Source integration; **does not fit** in the device with the Analogizer layer |
| [Chack'n Pop](Chack_n_Pop/) | Source integration; CI build meets timing |
| [Pack 'n Bang Bang](Pack_n_Bang_Bang/) | Source integration, provisional sync; CI build meets timing |
| [Toki](Toki/) | Source integration (development preview); CI build meets timing |
| [Irem M62](Irem_M62/) | Generated at build time; CI build meets timing |
| [Sega System E](Sega_System_E/) | Generated at build time; CI build meets timing |
| [Mysterious Stones](Mysterious_Stones/) | Generated at build time; CI build meets timing |
| [Nintendo 8080](Nintendo_8080/) | Generated at build time; CI build meets timing |
| [Sunsoft Arcade Collection](Sunsoft_Arcade_Collection/) | Generated at build time; CI build meets timing (fitter seed 2) |
| [Gorf](Gorf/) | Generated at build time; CI build meets timing |
| [Wizard of Wor](Wizard_of_Wor/) | Generated at build time; CI build meets timing |

**Status:** community builds are compiled in GitHub Actions (Quartus Prime Lite 17.0.2) on top of the published ZIPs and published as a pre-release, [analogizer-latest](https://github.com/RndMnkIII/OpenFPGA_BAZSET/releases/tag/analogizer-latest). None has been tested on hardware, and the ZIPs in this repository are still the previous builds. Taito L System, UPL Arcade Collection and Mr. Do! Castle Family do not fit in the device with the Analogizer layer, and Krull does not meet timing even without it, so they have no build. [Dragon Gun](Dragon_Gun/) and [Locked 'n Loaded](Locked_n_Loaded/) were reviewed and are not built either: they are too close to the size of the device. [Turtle Ship](Turtle_Ship/) and [Capcom CPS III](CPS3/) are not included; the other cores are not covered yet. Details and how it is built: [docs/ANALOGIZER_CI.md](docs/ANALOGIZER_CI.md).

Read [Analogizer.md](Analogizer.md) for per-core details, the `analogizer.bin` setup, the list of changed files and how to change core code. See also the [Analogizer wiki](https://github.com/RndMnkIII/Analogizer/wiki), its [supported cores and configuration page](https://github.com/RndMnkIII/Analogizer/wiki/Supported-Cores-and-How-to-Configure-Them) and follow its author, RndMnkIII, on [X](https://x.com/RndMnkIII).

---

## 📥 Getting started

[Read the illustrated ROM Builder tutorial](docs/ROM_BUILDER_GUIDE.md) for the full walkthrough, game-by-game filenames and troubleshooting.

- Choose a game and read its current release status.
- Download its core ZIP when available.
- Follow the game-specific SD card installation and ROM Builder instructions.
- Supply your own lawful arcade ROMs. No game ROMs are distributed here.

Work-in-progress or experimental previews are clearly identified; do not treat them as fully qualified releases.

## 💬 Join the community

**[Watch BAZSET Sundays on Patreon](https://www.patreon.com/collection/2550315?view=expanded)** — Catch up on the week’s FPGA builds, tests and arcade releases.

<a href="https://discord.gg/epjZXhukK"><img src="docs/assets/slop-goblin.svg" alt="Join Slop Goblins on Discord" width="64"></a>

**Come hang out with me!** If you enjoy these cores, want to talk arcade games, or are curious about what I'm working on next, these are the best places to find me.

| [Patreon — Chat & Quips](https://www.patreon.com/c/bazset) | [Slop Goblins Discord](https://discord.gg/epjZXhukK) |
| :--- | :--- |
| Follow my Patreon to interact with me, see quick Quips, sneak peeks and behind-the-scenes updates on upcoming cores. | Join the Slop Goblins Discord — this is where I like to lurk! Come chat about FPGA development, classic arcade games and whatever we're working on. |

[![Patreon](https://img.shields.io/badge/CHAT%20%26%20QUIPS-Patreon-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/c/bazset) [![Discord](https://img.shields.io/badge/JOIN-Slop_Goblins-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/epjZXhukK)

[Follow @bazset_ on X](https://x.com/bazset_) for release announcements.

---

## ⚙️ Developer information

Established core folders contain FPGA source, project configuration, required dependencies and build instructions. Work-in-progress folders may contain a partial source preview only. No game ROMs are distributed here. Validated core packages may include compiled bitstreams. Users must supply their own lawful game ROMs.

Release maintainers: follow the [BAZSET openFPGA release and library submission rules](AGENTS.md) before packaging or submitting a core, including the [documentation standard](AGENTS.md#4-arcade-collection-documentation-standard).

Individual upstream licenses and notices apply to their respective components. See each core's documentation.

Changes that add Analogizer support are recorded file by file, with dates, in [Analogizer.md](Analogizer.md), which also describes how to change core code, update the source hash manifests and validate a package.

[![Browse files and source](https://img.shields.io/badge/BROWSE-Repository_files-395f9f?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/tree/main)

---

<div align="center">

## Follow BAZSET

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="docs/assets/bazset-logo-transparent.png" alt="BAZSET" width="88"></a>

Follow me on Patreon for conversations, Quips and sneak peeks at upcoming projects. You can also find me lurking in the Slop Goblins Discord. Come say hi!

[![Patreon](https://img.shields.io/badge/CHAT%20%26%20QUIPS-Patreon-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/c/bazset) [![Discord](https://img.shields.io/badge/JOIN-Slop_Goblins-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/epjZXhukK) [![X](https://img.shields.io/badge/FOLLOW-%40bazset__-181818?style=for-the-badge&logo=x&logoColor=white)](https://x.com/bazset_)

**Happy Gaming!**

</div>


