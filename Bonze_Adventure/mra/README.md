# Bonze Adventure — Pocket MRA ROM recipes

Alternative to the supplied BAZSET Windows ROM Builder, which remains supported. These files describe how to assemble your own legally obtained MAME ROM archives into the **Pocket** image for **1.0.1 (P011)**. No game ROMs are included. These files are offline conversion recipes, not a MiSTer core launch package and not files the Pocket firmware parses.

## Create a ROM

1. Install the standalone [mra-tools-c converter](https://github.com/mist-devel/mra-tools-c) for your host (Windows/Linux or a supported macOS container). Put your ROM archives in a local directory.
2. Use a new, empty local output directory to prevent accidental overwrites. From the directory containing these MRA files, run one command per selected variant, using the exact file/output names from the table. For example:

```sh
mra -z "/path/to/mame/roms" -O "/path/to/empty/output" -o "Bonze Adventure (World).rom" "bonzeadv.mra"
```

3. **Verify the exact size and SHA-256 in the table before copying.** Some MRA converters can output an incomplete or wrong image when a required chip is missing; successful process exit alone does not prove the ROM correct. Use `sha256sum` (Linux), `shasum -a 256` (macOS), or `Get-FileHash -Algorithm SHA256` (Windows PowerShell).
4. Install the core from its normal release ZIP. Put the verified ROM in `Assets/bonzeadv/common/` on the Pocket SD card, keeping the filename exactly as listed. Continue following the core's [installation instructions](../README.md). Do not change the supplied Pocket instance JSON or other metadata.

| Game | MRA | Local archive(s) | Exact ROM filename | Bytes | Expected SHA-256 |
| --- | --- | --- | --- | ---: | --- |
| Bonze Adventure (World) | [bonzeadv.mra](bonzeadv.mra) | `bonzeadv.zip`, `cchip.zip` | `Bonze Adventure (World).rom` | 2,699,264 | `aa764e212cd200664ba3f81847cd99a71a3f626e9055f673a16b5f3ce6ce8b4c` |
| Jigoku Meguri (Japan) | [jigkmgri.mra](jigkmgri.mra) | `jigkmgri.zip`, `bonzeadv.zip`, `cchip.zip` | `Jigoku Meguri (Japan).rom` | 2,699,264 | `3b60fdb169d6d6487a45129e014f3fa774ec88fe9367fd1dc4e62646e949b2c9` |

For split sets, keep the clone and parent ZIPs together. A complete merged parent ZIP can also contain the required CRCs. Bonze Adventure requires the C-chip BIOS ROM from cchip.zip as well as the game-specific C-chip ROM.

## Validation status

Recipes are derived from the checked-in release ROM Builder manifest, preserving all part CRCs, ordering, interleave maps, slicing and padding. Expected image length and SHA-256 are the known-good values recorded in that manifest. Every recipe passed a byte-for-byte synthetic equivalent test of the standalone mra-tools-c converter (commit `cbd01ba45bd9fd6b30efe867bc3a7e8c50819a9a`) against the ROM Builder's linear assembly algorithm, with MAME-defined chip sizes. **Actual owner-local archive qualification:** All 2 supported ROM sets passed the standalone MRA converter with exact length and SHA-256 matching both the manifest and the independently rebuilt output digest from the release Windows ROM Builder. The native builder executable SHA-256 (b92f709589d544e5f033217f3ca79034d4116576679da08c9e83bd9319a8a21a) matched the published RELEASE_SHA256.json digest. This establishes cryptographic output parity, not a gameplay retest. Verify the recorded output hash locally before using any result.
