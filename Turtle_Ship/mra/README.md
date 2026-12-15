# Turtle Ship — Pocket MRA ROM recipes

Alternative to the supplied BAZSET Windows ROM Builder, which remains supported. These files describe how to assemble your own legally obtained MAME ROM archives into the **Pocket** image for **B01**. No game ROMs are included. These files are offline conversion recipes, not a MiSTer core launch package and not files the Pocket firmware parses.

## Create a ROM

1. Install the standalone [mra-tools-c converter](https://github.com/mist-devel/mra-tools-c) for your host (Windows/Linux or a supported macOS container). Put your ROM archives in a local directory.
2. Use a new, empty local output directory to prevent accidental overwrites. From the directory containing these MRA files, run one command per selected variant, using the exact file/output names from the table. For example:

```sh
mra -z "/path/to/mame/roms" -O "/path/to/empty/output" -o "turtship.rom" "turtship.mra"
```

3. **Verify the exact size and SHA-256 in the table before copying.** Some MRA converters can output an incomplete or wrong image when a required chip is missing; successful process exit alone does not prove the ROM correct. Use `sha256sum` (Linux), `shasum -a 256` (macOS), or `Get-FileHash -Algorithm SHA256` (Windows PowerShell).
4. Install the core from its normal release ZIP. Put the verified ROM in `Assets/turtship/common/` on the Pocket SD card, keeping the filename exactly as listed. Continue following the core's [installation instructions](../README.md). Do not change the supplied Pocket instance JSON or other metadata.

| Game | MRA | Local archive(s) | Exact ROM filename | Bytes | Expected SHA-256 |
| --- | --- | --- | --- | ---: | --- |
| Turtle Ship (North America) | [turtship.mra](turtship.mra) | `turtship.zip` | `turtship.rom` | 967,200 | `46c280902688585567b8df22baca530e481fab0cec9bddf15a091d9de415e957` |
| Turtle Ship (Japan) | [turtshipj.mra](turtshipj.mra) | `turtshipj.zip`, `turtship.zip` | `turtshipj.rom` | 967,200 | `67b3ce5b7f659728dc84ea1e2b45da6e8e9b626fcfa736dbe600ee96ecc4a1e0` |
| Turtle Ship (Korea) | [turtshipk.mra](turtshipk.mra) | `turtshipk.zip`, `turtship.zip` | `turtshipk.rom` | 967,200 | `9fbd6b77db7f4b65bb545060de0fa2f026a9f524ecd893b23006d33888009e08` |
| Turtle Ship (Korea, 88-9) | [turtshipkn.mra](turtshipkn.mra) | `turtshipkn.zip`, `turtship.zip` | `turtshipkn.rom` | 967,200 | `228d867c5a6a911f45c18ca0d9fbc2904b98b21cc1020ff5653ebfb7de1a17dc` |
| Turtle Ship (Korea, older) | [turtshipko.mra](turtshipko.mra) | `turtshipko.zip`, `turtship.zip` | `turtshipko.rom` | 967,200 | `62c6af85f58862e21c35fe744dbbacec57235b51f6b7d1e916c2bc5d821d68fd` |

For split sets, keep the clone and parent ZIPs together. A complete merged parent ZIP can also contain the required CRCs. 

## Validation status

Recipes are derived from the checked-in release ROM Builder manifest, preserving all part CRCs, ordering, interleave maps, slicing and padding. Expected image length and SHA-256 are the known-good values recorded in that manifest. Every recipe passed a byte-for-byte synthetic equivalent test of the standalone mra-tools-c converter (commit `cbd01ba45bd9fd6b30efe867bc3a7e8c50819a9a`) against the ROM Builder's linear assembly algorithm, with MAME-defined chip sizes. 
**Actual owner-local archive qualification:** All 5 supported ROM sets passed the standalone MRA converter with exact length and SHA-256 matching both the manifest and the independently rebuilt output digest from the release Windows ROM Builder. The native builder executable SHA-256 (320d7a92723ef176961519053226cd39bfc1dcaf79724ee135ef4dbe0b105f58) was measured from the exact public release ZIP member. This establishes cryptographic output parity, not a gameplay retest. Verify the recorded output hash locally before using any result.
