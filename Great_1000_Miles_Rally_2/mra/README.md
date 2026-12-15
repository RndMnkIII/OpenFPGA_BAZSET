# Great 1000 Miles Rally 2 — MRA ROM generation (Pocket)

These ROM-free recipes express the checked-in Pocket ROM Builder's assembly steps. They are for **offline ROM generation**; they are not MiSTer core launchers and do not replace the Windows GUI builder. Supply your own legally obtained MAME ROM archives. MRA format: [MiSTer documentation](https://mister-devel.github.io/MkDocs_MiSTer/developer/mra/). Tested against the [standalone MRA tool](https://github.com/sebdel/mra-tools-c), with synthetic chip data.

| Game | MRA recipe | ZIP archive candidates | Exact Pocket output path | Bytes |
|---|---|---|---|---:|
| Great 1000 Miles Rally 2 | `gtmr2a.mra` | `gtmr2a.zip / gtmr2.zip` | `Assets/gtmr2/common/Great 1000 Miles Rally 2.rom` | 43,122,688 |
| Great 1000 Miles Rally 2 (USA) | `gtmr2u.mra` | `gtmr2u.zip / gtmr2.zip` | `Assets/gtmr2/common/Great 1000 Miles Rally 2 (USA).rom` | 43,122,688 |

Use the matching archive(s) from the MAME 0.289 set. Parent/clone archive files may be merged or split as indicated above, provided the required CRCs are present. Build into a **temporary output folder** with the standalone MRA tool, then verify and only copy the result to the Pocket SD card after verifying the exact SHA-256 (below). Example (use the appropriate MRA from the table; single quotes protect filenames with spaces):

```sh
mra -z "/path/to/your/mame/roms" -O "/path/to/temporary/output" "gtmr2a.mra"
```

The tool may name the output after the setname. Rename the verified file to the exact requested Pocket filename in the table. On Linux, use `sha256sum`; on macOS, `shasum -a 256`; on PowerShell, `Get-FileHash -Algorithm SHA256`. Do not trust the converter exit code alone: wrong or missing chips can produce an incomplete or incorrect output. Do not overwrite a known-good Pocket ROM.

## Required SHA-256 (from the existing ROM Builder manifest)

- `Great 1000 Miles Rally 2.rom`: `f9f4f41eeeaf690ee1ebbb1c21a45a8a23303952cd918dbff18ed7f5819fa280`
- `Great 1000 Miles Rally 2 (USA).rom`: `9c43581684a3881525040bd3e1fb60a18fe868c7e3d8cd900c7c0c0b8a20fee0`

## Qualification

Recipe geometry, chip CRCs/sizes and byte ordering matched the checked-in builder manifest and MAME 0.289 driver metadata. The actual standalone MRA tool produced a byte-identical output to a separate translation of the GUI-builder assembly algorithm when run against synthetic fixture ZIPs at the real chip lengths. The fixtures contain **no game ROMs** and are not distributed. On 2026-12-15 the same standalone MRA tool and the released native Windows ROM Builder were independently run against existing lawful MAME archives on the owner’s local PC. For every listed variant, both output lengths and SHA-256 matched the exact expected checksum above. Game ROMs and generated assets stayed on the local PC; test outputs were removed. Still validate your own output’s exact size and hash before installation. Existing core bitstream and native ROM Builder are unchanged.

Verified release package Git blob: `64bdf37024c3410ee9246057ac1c85f21e25e215`. Package SHA-256 before MRA integration: `72e8a1acc9453b12324643db37c842d7dd913e5376f3e0e03b286eaf9c278f47`. Native builder SHA-256 checked for this run: `221300d4574ae7796228cd5a371fbfe79550d7d7d6df013cd9b2282ba277b450`. Native `--verify-folder` mode also exercises its write/readback and overwrite safeguards. No FPGA rebuild or hardware testing is implied.
