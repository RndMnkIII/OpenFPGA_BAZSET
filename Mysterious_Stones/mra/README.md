# Mysterious Stones — Pocket MRA recipes

Release contract: **P001 DEV**. Source: [ROM Builder manifest](../tools/rom_builder/manifest.json).

Use your own compatible MAME archives only. These are **Pocket ROM-generation recipes**, not MiSTer core-launch profiles. The existing Windows ROM Builder remains supported.

Install the normal ROM-free core ZIP on your Pocket first. Use a standard MRA converter (e.g. [mra-tools-c](https://github.com/mist-devel/mra-tools-c)) in an empty temporary output directory, not directly on the SD card:

```sh
mkdir -p build
mra -z "/path/to/mame/zips" -O build -o "mystston.rom" "mystston.mra"
```

For other sets, replace the output and MRA filenames above using the exact case-sensitive names in the table below. Process one recipe at a time. For split sets, keep the needed parent/child ZIPs available; the MRA combines their contents. Merged and non-merged archive selection still depends on the converter's ZIP support. Do not overwrite an existing known-good Pocket ROM unless you have a backup.

**Verify the byte count and SHA-256 below before copying**. For example, on Linux use `sha256sum build/<output.rom>`; macOS uses `shasum -a 256 build/<output.rom>`; PowerShell uses `Get-FileHash -Algorithm SHA256 build/<output.rom>`. Some MRA tools warn yet still write incomplete files when a chip is absent. A mismatch means stop and use the original builder.

Copy verified files to `Assets/mystston/common/` on your Pocket SD card.

| MRA file | ROM output | Bytes | Required archives | Expected SHA-256 |
|---|---|---:|---|---|
| `mystston.mra` | `mystston.rom` | 196648 | mystston.zip | `64d5e507528a845226772e41843af03832224282a74bf95db0cf25a7f9850c3a` |
| `myststono.mra` | `myststono.rom` | 196648 | myststono.zip, mystston.zip | `037dcd39c1ade9d2be8787a4fc69927f325a62259dc453c1e4057c1fa32c3c04` |
| `myststonoi.mra` | `myststonoi.rom` | 196648 | myststonoi.zip, mystston.zip | `f31b4af68b73e648d1847387431edcb59c45515f8d4dded9f949346de3e0361f` |

## Qualification

The emitted recipes match the released builder XML and exact APF slot size. Where a header and CRC32 footer are required, the header is the released builder configuration literal and the footer is derived from the known MAME 0.289 chip checksums and lengths or verified local output checksum. All recipes in this directory passed byte-for-byte synthetic converter tests and an actual standalone MRA converter run on the owner PC from local lawful MAME archives, matching each released ROM Builder SHA-256 and size. Only checksum/size pass results were returned; no ROM bytes were transferred. This qualifies ROM-generation parity, not new gameplay or FPGA timing.
