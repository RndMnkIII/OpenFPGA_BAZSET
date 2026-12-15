# Solomon's Key — Pocket MRA ROM recipes

Alternative to the supplied BAZSET Windows ROM Builder, which remains supported. These files describe how to assemble your own legally obtained MAME ROM archives into the **Pocket** image for **1.0.0 (P002)**. No game ROMs are included. These files are offline conversion recipes, not a MiSTer core launch package and not files the Pocket firmware parses.

## Create a ROM

1. Install the standalone [mra-tools-c converter](https://github.com/mist-devel/mra-tools-c) for your host (Windows/Linux or a supported macOS container). Put your ROM archives in a local directory.
2. Use a new, empty local output directory to prevent accidental overwrites. From the directory containing these MRA files, run one command per selected variant, using the exact file/output names from the table. For example:

```sh
mra -z "/path/to/mame/roms" -O "/path/to/empty/output" -o "solomon.rom" "solomon.mra"
```

3. **Verify the exact size and SHA-256 in the table before copying.** Some MRA converters can output an incomplete or wrong image when a required chip is missing; successful process exit alone does not prove the ROM correct. Use `sha256sum` (Linux), `shasum -a 256` (macOS), or `Get-FileHash -Algorithm SHA256` (Windows PowerShell).
4. Install the core from its normal release ZIP. Put the verified ROM in `Assets/solomon/common/` on the Pocket SD card, keeping the filename exactly as listed. Continue following the core's [installation instructions](../README.md). Do not change the supplied Pocket instance JSON or other metadata.

| Game | MRA | Local archive(s) | Exact ROM filename | Bytes | Expected SHA-256 |
| --- | --- | --- | --- | ---: | --- |
| Solomon's Key (arcade) | [solomon.mra](solomon.mra) | `solomon.zip` | `solomon.rom` | 266,240 | `6b7d1075ab426fc01c7ae11e8d8c48f51762beee83014ce331ba94b1be078121` |

For split sets, keep the clone and parent ZIPs together. A complete merged parent ZIP can also contain the required CRCs. 

## Validation status

Recipes are derived from the checked-in release ROM Builder manifest, preserving all part CRCs, ordering, interleave maps, slicing and padding. Expected image length and SHA-256 are the known-good values recorded in that manifest. Every recipe passed a byte-for-byte synthetic equivalent test of the standalone mra-tools-c converter (commit `cbd01ba45bd9fd6b30efe867bc3a7e8c50819a9a`) against the ROM Builder's linear assembly algorithm, with MAME-defined chip sizes. 
**Actual owner-local archive qualification:** The supported ROM set passed the standalone MRA converter with exact length and SHA-256 matching both the manifest and the independently rebuilt output digest from the release Windows ROM Builder. The native builder executable SHA-256 (335ccac08c6e35f10818c0d9d81236112ef915fbdca00eb8f4de7ec4a382938e) matched the published RELEASE_SHA256.json digest. This establishes cryptographic output parity, not a gameplay retest. Verify the recorded output hash locally before using any result.
