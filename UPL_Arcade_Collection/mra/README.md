# UPL Arcade Collection — Pocket MRA recipes

Use your own verified MAME ZIPs. Alternative to the Windows ROM Builder for these sets only. No arcade ROM bytes supplied.

Recipe source: tools/rom_manifest.json, tools/upl_rom_builder.py, tools/gfx_lineswap.py and tools/pack_robokid_rom.py. Includes the exact Pocket layout, UPL mode footer, graphics address permutation and mirrored sprite data when required.

Install [mra-tools-c](https://github.com/mist-devel/mra-tools-c). Generate in a separate staging folder:

    python3 verify_inputs.py SET "/path/to/mame/roms"
    mra -z "/path/to/mame/roms" -o "/path/to/staging/SET.rom" SET.mra

Each output must be exactly 2,260,996 bytes. Copy to Assets/uplarcade/bazset.UPLArcade/roms/ only after validation. The standalone MRA runner can silently fall back to filename matching or partially assemble on a missing chip. Check all required input CRC32, SHA-1 and lengths against required-inputs.json and compare output byte-for-byte against the checked-in original builder when available.

Validation: each set below was independently assembled by the released Python builder using synthetic ZIPs with substituted synthetic hashes, and the compiled standalone MRA runner matched every byte, preserving output size and Pocket metadata asset name. Actual game ZIPs have not been processed here; real-ROM parity and hardware retest are pending.

| Set | ROM file |
|---|---|
| ninjakd2a.mra | ninjakd2a.rom |
| ninjakd2b.mra | ninjakd2b.rom |
| mnight.mra | mnight.rom |
| mnightj.mra | mnightj.rom |
| arkarea.mra | arkarea.rom |
| robokid.mra | robokid.rom |
| robokidj.mra | robokidj.rom |
| robokidj2.mra | robokidj2.rom |
| robokidj3.mra | robokidj3.rom |
| omegaf.mra | omegaf.rom |
| omegafa.mra | omegafa.rom |
| omegafs.mra | omegafs.rom |

## Existing builder required

These titles use MC8123 key-dependent sound-data/opcode decryption that standard MRA does not express (no incomplete recipes supplied):

- ninjakd2
- ninjakd2c
- rdaction
- jt104
