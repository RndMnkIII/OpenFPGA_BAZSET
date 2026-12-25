<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET"></a> &nbsp; **OPENFPGA COLLECTION**

<img src="../docs/assets/readme/galaxian-hardware-marquee.webp" width="800" alt="Galaxian Hardware marquee">

# Galaxian Hardware — Analogue Pocket

**Namco and related hardware · 1979 onward · 23 selectable sets**

![Status](https://img.shields.io/badge/STATUS-RELEASED-16a34a?style=for-the-badge) ![Version](https://img.shields.io/badge/VERSION-1.0.1-395f9f?style=for-the-badge) ![Games](https://img.shields.io/badge/SETS-23-395f9f?style=for-the-badge)

**Released — 1.0.1 (P117, branding-only update) — Owner-tested on Analogue Pocket. v1.0.1 adds the standard BAZSET menu icon; the FPGA bitstream and ROM builder are unchanged.**

[Download ROM-free core ZIP](Galaxian_Hardware_Pocket.zip) · [Windows ROM Builder](BAZSET_Galaxian_Hardware_ROM_Builder.exe) · [ROM Builder tutorial](../docs/ROM_BUILDER_GUIDE.md)

[Arcade collection](https://bazset.github.io/OpenFPGA_BAZSET/#galaxian_hardware) · [Compatibility](../docs/COMPATIBILITY.md) · [What's new](../docs/WHATS_NEW.md)

</div>

## Welcome

Play the original Galaxian-family arcade hardware in one shared FPGA core. From Galaxian and Moon Cresta to Sky Base and Victory, this collection deliberately uses a compact shared board implementation rather than instantiating a separate board per game.

## Games

**Exactly 23 selectable ROM sets, covering 21 named titles:** Galaxian has three selectable revisions, alongside 20 other named games. The manifest is exhaustive; no other derivative board or unlisted clone is advertised.

| Selectable game | MAME set ID | Merged archive fallback |
| --- | --- | --- |
| Astrians | `astrians` | `galaxian.zip` |
| Azurian Attack | `azurian` | `azurian.zip` |
| Black Hole | `blkhole` | `blkhole.zip` |
| Catacomb (Experimental) | `catacomb` | `catacomb.zip` |
| Defend The Terra Attack On The Red UFO | `redufo` | `redufo.zip` |
| Galaxian (Midway) | `galaxianm` | `galaxian.zip` |
| Galaxian (Namco set 1) | `galaxian` | `galaxian.zip` |
| Galaxian (Namco set 2) | `galaxiana` | `galaxian.zip` |
| Lucky Today | `luctoday` | `luctoday.zip` |
| Moon Alien | `moonaln` | `galaxian.zip` |
| Moon Alien Part 2 | `moonal2` | `moonal2.zip` |
| Moon Cresta | `mooncrst` | `mooncrst.zip` |
| Moon Quasar | `moonqsr` | `moonqsr.zip` |
| Orbitron | `orbitron` | `orbitron.zip` |
| Pisces | `pisces` | `pisces.zip` |
| Sky Base | `skybase` | `skybase.zip` |
| Streaking | `streakng` | `streakng.zip` |
| Super Galaxians | `superg` | `galaxian.zip` |
| Swarm | `swarm` | `galaxian.zip` |
| Triple Draw Poker | `tdpgal` | `tdpgal.zip` |
| UniWar S | `uniwars` | `uniwars.zip` |
| Victory (Comsoft) | `victoryc` | `victoryc.zip` |
| War Of The Bugs Or Monsterous Manouvers In A Mushroom Maze | `warofbug` | `warofbug.zip` |

Use the corresponding set ZIP first (for example `galaxianm.zip`), or an appropriate merged parent archive per the fallback column. The builder checks the required members by CRC and SHA-1, so incomplete split archives can be rejected. Catacomb retains its original experimental designation in the manifest.

## Did you know?

- Galaxian was introduced by Namco in 1979 and its diving enemy formations distinguish its fixed-screen shooter gameplay.
- Moon Cresta was released by Nichibutsu in 1980 on a related board architecture.
- The hardware has a vertical raster, Z80 CPU and hardware starfield. The shared FPGA recreation uses one Z80, configurable address decoding, audio and graphics.
- P117 corrects the four opposite-orientation games and Sky Base's two-bit graphics bank without duplicating the hardware engine.

[Hardware reference: MAME Galaxian family driver](https://github.com/mamedev/mame/blob/afb4e147df7f6bed9d872664387fe07bf7dbbf4d/src/mame/galaxian/galaxian.cpp)

## Playing tips

Watch for diving enemies breaking formation in Galaxian. Time shots to avoid incoming attacks. For Moon Cresta, keep an eye on the docking phase and enemy waves. Controls differ for the poker and other board variants.

## Arcade board

| Feature | Implementation |
| --- | --- |
| CPU | One shared Z80-compatible core |
| Display | Vertical, per-game 90° / 270° rotation |
| Hardware | Shared tile/sprite/starfield pipeline and configurable board profiles |
| Pocket build | P117, 4,026 / 18,480 ALMs |
| Supported sets | 23 (21 named titles) |
| Tested | Owner-confirmed Pocket build; 23/23 exact-ROM startup simulations |
| Dock | Not separately verified |

## Play controls

| Pocket | Action |
| --- | --- |
| D-pad | Direction / movement |
| A | Fire |
| B | Fire 2 / Action |
| X / Y | Buttons 3 / 4 |
| L | Action / Service |
| R | Pause |
| Start | Start |
| Select | Coin |

[Visual Pocket controller guide](../docs/assets/controls-blood_warrior.svg) (game-specific button functions vary).

## Pocket setup

1. Extract the [ROM-free ZIP](Galaxian_Hardware_Pocket.zip) to the root of your microSD card.
2. Run the included standalone Windows GUI ROM Builder.
3. Select your own MAME ROM ZIP directory and output folder `Assets/galaxianhw/common/` on the card.
4. Build available games and check the result. Select any generated named .rom in the Galaxian Hardware core.
5. Safely eject and launch on Pocket. No game ROMs are distributed.

[Complete ROM Builder tutorial](../docs/ROM_BUILDER_GUIDE.md) · [Game manifest](metadata/supported_games.json)

## Development

One tested bitstream, only 4,026 ALMs (21.8% of Pocket capacity); 60 RAM blocks and 3 DSP blocks. All 80 internal reported timing rows passed, with worst slack +0.119 ns. Vendor external I/O board delays are not separately modeled. The owner confirmed the P117 build works perfectly on Pocket; full individual-game playthrough and Dock qualification are not claimed.

[Source/build instructions](source/BUILD.md) · [Credits](CREDITS.txt) · [T80 license](Licenses/T80-LICENSE.txt) · [Qualification and limitations](KNOWN_ISSUES.md) · [Release receipt](RELEASE_RECEIPT.json)

## Follow BAZSET

[Patreon](https://www.patreon.com/c/bazset) · [X](https://x.com/bazset_) · [Arcade collection](https://bazset.github.io/OpenFPGA_BAZSET/)

**Happy Gaming!**


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).
