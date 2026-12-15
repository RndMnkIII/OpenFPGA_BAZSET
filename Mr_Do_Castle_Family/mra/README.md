# Universal Do! Castle Family — Pocket MRA recipes

Release contract: **B01 RC (P005)**. Source: [ROM Builder manifest](../tools/rom_builder/manifest.json).

Use your own compatible MAME archives only. These are **Pocket ROM-generation recipes**, not MiSTer core-launch profiles. The existing Windows ROM Builder remains supported.

Install the normal ROM-free core ZIP on your Pocket first. Use a standard MRA converter (e.g. [mra-tools-c](https://github.com/mist-devel/mra-tools-c)) in an empty temporary output directory, not directly on the SD card:

```sh
mkdir -p build
mra -z "/path/to/mame/zips" -O build -o "asoccer.rom" "asoccer.mra"
```

For other sets, replace the output and MRA filenames above using the exact case-sensitive names in the table below. Process one recipe at a time. For split sets, keep the needed parent/child ZIPs available; the MRA combines their contents. Merged and non-merged archive selection still depends on the converter's ZIP support. Do not overwrite an existing known-good Pocket ROM unless you have a backup.

**Verify the byte count and SHA-256 below before copying**. For example, on Linux use `sha256sum build/<output.rom>`; macOS uses `shasum -a 256 build/<output.rom>`; PowerShell uses `Get-FileHash -Algorithm SHA256 build/<output.rom>`. Some MRA tools warn yet still write incomplete files when a chip is absent. A mismatch means stop and use the original builder.

Copy verified files to `Assets/docastlefamily/common/` on your Pocket SD card.

| MRA file | ROM output | Bytes | Required archives | Expected SHA-256 |
|---|---|---:|---|---|
| `asoccer.mra` | `asoccer.rom` | 295944 | idsoccer.zip, asoccer.zip | `e2ea0dd675b856aca050bed69f920c77df26c2db9f91fbce5cb79ea4f7d805b0` |
| `dorunrun.mra` | `dorunrun.rom` | 295944 | dorunrun.zip | `3e4eeedde0f695ab51707d7da87707de4b70f3d2efb7a5ec279d5476a2e083c4` |
| `idsoccer.mra` | `idsoccer.rom` | 295944 | idsoccer.zip | `ccde2b1f6ad6eb10fc3adae015400404834040ce37646237a6355b69e12a6ac0` |
| `jjack.mra` | `jjack.rom` | 295944 | jjack.zip | `4e53d93ab30579062655a59d1fe94564daacdb348c6bbe396f34e750eb42e6a1` |
| `kickridr.mra` | `kickridr.rom` | 295944 | kickridr.zip | `223db78cb070a53440d2d23c92a921044db6c996bdf5d04f78212330b84a3065` |
| `douni.mra` | `douni.rom` | 295944 | docastle.zip, douni.zip | `eda5a7044a50baa70eef3a565b50a47f9489af81f31999f44bb4d33ffe03a823` |
| `docastle.mra` | `docastle.rom` | 295944 | docastle.zip | `34f2fcda096e0262be11d29922500c71e1cf2be04942d80b96c62bfa3396933b` |
| `dowild.mra` | `dowild.rom` | 295944 | dowild.zip | `ea54cdea72799622c48a3da00d3dd2a5f28901774e5cea0d20df44f82b363979` |
| `spiero.mra` | `spiero.rom` | 295944 | dorunrun.zip, spiero.zip | `8e3be6d0d2876e6b889a2cbce40676680ae859ace4cc62cbe8046cd92989a80f` |

## Qualification

The emitted recipes match the released builder XML and exact APF slot size. Where a header and CRC32 footer are required, the header is the released builder configuration literal and the footer is derived from the known MAME 0.289 chip checksums and lengths or verified local output checksum. All recipes in this directory passed byte-for-byte synthetic converter tests and an actual standalone MRA converter run on the owner PC from local lawful MAME archives, matching each released ROM Builder SHA-256 and size. Only checksum/size pass results were returned; no ROM bytes were transferred. This qualifies ROM-generation parity, not new gameplay or FPGA timing.
