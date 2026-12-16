# Bonk's Adventure — MRA ROM generation (Pocket)

These ROM-free recipes express the checked-in Pocket ROM Builder's assembly steps. They are for **offline ROM generation**; they are not MiSTer core launchers and do not replace the Windows GUI builder. Supply your own legally obtained MAME ROM archives. MRA format: [MiSTer documentation](https://mister-devel.github.io/MkDocs_MiSTer/developer/mra/). Tested against the [standalone MRA tool](https://github.com/sebdel/mra-tools-c), with synthetic chip data.

| Game | MRA recipe | ZIP archive candidates | Exact Pocket output path | Bytes |
|---|---|---|---|---:|
| Bonk's Adventure (World) | `bonkadv.mra` | `bonkadv.zip` | `Assets/bonkadv/common/bonkadv.rom` | 14,811,136 |

Use the matching archive(s) from the MAME 0.289 set. Parent/clone archive files may be merged or split as indicated above, provided the required CRCs are present. Build into a **temporary output folder** with the standalone MRA tool, then verify and only copy the result to the Pocket SD card after verifying the exact SHA-256 (below). Example (use the appropriate MRA from the table; single quotes protect filenames with spaces):

```sh
mra -z "/path/to/your/mame/roms" -O "/path/to/temporary/output" "bonkadv.mra"
```

The tool may name the output after the setname. Rename the verified file to the exact requested Pocket filename in the table. On Linux, use `sha256sum`; on macOS, `shasum -a 256`; on PowerShell, `Get-FileHash -Algorithm SHA256`. Do not trust the converter exit code alone: wrong or missing chips can produce an incomplete or incorrect output. Do not overwrite a known-good Pocket ROM.

## Required SHA-256 (from the existing ROM Builder manifest)

- `bonkadv.rom`: `bf72c67db17b890a0443d2ef538c02ca446b42c408abd5133de1b7bb58b40048`

## Qualification

Recipe geometry, chip CRCs/sizes and byte ordering matched the checked-in builder manifest and MAME 0.289 driver metadata. The actual standalone MRA tool produced a byte-identical output to a separate translation of the GUI-builder assembly algorithm when run against synthetic fixture ZIPs at the real chip lengths. The fixtures contain **no game ROMs** and are not distributed. On 2026-12-15 the same standalone MRA tool and the released native Windows ROM Builder were independently run against existing lawful MAME archives on the owner’s local PC. For every listed variant, both output lengths and SHA-256 matched the exact expected checksum above. Game ROMs and generated assets stayed on the local PC; test outputs were removed. Still validate your own output’s exact size and hash before installation. Existing core bitstream and native ROM Builder are unchanged.

Verified release package Git blob: `91a01a68bb834eb9b91ac7e81c3da6677fbd3f4a`. Package SHA-256 before MRA integration: `60a79e79f6bfc3de05e686deb1993a97b7e369e3621de91b21966c01a71d3671`. Native builder SHA-256 checked for this run: `4243a1c73d6f31aafcba3cb8b596f3513c477f33bd4c687854e4d90842d9d1f8`. Native `--verify-folder` mode also exercises its write/readback and overwrite safeguards. No FPGA rebuild or hardware testing is implied.
