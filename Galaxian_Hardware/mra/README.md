# Galaxian Hardware — Pocket MRA recipes

Use only your own verified MAME ZIPs. For supported unencrypted games with whole-chip layout, the Pocket GXHW v1 header (including region CRC-32 and header CRC-32) can be derived mathematically from the known whole-file CRC-32 values and the documented padded layout, without access to ROM bytes. These are offline Pocket manifests, not MiSTer launcher files.

Assembly source: tools/p006_game_profiles.json, tools/p006_rom_builder.py, tools/gxhw_container.py. No copyrighted ROM bytes are supplied.

Use [mra-tools-c](https://github.com/mist-devel/mra-tools-c) in a separate staging folder:

    python3 verify_inputs.py SET "/path/to/mame/roms"
    mra -z "/path/to/mame/roms" -o "/path/to/staging/EXACT_OUTPUT.rom" SET.mra

Check all required input CRC32, SHA-1 and lengths using required-inputs.json; check resulting exact size, GXHW header and region CRCs using tools/gxhw_container.py decode(). Only then copy to Assets/galaxianhw/common/ using the exact filename below. The standalone MRA runner may return success on missing parts or use filename fallback.

Validation: for every set below, synthetic inputs with recalculated metadata were converted using the original released Python builder, the generated CRC-combined header and MRA recipe then produced byte-identical output using compiled standalone MRA. Output size and header validation matched. Actual game-ROM parity is still pending; a hardware retest has not been run.

| MRA | Exact Pocket output | Output bytes |
|---|---|---|
| galaxian.mra | Galaxian (Namco set 1).rom | 69728 |
| galaxiana.mra | Galaxian (Namco set 2).rom | 69728 |
| galaxianm.mra | Galaxian (Midway).rom | 69728 |
| superg.mra | Super Galaxians.rom | 69728 |
| moonaln.mra | Moon Alien.rom | 69728 |
| swarm.mra | Swarm.rom | 69728 |
| astrians.mra | Astrians.rom | 69728 |
| catacomb.mra | Catacomb (Experimental).rom | 69728 |
| luctoday.mra | Lucky Today.rom | 69728 |
| blkhole.mra | Black Hole.rom | 69728 |
| warofbug.mra | War Of The Bugs Or Monsterous Manouvers In A Mushroom Maze.rom | 69728 |
| redufo.mra | Defend The Terra Attack On The Red UFO.rom | 69728 |
| azurian.mra | Azurian Attack.rom | 69728 |
| tdpgal.mra | Triple Draw Poker.rom | 69728 |
| moonal2.mra | Moon Alien Part 2.rom | 73824 |
| moonqsr.mra | Moon Quasar.rom | 73824 |
| pisces.mra | Pisces.rom | 73824 |
| uniwars.mra | UniWar S.rom | 73824 |
| skybase.mra | Sky Base.rom | 82016 |

## Existing builder required

The following games cannot be produced as a complete valid standard MRA from the published whole-chip hash metadata:
- orbitron — CRC of partial ROM chip slice unavailable without actual game ROMs
- mooncrst — requires non-MRA data-bit transform or partial-region rearrangement
- victoryc — requires non-MRA data-bit transform or partial-region rearrangement
- streakng — requires non-MRA data-bit transform or partial-region rearrangement
