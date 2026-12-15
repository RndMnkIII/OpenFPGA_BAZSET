# Sega System E Arcade Multi — Pocket ROM assembly recipes

These MRA files describe the exact checked-in BAZSET ROM Builder manifest (`tools/rom_builder/manifest.json`), using its named and CRC-matched chip references and Pocket byte layout. No copyrighted game ROMs are provided. They are for generating files for the **Analogue Pocket**, not launching a game directly on MiSTer.

## Build locally

1. Obtain the [standalone MRA tool](https://github.com/sebdel/mra-tools-c) for your platform, and place your own lawfully sourced, matching MAME ZIPs in a local directory. Use the required archives listed below; split sets may need the parent ZIP.
2. Run `mra -z "/path/to/mame/zips" -o "/path/to/temporary/output.rom" "/path/to/recipe.mra"` using the actual output filename and recipe from the table. Use a new empty temporary output directory, not the SD card. The explicit output name is needed because some converter versions truncate automatically generated names.
3. **Verify the exact size and SHA-256 below before copying** (e.g. `sha256sum` on Linux, `shasum -a 256` on macOS, or `Get-FileHash -Algorithm SHA256` in PowerShell). Some MRA converters fall back to matching by filename when a CRC does not match or emit truncated output without a nonzero status; do not trust an exit code alone.
4. Copy the verified `.rom` to `Assets/segasysteme/bazset.SegaSystemE/roms/` on the Pocket SD card, using the exact output filename from the table. Do not overwrite an existing file unless verified.

The original Windows GUI ROM Builder remains supported. The standalone MRA converter was exercised against a synthetic fixture for each recipe here and compared byte-for-byte to the checked-in C# assembly algorithm. No actual game-ROM conversion or Pocket hardware playtest was performed for these MRA files. The expected sizes/hashes below are from the published BAZSET ROM Builder manifest, not new game-ROM tests.

| Recipe | Input ZIPs | Output filename | Bytes | Expected SHA-256 |
|---|---|---|---:|---|
| `fantzn2.mra` | `fantzn2.zip` | `fantzn2.rom` | 303108 | `e931467414057720e7a6e8b8d4d4ba9202777801e510d20c139277feccb5eda1` |
| `hangonjr.mra` | `hangonjr.zip` | `hangonjr.rom` | 303108 | `d063e80f3550f75a21d44d7d58276036ab2c1ef8e972bc0e91132b9ad369114d` |
| `megrescu.mra` | `megrescu.zip` | `megrescu.rom` | 303108 | `d9c9dac8be73baa3c374d4a9e593c0dbc30a1b8a6f699d8af381e8d976625bf5` |
| `opaopa.mra` | `opaopa.zip` | `opaopa.rom` | 303108 | `9fa1b804a71d47cfcc5e6db53af9ebf2324479d911bb4093481650df83ae1905` |
| `ridleofp.mra` | `ridleofp.zip` | `ridleofp.rom` | 303108 | `b51b96398e7b040746a89b3658400f6d4fbaf7b5c8b886696046735fbe718de2` |
| `slapshtr.mra` | `slapshtr.zip` | `slapshtr.rom` | 303108 | `b1e2ebbaa834e7163b20da98669b0ee13daf010fbd014361e2969ee1a4c2c06b` |
| `tetrisse.mra` | `tetrisse.zip` | `tetrisse.rom` | 303108 | `eb1ba43a20dc7e53a2ef0d7ed4efffacdd1e2aac46d5926552315828a716bbb1` |
| `transfrm.mra` | `transfrm.zip` | `transfrm.rom` | 303108 | `77166bf3828fd25a834d602eb3c42571fe671a72c8bd91a2b67cb3a894015ae1` |

## Not included yet

- **Astro Flash (Japan):** 256-byte nontrivial inline lookup table; establish non-ROM provenance before republishing. Use the existing BAZSET ROM Builder.

Original arcade games remain the property of their respective rights holders. Preserve all upstream license notices in the parent project.
