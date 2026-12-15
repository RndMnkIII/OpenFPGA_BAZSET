# Sunsoft Arcade Collection — Pocket MRA recipes

Release contract: **1.0.1 (P004)**. Source: [ROM Builder manifest](../source/tools/rom_builder/manifest.json).

Use your own compatible MAME archives only. These are **Pocket ROM-generation recipes**, not MiSTer core-launch profiles. The existing Windows ROM Builder remains supported.

Install the normal ROM-free core ZIP on your Pocket first. Use a standard MRA converter (e.g. [mra-tools-c](https://github.com/mist-devel/mra-tools-c)) in an empty temporary output directory, not directly on the SD card:

```sh
mkdir -p build
mra -z "/path/to/mame/zips" -O build -o "markham.rom" "markham.mra"
```

For other sets, replace the output and MRA filenames above using the exact case-sensitive names in the table below. Process one recipe at a time. For split sets, keep the needed parent/child ZIPs available; the MRA combines their contents. Merged and non-merged archive selection still depends on the converter's ZIP support. Do not overwrite an existing known-good Pocket ROM unless you have a backup.

**Verify the byte count and SHA-256 below before copying**. For example, on Linux use `sha256sum build/<output.rom>`; macOS uses `shasum -a 256 build/<output.rom>`; PowerShell uses `Get-FileHash -Algorithm SHA256 build/<output.rom>`. Some MRA tools warn yet still write incomplete files when a chip is absent. A mismatch means stop and use the original builder.

Copy verified files to `Assets/ikkisunsoft/common/` on your Pocket SD card.

| MRA file | ROM output | Bytes | Required archives | Expected SHA-256 |
|---|---|---:|---|---|
| `markham.mra` | `markham.rom` | 176648 | markham.zip | `6d4b8b2bf68a87f56d21aae678eea7eeeda1acf4900770638a1166afec62e749` |

## Not supported by standalone MRA yet

Ikki, Strength & Skill, BanBam, Farmers Rebellion, The Guiness, Pettan Pyuu use discontiguous slices of original ROM chips and append a computed CRC32 footer. The footer cannot be derived from the published full-chip checksums alone for these titles. Use the existing BAZSET ROM Builder for them.

## Qualification

The emitted recipes match the current released builder XML. Where a header and CRC32 footer are required, the header is the released builder's configuration literal and the footer is derived from exact MAME 0.289 full-chip lengths/CRC32 values using CRC concatenation. Actual MRA-tool execution passed for artificial fixture ZIPs with byte-for-byte comparisons; no game ROMs were fetched or used. Real-ROM output SHA-256 comparison is still required before recommending this as fully qualified.
