# Sunsoft Arcade Collection — Pocket MRA recipes

Release contract: **1.0.1 (P004)**. Source: [ROM Builder manifest](../source/tools/rom_builder/manifest.json).

Use your own compatible MAME archives only. These are **Pocket ROM-generation recipes**, not MiSTer core-launch profiles. The existing Windows ROM Builder remains supported.

Install the normal ROM-free core ZIP on your Pocket first. Use a standard MRA converter (e.g. [mra-tools-c](https://github.com/mist-devel/mra-tools-c)) in an empty temporary output directory, not directly on the SD card:

```sh
mkdir -p build
mra -z "/path/to/mame/zips" -O build -o "ikki.rom" "ikki.mra"
```

For other sets, replace the output and MRA filenames above using the exact case-sensitive names in the table below. Process one recipe at a time. For split sets, keep the needed parent/child ZIPs available; the MRA combines their contents. Merged and non-merged archive selection still depends on the converter's ZIP support. Do not overwrite an existing known-good Pocket ROM unless you have a backup.

**Verify the byte count and SHA-256 below before copying**. For example, on Linux use `sha256sum build/<output.rom>`; macOS uses `shasum -a 256 build/<output.rom>`; PowerShell uses `Get-FileHash -Algorithm SHA256 build/<output.rom>`. Some MRA tools warn yet still write incomplete files when a chip is absent. A mismatch means stop and use the original builder.

Copy verified files to `Assets/ikkisunsoft/common/` on your Pocket SD card.

| MRA file | ROM output | Bytes | Required archives | Expected SHA-256 |
|---|---|---:|---|---|
| `ikki.mra` | `ikki.rom` | 176648 | ikki.zip | `6257824c9282716980c36ad53b6449eedfe8b64502ace8be6ef91c6960accb28` |
| `markham.mra` | `markham.rom` | 176648 | markham.zip | `6d4b8b2bf68a87f56d21aae678eea7eeeda1acf4900770638a1166afec62e749` |
| `strnskil.mra` | `strnskil.rom` | 176648 | strnskil.zip | `8d1310625838172234ae44939fe84f65817d48f15324d3721960bc217abebca6` |
| `banbam.mra` | `banbam.rom` | 176648 | banbam.zip | `e9ee87602012c19e5b297323cb0359e1d91ddacaea987175ea3db0a6a5c215fe` |
| `farmer.mra` | `farmer.rom` | 176648 | farmer.zip, ikki.zip | `396dd8b3c20852b2a59825cdc8bb7cd2c036855f5dee47d3a3bfe56642ca27df` |
| `guiness.mra` | `guiness.rom` | 176648 | guiness.zip, strnskil.zip | `36697e17d44e0d3a778fce72a2e793064ae1844cca96b76d6ac24c2951965099` |
| `pettanp.mra` | `pettanp.rom` | 176648 | pettanp.zip, banbam.zip | `a6bf9c67bb80dc6570d8763c83e209d02a938be3b51d901c66c6d986d153b67f` |

## Qualification

The emitted recipes match the released builder XML and exact APF slot size. Where a header and CRC32 footer are required, the header is the released builder configuration literal and the footer is derived from the known MAME 0.289 chip checksums and lengths or verified local output checksum. Six sliced-chip layouts use the footer CRC32 derived on the owner PC from the exact builder-verified payload; the full standalone recipes were then independently rerun. All recipes in this directory passed byte-for-byte synthetic converter tests and an actual standalone MRA converter run on the owner PC from local lawful MAME archives, matching each released ROM Builder SHA-256 and size. Only checksum/size pass results were returned; no ROM bytes were transferred. This qualifies ROM-generation parity, not new gameplay or FPGA timing.
