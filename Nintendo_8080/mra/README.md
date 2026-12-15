# Nintendo 8080 Arcade Collection — Pocket MRA recipes

Release contract: **1.0.1 (P008)**. Source: [ROM Builder manifest](../tools/rom_builder/manifest.json).

Use your own compatible MAME archives only. These are **Pocket ROM-generation recipes**, not MiSTer core-launch profiles. The existing Windows ROM Builder remains supported.

Install the normal ROM-free core ZIP on your Pocket first. Use a standard MRA converter (e.g. [mra-tools-c](https://github.com/mist-devel/mra-tools-c)) in an empty temporary output directory, not directly on the SD card:

```sh
mkdir -p build
mra -z "/path/to/mame/zips" -O build -o "sheriff.rom" "sheriff.mra"
```

For other sets, replace the output and MRA filenames above using the exact case-sensitive names in the table below. Process one recipe at a time. For split sets, keep the needed parent/child ZIPs available; the MRA combines their contents. Merged and non-merged archive selection still depends on the converter's ZIP support. Do not overwrite an existing known-good Pocket ROM unless you have a backup.

**Verify the byte count and SHA-256 below before copying**. For example, on Linux use `sha256sum build/<output.rom>`; macOS uses `shasum -a 256 build/<output.rom>`; PowerShell uses `Get-FileHash -Algorithm SHA256 build/<output.rom>`. Some MRA tools warn yet still write incomplete files when a chip is absent. A mismatch means stop and use the original builder.

Copy verified files to `Assets/nintendo8080/common/` on your Pocket SD card.

| MRA file | ROM output | Bytes | Required archives | Expected SHA-256 |
|---|---|---:|---|---|
| `sheriff.mra` | `sheriff.rom` | 19464 | sheriff.zip | `5a1f7b20abffc47aca1643be5d1616637741033a1f7bedf5817408485b01dd27` |
| `spacefev.mra` | `spacefev.rom` | 19464 | spacefev.zip | `0b20475267b6f9e5d2c0f9c8e366fd1ac6f3e8e2da85cb26319c76adaf6e4fa4` |
| `highsplt.mra` | `highsplt.rom` | 19464 | highsplt.zip | `5055de327a51f65b83ad7ea5f01be97b408cbf3ddd8de3af3516c3f694d1e228` |
| `spacelnc.mra` | `spacelnc.rom` | 19464 | spacelnc.zip | `36202cbcfafe17db00b78dcde9a0f6b4b39c35b760f98f2d5e25892000bcae56` |
| `helifire.mra` | `helifire.rom` | 19464 | helifire.zip | `2a5a0e5bb0aab8c16b97a2358619f7270593f780ee3e247e6d833f2f2c011b32` |
| `Bandido.mra` | `Bandido.rom` | 19464 | bandido.zip, sheriff.zip | `5d9d78fc1419ce0865b33973446d08075ca24dd076b376191ec67eb1999ed771` |

## Qualification

The emitted recipes match the released builder XML and exact APF slot size. Where a header and CRC32 footer are required, the header is the released builder configuration literal and the footer is derived from the known MAME 0.289 chip checksums and lengths or verified local output checksum. All recipes in this directory passed byte-for-byte synthetic converter tests and an actual standalone MRA converter run on the owner PC from local lawful MAME archives, matching each released ROM Builder SHA-256 and size. Only checksum/size pass results were returned; no ROM bytes were transferred. This qualifies ROM-generation parity, not new gameplay or FPGA timing.
