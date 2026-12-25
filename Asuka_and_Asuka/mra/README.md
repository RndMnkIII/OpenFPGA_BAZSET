# Asuka Shoot 'em Up Collection — Pocket MRA ROM recipes

Alternative to the supplied BAZSET Windows ROM Builder, which remains supported. These files describe how to assemble your own legally obtained MAME ROM archives into the **Pocket** image for **1.0.3 (P011)**. No game ROMs are included. These files are offline conversion recipes, not a MiSTer core launch package and not files the Pocket firmware parses.

## Create a ROM

1. Install the standalone [mra-tools-c converter](https://github.com/mist-devel/mra-tools-c) for your host (Windows/Linux or a supported macOS container). Put your ROM archives in a local directory.
2. Use a new, empty local output directory to prevent accidental overwrites. From the directory containing these MRA files, run one command per selected variant, using the exact file/output names from the table. For example:

```sh
mra -z "/path/to/mame/roms" -O "/path/to/empty/output" -o "Asuka & Asuka (World).rom" "asuka.mra"
```

3. **Verify the exact size and SHA-256 in the table before copying.** Some MRA converters can output an incomplete or wrong image when a required chip is missing; successful process exit alone does not prove the ROM correct. Use `sha256sum` (Linux), `shasum -a 256` (macOS), or `Get-FileHash -Algorithm SHA256` (Windows PowerShell).
4. Install the core from its normal release ZIP. Put the verified ROM in `Assets/asuka/common/` on the Pocket SD card, keeping the filename exactly as listed. Continue following the core's [installation instructions](../README.md). Do not change the supplied Pocket instance JSON or other metadata.

| Game | MRA | Local archive(s) | Exact ROM filename | Bytes | Expected SHA-256 |
| --- | --- | --- | --- | ---: | --- |
| Asuka & Asuka (World) | [asuka.mra](asuka.mra) | `asuka.zip` | `Asuka & Asuka (World).rom` | 2,359,296 | `d2e666d4ac336bd3ec9f4a14917f43f411e9e1b33667fdf5827ac100b58afdd6` |
| Earth Joker | [earthjkr.mra](earthjkr.mra) | `earthjkr.zip` | `Earth Joker.rom` | 2,359,296 | `a7a4778c45c9e0f23446fb4f1c23ca5adbb41ffe97efbb1e2973afffbf45bae4` |
| Galmedes | [galmedes.mra](galmedes.mra) | `galmedes.zip` | `Galmedes.rom` | 2,359,296 | `bf9576e1608a7fed1c25205ea85c5732ee392ee70137f0a511475227a7fceca5` |
| Asuka & Asuka (Japan) | [asukaj.mra](asukaj.mra) | `asukaj.zip`, `asuka.zip` | `Asuka & Asuka (Japan).rom` | 2,359,296 | `aaacd6186c3c1f16a7c99c981b706e2a3c7995bc1a5d4d1339791de4776410ae` |
| Maze of Flott (Japan) | [mofflott.mra](mofflott.mra) | `mofflott.zip` | `Maze of Flott.rom` | 2,359,296 | `0a8f1438c8aa12959652895e0052d6dfbdeeac60756134f60a87d4c7f7803a2f` |

For split sets, keep the clone and parent ZIPs together. A complete merged parent ZIP can also contain the required CRCs. 

## Validation status

Recipes are derived from the checked-in release ROM Builder manifest, preserving all part CRCs, ordering, interleave maps, slicing and padding. Expected image length and SHA-256 are the known-good values recorded in that manifest. Every recipe passed a byte-for-byte synthetic equivalent test of the standalone mra-tools-c converter (commit `cbd01ba45bd9fd6b30efe867bc3a7e8c50819a9a`) against the ROM Builder's linear assembly algorithm, with MAME-defined chip sizes. **Actual owner-local archive qualification:** All 5 supported ROM sets passed the standalone MRA converter with exact length and SHA-256 matching both the manifest and the independently rebuilt output digest from the release Windows ROM Builder. The native builder executable SHA-256 (02044ca3010c7bb34699059435b0ae0f5d2bde5d8120b47d051689ba670988d0) matched the published RELEASE_SHA256.json digest. This establishes cryptographic output parity, not a gameplay retest. Verify the recorded output hash locally before using any result.
