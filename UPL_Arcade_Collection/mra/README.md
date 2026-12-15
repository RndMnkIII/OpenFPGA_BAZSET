# UPL Arcade Collection — Pocket MRA recipes

Use your own verified MAME ZIPs. Alternative to the Windows ROM Builder for these sets only. No arcade ROM bytes supplied.

Recipe source: tools/rom_manifest.json, tools/upl_rom_builder.py, tools/gfx_lineswap.py and tools/pack_robokid_rom.py. Includes the exact Pocket layout, UPL mode footer, graphics address permutation and mirrored sprite data when required.

Install [mra-tools-c](https://github.com/mist-devel/mra-tools-c). Generate in a separate staging folder:

    python3 verify_inputs.py SET "/path/to/mame/roms"
    mra -z "/path/to/mame/roms" -o "/path/to/staging/SET.rom" SET.mra

Each output must be exactly 2,260,996 bytes. Compare SHA-256 with the table below before copying to Assets/uplarcade/bazset.UPLArcade/roms/. The standalone MRA runner can silently fall back to filename matching or partially assemble on a missing chip. Check all required input CRC32, SHA-1 and lengths against required-inputs.json and compare output byte-for-byte against the checked-in original builder when available.

Validation: each set below was independently assembled by the released Python builder using synthetic ZIPs with substituted synthetic hashes, and the compiled standalone MRA runner matched every byte, preserving output size and Pocket metadata asset name. Owner-local real-ROM qualification (2026-12-15): all 12 recipes matched the existing original Python builder byte-for-byte with local MAME ZIPs, using standalone Windows mra-tools-c. No hardware retest was performed and no ROM bytes were transferred.

| Set | ROM file | SHA-256 |
|---|---|---|
| ninjakd2a.mra | ninjakd2a.rom | 5ab95cd600cb7574b93fd4e8e45427b401a4a75971258295ed9dbb11b9405398 |
| ninjakd2b.mra | ninjakd2b.rom | f95030403b3feec4228829985c772db699f032a5b196e15a3b5072be463b799e |
| mnight.mra | mnight.rom | 5874755ab10d076ce52821050971505456097926906689601ad7f8435f6847a1 |
| mnightj.mra | mnightj.rom | 7c1588ba112d7cf904ea6a12c5f3563bd9d0a0be5a3c50be52a8778acfe5fb97 |
| arkarea.mra | arkarea.rom | d1c8c01926f2a8dbe9fb84c2f2a731551189a76e5f32cff29fb132ceb769e17e |
| robokid.mra | robokid.rom | 687cd3e6c62afe732de006ea938b3f056ed2fe5076c3b6b8094e9377eb36be8f |
| robokidj.mra | robokidj.rom | c47875697fc5245c6b02204a2e4ea10f634e97fe2d4896da10c4c83048da07e2 |
| robokidj2.mra | robokidj2.rom | cf7c4fa3d37a36fcc8e1e1b59f8e055b6f5fb7088b897867198cb3f927ee24c9 |
| robokidj3.mra | robokidj3.rom | 30336523101085281c1d32ccf0deaadb12cb02605678caf45f1d8f88c0d5caac |
| omegaf.mra | omegaf.rom | ef0e927edd9f3b18387a37390e98841125f15d5ee1a8edbb62fed49ec72a0bcd |
| omegafa.mra | omegafa.rom | 84c90e4e9f1736aa64faaa7d36654719042d10783ceabc93f5a334835e6b8d05 |
| omegafs.mra | omegafs.rom | e22d8a0c7f53d2660252ebcbbee83a25a5a9fe8b4a462cc718b7bba403ed9c6f |

## Existing builder required

These titles use MC8123 key-dependent sound-data/opcode decryption that standard MRA does not express (no incomplete recipes supplied):

- ninjakd2
- ninjakd2c
- rdaction
- jt104
