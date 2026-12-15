# Blood Warrior — MRA ROM generation (Pocket)

These ROM-free recipes express the checked-in Pocket ROM Builder's assembly steps. They are for **offline ROM generation**; they are not MiSTer core launchers and do not replace the Windows GUI builder. Supply your own legally obtained MAME ROM archives. MRA format: [MiSTer documentation](https://mister-devel.github.io/MkDocs_MiSTer/developer/mra/). Tested against the [standalone MRA tool](https://github.com/sebdel/mra-tools-c), with synthetic chip data.

| Game | MRA recipe | ZIP archive candidates | Exact Pocket output path | Bytes |
|---|---|---|---|---:|
| Blood Warrior (World) | `bloodwar.mra` | `bloodwar.zip` | `Assets/bloodwar/common/Blood Warrior (World).rom` | 36,831,232 |
| Oedo Fight (Japan) | `oedfight.mra` | `oedfight.zip / bloodwar.zip` | `Assets/bloodwar/common/Oedo Fight (Japan).rom` | 36,831,232 |

Use the matching archive(s) from the MAME 0.289 set. Parent/clone archive files may be merged or split as indicated above, provided the required CRCs are present. Build into a **temporary output folder** with the standalone MRA tool, then verify and only copy the result to the Pocket SD card after verifying the exact SHA-256 (below). Example (use the appropriate MRA from the table; single quotes protect filenames with spaces):

```sh
mra -z "/path/to/your/mame/roms" -O "/path/to/temporary/output" "bloodwar.mra"
```

The tool may name the output after the setname. Rename the verified file to the exact requested Pocket filename in the table. On Linux, use `sha256sum`; on macOS, `shasum -a 256`; on PowerShell, `Get-FileHash -Algorithm SHA256`. Do not trust the converter exit code alone: wrong or missing chips can produce an incomplete or incorrect output. Do not overwrite a known-good Pocket ROM.

## Required SHA-256 (from the existing ROM Builder manifest)

- `Blood Warrior (World).rom`: `943b9916362fc3468717b1429fa417a166afb9a0d6d15b049c00e9a0f9f07fbd`
- `Oedo Fight (Japan).rom`: `2932c513e809d1d4e1cc7be40da03f6e8a307c071a193bbdba886cf93ccaf3a0`

## Qualification

Recipe geometry, chip CRCs/sizes and byte ordering matched the checked-in builder manifest and MAME 0.289 driver metadata. The actual standalone MRA tool produced a byte-identical output to a separate translation of the GUI-builder assembly algorithm when run against synthetic fixture ZIPs at the real chip lengths. The fixtures contain **no game ROMs** and are not distributed. We have not run the converter on your actual game ROM archives in this audit; validate the exact output size and hash before installation. Existing core bitstream and native ROM Builder are unchanged.

The native builder also checks the MAME Toybox descriptor source; this is a read-only input validation, not a byte transformation. The MRA alternate does not repeat that source-code check: the exact expected output SHA-256 above is mandatory.
