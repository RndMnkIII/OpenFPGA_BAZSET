# Seicross Arcade Multi — Pocket ROM assembly recipes

These MRA files describe the exact checked-in BAZSET ROM Builder manifest (`tools/rom_builder/manifest.json`), using its named and CRC-matched chip references and Pocket byte layout. No copyrighted game ROMs are provided. They are for generating files for the **Analogue Pocket**, not launching a game directly on MiSTer.

## Build locally

1. Obtain the [standalone MRA tool](https://github.com/sebdel/mra-tools-c) for your platform, and place your own lawfully sourced, matching MAME ZIPs in a local directory. Use the required archives listed below; split sets may need the parent ZIP.
2. Run `mra -z "/path/to/mame/zips" -o "/path/to/temporary/output.rom" "/path/to/recipe.mra"` using the actual output filename and recipe from the table. Use a new empty temporary output directory, not the SD card. The explicit output name is needed because some converter versions truncate automatically generated names.
3. **Verify the exact size and SHA-256 below before copying** (e.g. `sha256sum` on Linux, `shasum -a 256` on macOS, or `Get-FileHash -Algorithm SHA256` in PowerShell). Some MRA converters fall back to matching by filename when a CRC does not match or emit truncated output without a nonzero status; do not trust an exit code alone.
4. Copy the verified `.rom` to `Assets/seicross/bazset.Seicross/roms/` on the Pocket SD card, using the exact output filename from the table. Do not overwrite an existing file unless verified.

The original Windows GUI ROM Builder remains supported. The standalone MRA converter was exercised against a synthetic fixture for each recipe here and compared byte-for-byte to the checked-in C# assembly algorithm. Each recipe was then converted independently using lawful owner-local MAME archives on the owner’s PC: **5/5 outputs matched the exact published BAZSET ROM Builder size and SHA-256**. See [validation receipt](VALIDATION.json). Temporary generated ROMs were removed locally; no game ROM data was transferred or uploaded. This is not a new Pocket hardware playtest.

| Recipe | Input ZIPs | Output filename | Bytes | Expected SHA-256 |
|---|---|---|---:|---|
| `seicross.mra` | `seicross.zip` | `seicross.rom` | 47428 | `ee0c0b48dbff205ce84bae10cdcd008682658189120cc02bf9f3cbafcc1fbd04` |
| `friskyt.mra` | `friskyt.zip` | `friskyt.rom` | 47428 | `0e8096ae1a44861f3a4833a6f117d7b5aaef946cc3b2a5543ba955d552ef7dbe` |
| `radrad.mra` | `radrad.zip` | `radrad.rom` | 47428 | `5b9aa4f1a12e79d5b135a1b090c7e528e3461fb0d463c38ec2f5c7cdf71a014a` |
| `sectrzon.mra` | `sectrzon.zip`, `seicross.zip` | `sectrzon.rom` | 47428 | `1d5a5c638e47988250aa0068794ec01fd0ffbd9c854b0ac7d5ac6a8655fbef5a` |
| `Radical Radial (Japan).mra` | `radradj.zip`, `radrad.zip` | `Radical Radial (Japan).rom` | 47428 | `f224793063c67e141d4b8eae7e831198d4ea3e5b8981e14ebd622ee447f53578` |

Frisky Tom includes default NVRAM initialization verified byte-for-byte against the MAME driver’s open-source initialization routine; no captured game save or game ROM is included. See [source and license](NOTICE-MAME-BSD-3-Clause.txt).

Original arcade games remain the property of their respective rights holders. Preserve all upstream license notices in the parent project.
