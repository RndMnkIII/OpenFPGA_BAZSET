# CPS III Pocket MRA — P066 historical preview ONLY

These ROM-generation recipes target the **historical P066 experimental public ZIP**, using its published P025-format ROM builder contract ([manifest](../P066/rom_builder/manifest.json), [assembler](../P066/rom_builder/rom_engine.py)). They do not apply to later private/preprocessed builds. P066 was not timing closed. New Generation and Red Earth were played in private hardware testing; JoJo's Venture, 2nd Impact and JoJo's Bizarre Adventure are unqualified. Third Strike is not offered by this historical builder and therefore has no MRA. None of these recipes is a MiSTer launcher or a claim of gameplay qualification.

The recipes use only loader configuration headers, references to user-supplied BIOS/SIMM members, and byte interleaving; no actual game ROM data is included. The existing builder remains available.

Use [sebdel/mra-tools-c](https://github.com/sebdel/mra-tools-c) (`mra`; tested from source commit `1452b094a438bcb88405905772f6a87d54bd5e56`). Put your own lawful exact MAME archives together in a directory; use a fresh temporary build directory on your computer, **not** the Pocket SD card. Example for New Generation:

```sh
mkdir -p mra-output
mra -z "/path/to/owned/rom-zips" -o "mra-output/Street Fighter III - New Generation (Asia NO CD).rom" sfiiin.mra
sha256sum "mra-output/Street Fighter III - New Generation (Asia NO CD).rom"
```

Use the exact file names and sizes below. Compare each output against its SHA-256 from the published builder manifest (e.g. `shasum -a 256` on macOS or `Get-FileHash -Algorithm SHA256` in PowerShell). If any checksum or size differs, discard the output; do not copy to Pocket. The MRA tool can generate partial files while returning success, so validation is mandatory.

| MRA | Own archives | Output filename | Size (bytes) | Published expected SHA-256 |
|---|---|---|---:|---|
| `sfiiin.mra` | `sfiiin.zip`, `sfiii.zip` | `Street Fighter III - New Generation (Asia NO CD).rom` | 46,661,664 | `613c14a4d25eb769b9f6d0c5a82231495af0aab47791b6dc0ce602fb795b0e92` |
| `redearthn.mra` | `redearthn.zip`, `redearth.zip` | `Red Earth (Asia NO CD).rom` | 46,661,664 | `ab09eff3feb8a2e438d7756dbdee8a73f1876ebdd3f4711c97a836b9c689e796` |
| `jojon.mra` | `jojon.zip`, `jojo.zip` | `JoJo's Venture (Asia NO CD).rom` | 55,050,272 | `86bccb1e37881245b6e6b29f3c6bc4c98995736d003425140c29c1fa9d22b1b0` |
| `sfiii2n.mra` | `sfiii2n.zip`, `sfiii2.zip` | `Street Fighter III - 2nd Impact (Asia NO CD).rom` | 67,633,184 | `9cdb38e2fb02405630ea2e51296c6aee1f699e96ce8045d3b4028e476c524229` |
| `jojoba.mra` | `jojoba.zip` | `JoJo's Bizarre Adventure (Europe NO CD).rom` | 67,633,184 | `4bde77ca3af1915672dcf1815891c6df298b3874ee147e61f095cf552e00ab21` |


After verification, copy the generated asset to `Assets/cps3/common/` on your Pocket SD card. Never distribute generated game ROMs.

**Qualification:** all five recipes were run through the actual standalone MRA tool with synthetic chips, including split parent/clone ZIP inputs. All five produced the same full byte stream as the published Python builder using synthetic chip CRC/SHA-1 pins and synthetic output checksums. On 2026-12-15, the pinned Windows standalone MRA executable and published Python builder also produced byte-for-byte identical results on all five variants using the owner’s local lawful archives; every size and published expected SHA-256 above matched. Temporary generated files were removed and no ROM data transferred or uploaded. This qualifies the P066 ROM assembly, not its hardware gameplay; existing historical preview caveats remain unchanged.
