# Sega System 1/2 — Pocket ROM assembly recipes

These recipes target the exact Pocket release format. **Do not use the archived MiSTer input profiles directly**: the Pocket builder prefixes an `S1` header, four mode bytes and two DIP-default bytes, pads the payload to 524,288 bytes, and applies certain per-set corrections.

The verified subset below can express that contract using plain MRA. The recipes are derived from the profiles included in `SegaSystem12_Pocket.zip`; expected MD5s come directly from its actual instance JSON files. Chip sizes used to compute padding are from [upstream MAME source](https://github.com/mamedev/mame/blob/master/src/mame/sega/system1.cpp) (blob `87f77b79840d10e6aa7cf3571144ab8a9fea8996`). Only user-supplied chips and transport headers/padding are referenced.

## Build locally

Use the [standalone MRA tool](https://github.com/sebdel/mra-tools-c) and your own lawful matching MAME ZIPs (including parents where noted). Run `mra -z "/path/to/mame/zips" -o "/path/to/temporary/output.rom" "/path/to/recipe.mra"` in an empty temporary folder, substituting the exact names listed below. The result must be exactly **524,296 bytes** and have the listed MD5. Verify with `md5sum` on Linux, `md5` on macOS, or `Get-FileHash -Algorithm MD5` in PowerShell before copying. Some converter versions fall back to filenames even on CRC errors, or return success with truncated output. Do not trust a successful exit status alone.

Copy only matching output to `Assets/segasys12/common/` on Pocket SD and keep its exact name. No actual arcade ROMs are provided, used for this test, or uploaded. Each emitted recipe was tested with synthetic fixture chips of the exact expected lengths against the existing builder assembly function and standalone converter. This is format qualification, not a new hardware-playtest claim.

| Recipe | Input ZIPs (split/merged fallback where needed) | Output | Expected MD5 |
|---|---|---|---|
| `brain.mra` | `brain.zip` | `brain.rom` | `b4dfd7a3b2d1532faae1cede9b759caf` |
| `chopliftu.mra` | `choplift.zip`, `chopliftu.zip` | `chopliftu.rom` | `85ed8a337fa7e8b6ddf22996a6388a2b` |
| `dakkochn.mra` | `dakkochn.zip` | `dakkochn.rom` | `ddeca396f56ef0dee5c92f5fa5b187c7` |
| `myhero.mra` | `myhero.zip` | `myhero.rom` | `1a4c35af3af6310942bd9a211cbe1964` |
| `nobb.mra` | `nob.zip`, `nobb.zip` | `nobb.rom` | `b97c1ac335ae9ade5edcae5abd8a26e5` |
| `starjacks.mra` | `starjack.zip`, `starjacks.zip` | `starjacks.rom` | `6214ebd46302b3605d9e9e24e57be20d` |
| `starjack.mra` | `starjack.zip` | `starjack.rom` | `7308d83ac1b13f2bcbf9b42880d3d7e0` |
| `tokisens.mra` | `tokisens.zip` | `tokisens.rom` | `c09557765265faa9cc8aa72cef9be041` |
| `ufosensi.mra` | `ufosensi.zip` | `ufosensi.rom` | `71f18341b6493c3daa93104eaffc7653` |
| `wbmlvcd.mra` | `wbml.zip`, `wbmlvcd.zip` | `wbmlvcd.rom` | `db7ddff43448345b387271ae341b14f4` |
| `wbml.mra` | `wbml.zip` | `wbml.rom` | `656f8f86ba7405289e86b77f4162eb7b` |
| `wbdeluxe.mra` | `wbdeluxe.zip`, `wboy.zip` | `wbdeluxe.rom` | `8fd639e579e5e41c6173822d06f4f2cf` |
| `wbmljo.mra` | `wbml.zip`, `wbmljo.zip` | `wbmljo.rom` | `d21be545999baaefe179e84938ec942d` |
| `wbmlvc.mra` | `wbml.zip`, `wbmlvc.zip` | `wbmlvc.rom` | `6db71113ffd56c7423556b21382daad7` |

## Remaining profiles

These need separate lookup-table/preprocessing qualification or inline-table provenance verification; continue using the existing BAZSET batch builder.

- `4dwarrio` — Nontrivial inline lookup table; establish non-ROM provenance before republishing.
- `bullfgt` — Nontrivial inline lookup table; establish non-ROM provenance before republishing.
- `flicky` — Nontrivial inline lookup table; establish non-ROM provenance before republishing.
- `gardia` — Nontrivial inline lookup table; establish non-ROM provenance before republishing.
- `hvymetal` — Nontrivial inline lookup table; establish non-ROM provenance before republishing.
- `imsorry` — Nontrivial inline lookup table; establish non-ROM provenance before republishing.
- `mrviking` — Nontrivial inline lookup table; establish non-ROM provenance before republishing.
- `nprinceso` — Nontrivial inline lookup table; establish non-ROM provenance before republishing.
- `pitfall2` — Nontrivial inline lookup table; establish non-ROM provenance before republishing.
- `raflesia` — Nontrivial inline lookup table; establish non-ROM provenance before republishing.
- `regulus` — Nontrivial inline lookup table; establish non-ROM provenance before republishing.
- `seganinj` — Nontrivial inline lookup table; establish non-ROM provenance before republishing.
- `sscandal` — Nontrivial inline lookup table; establish non-ROM provenance before republishing.
- `spatter` — Nontrivial inline lookup table; establish non-ROM provenance before republishing.
- `swat` — Nontrivial inline lookup table; establish non-ROM provenance before republishing.
- `teddybb` — Nontrivial inline lookup table; establish non-ROM provenance before republishing.
- `upndown` — Nontrivial inline lookup table; establish non-ROM provenance before republishing.
- `wmatch` — Nontrivial inline lookup table; establish non-ROM provenance before republishing.
- `wboy` — Nontrivial inline lookup table; establish non-ROM provenance before republishing.
- `flickya` — Nontrivial inline lookup table; establish non-ROM provenance before republishing.
- `flickyo` — Pocket-specific decryption/lookup-table replacement required; use the existing builder.
- `flickys1` — Pocket-specific decryption/lookup-table replacement required; use the existing builder.
- `flickys2` — Pocket-specific decryption/lookup-table replacement required; use the existing builder.
- `flickyup` — Pocket-specific decryption/lookup-table replacement required; use the existing builder.
- `gardiab` — Pocket-specific decryption/lookup-table replacement required; use the existing builder.
- `imsorryj` — Nontrivial inline lookup table; establish non-ROM provenance before republishing.
- `mrvikingj` — Nontrivial inline lookup table; establish non-ROM provenance before republishing.
- `myherobl` — Pocket-specific decryption/lookup-table replacement required; use the existing builder.
- `ninja` — Nontrivial inline lookup table; establish non-ROM provenance before republishing.
- `pitfall2a` — Nontrivial inline lookup table; establish non-ROM provenance before republishing.
- `pitfall2u` — Pocket-specific decryption/lookup-table replacement required; use the existing builder.
- `raflesiau` — Pocket-specific decryption/lookup-table replacement required; use the existing builder.
- `reguluso` — Nontrivial inline lookup table; establish non-ROM provenance before republishing.
- `regulusu` — Pocket-specific decryption/lookup-table replacement required; use the existing builder.
- `spattera` — Pocket-specific decryption/lookup-table replacement required; use the existing builder.
- `ssanchan` — Nontrivial inline lookup table; establish non-ROM provenance before republishing.
- `teddybbo` — Nontrivial inline lookup table; establish non-ROM provenance before republishing.
- `thetogyu` — Pocket-specific decryption/lookup-table replacement required; use the existing builder.
- `tokisensa` — Pocket-specific decryption/lookup-table replacement required; use the existing builder.
- `upndownu` — Pocket-specific decryption/lookup-table replacement required; use the existing builder.
- `wboy2` — Pocket-specific decryption/lookup-table replacement required; use the existing builder.
- `wboy3` — Pocket-specific decryption/lookup-table replacement required; use the existing builder.
- `wboy4` — Pocket-specific decryption/lookup-table replacement required; use the existing builder.
- `wboyo` — Pocket-specific decryption/lookup-table replacement required; use the existing builder.
- `wboyu` — Pocket-specific decryption/lookup-table replacement required; use the existing builder.

Original arcade games and trademarks belong to their respective rights holders. Preserve the parent project notices and licenses.
