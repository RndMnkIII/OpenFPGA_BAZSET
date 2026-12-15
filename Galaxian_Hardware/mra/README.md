# Galaxian Hardware — Pocket MRA recipes

Use only your own verified MAME ZIPs. For supported games with whole-chip layouts, the Pocket GXHW v1 header can be derived mathematically from known whole-file CRC-32 values and the documented padded layout. Orbitron and Streaking use a locally qualified header containing only checksums and layout metadata for reordered chip slices. These are offline Pocket manifests, not MiSTer launcher files.

Assembly source: tools/p006_game_profiles.json, tools/p006_rom_builder.py, tools/gxhw_container.py. No copyrighted ROM bytes are supplied.

Use [mra-tools-c](https://github.com/mist-devel/mra-tools-c) in a separate staging folder:

    python3 verify_inputs.py SET "/path/to/mame/roms"
    mra -z "/path/to/mame/roms" -o "/path/to/staging/EXACT_OUTPUT.rom" SET.mra

Check all required input CRC32, SHA-1 and lengths using required-inputs.json; check exact size and SHA-256 against the table below; tools/gxhw_container.py decode() additionally checks the GXHW header and region CRCs. Only then copy to Assets/galaxianhw/common/ using the exact filename below. The standalone MRA runner may return success on missing parts or use filename fallback.

Validation: for the original 19 whole-chip recipe sets, synthetic inputs with recalculated metadata were converted using the original released Python builder, the generated CRC-combined header and MRA recipe then produced byte-identical output using compiled standalone MRA. Output size and header validation matched. Owner-local real-ROM qualification (2026-12-15): all 21 recipes matched the original Python builder byte-for-byte from local MAME ZIPs, including Orbitron and Streaking (exact reordered region CRCs calculated locally). No hardware retest was performed and no ROM bytes were transferred.

| MRA | Exact Pocket output | Output bytes | SHA-256 |
|---|---|---|---|
| galaxian.mra | Galaxian (Namco set 1).rom | 69728 | 635140cecf288b15cf82b97e994c5e737d984a4aea9fc61b7dc4a8e6f2a24fb5 |
| galaxiana.mra | Galaxian (Namco set 2).rom | 69728 | 09607542ad0ebec3832a635da28f5b3c34ad94c66963934c5b1973b8483d15d5 |
| galaxianm.mra | Galaxian (Midway).rom | 69728 | bb6dc14b218e52112933a2dec666153bd268d039833c5de824acd756db57ad6c |
| superg.mra | Super Galaxians.rom | 69728 | ada7cb6bb6cbe4666c4ff05ff848315fa1bdf1afcdfdf8f7105368ea9f127e04 |
| moonaln.mra | Moon Alien.rom | 69728 | 2f6edf1e4fdd0f92eea6ed4c27300d7148104d8f1c9da597fa85981be835a2c4 |
| swarm.mra | Swarm.rom | 69728 | b3803bf8e5c76fe130a06459faf3a35f31c5aa7467d37c07327e5d5485d95975 |
| astrians.mra | Astrians.rom | 69728 | a8ee9d85cd8dbd1ae11247a241053257b6175fb118fa0202acb336ada1c2d7cf |
| catacomb.mra | Catacomb (Experimental).rom | 69728 | 21bc33fcee34ff48df7b5ccdf34cff565c8053926a8e293a8465fa37a901ed84 |
| luctoday.mra | Lucky Today.rom | 69728 | b120f811c08257507d52197739041bd363c3f003b3816ba0a2b6174b3ca5656d |
| blkhole.mra | Black Hole.rom | 69728 | d575506a499c60bf67460ae335ca2120fc9019d84fa80adbc0a9d44075c1f752 |
| warofbug.mra | War Of The Bugs Or Monsterous Manouvers In A Mushroom Maze.rom | 69728 | 153c08bd7c3df5eeeaa9821fe1d959e021ff80165529e8586036ba121da93ddf |
| redufo.mra | Defend The Terra Attack On The Red UFO.rom | 69728 | d5eb7ed5439a6baefdac02a95bb4f9513da67078b59f1bada5012f4c768316ef |
| azurian.mra | Azurian Attack.rom | 69728 | 6d395cef8f03d113dcc1172b0c2be2af59d067500ef20d156b4f21d09bc238cc |
| tdpgal.mra | Triple Draw Poker.rom | 69728 | 94da0edff6f85b8d3bdc2a7af9491ccb85563783319ea6f220a0b0aa4eac48f0 |
| moonal2.mra | Moon Alien Part 2.rom | 73824 | f92985670cade4fcd1c484ecc987f3300770a49383c6731c7478968cfb256417 |
| moonqsr.mra | Moon Quasar.rom | 73824 | 07bee3c05f98e8d24fba3edc3a44e41a85343814715d3e710cbf11454d93777e |
| pisces.mra | Pisces.rom | 73824 | 7a55d20b6ef732a381cf8a2de8fb5ddab3f283cf212ddeae7cefaec3294692aa |
| uniwars.mra | UniWar S.rom | 73824 | 0f057b28c08e717c8209cb078279fdfed9199d873f6308aaeaf83e1ff2680d77 |
| skybase.mra | Sky Base.rom | 82016 | b9368ebd0051f3a79cb66fe52e5b85250515f0f9c05a7b531887ef23441092cc |
| orbitron.mra | Orbitron.rom | 69728 | 9b71eccc3ff4bbee78926a9f2de88273a448a9beea8d16665e1034bd3e3e694f |
| streakng.mra | Streaking.rom | 73824 | 54a1674fbad866961db45ad776c22f0dafd621ebcebdc58fd233340be0798c8e |

## Existing builder required

The following games still require the BAZSET builder because of their data-bit transformations:
- mooncrst — requires non-MRA data-bit transform or partial-region rearrangement
- victoryc — requires non-MRA data-bit transform or partial-region rearrangement
