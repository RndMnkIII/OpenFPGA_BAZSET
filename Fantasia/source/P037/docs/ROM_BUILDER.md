# EXPRO02 Pocket ROM builder — P002

Development candidate only. The builder is functional and verified against the B96
MiSTer source/ROM layout; the Pocket FPGA core itself is not yet fitted or
hardware-verified.

## User workflow

1. Supply your own local MAME ROM ZIPs. There are no games or download features
   in this builder.
2. Run `tools/rom_builder_gui.cmd` on Windows (requires Python 3 with Tcl/Tk).
   Select the local ROM folder and the output folder on your SD card,
   `Assets/expro02/common`. Create this directory if it does not yet exist.
3. Select one or more games, then **Build selected**. The generated filenames
   are their full game titles with `.bin` extensions. The eventual
   `bazset.EXPRO02` Pocket core will load these assets from slot ID 0.
4. The current P002 build is not installable. Do not try booting an asset without
   a validated Pocket FPGA build.

CLI equivalent (from the P002 root):

```text
python tools/rom_builder.py --list
python tools/rom_builder.py --rom-dir X:\MAME\roms --out-dir X:\PocketAssets fantasia fantsy95
python tools/rom_builder.py --rom-dir X:\MAME\roms --out-dir X:\PocketAssets --all
python tools/rom_builder.py --rom-dir X:\MAME\roms --verify-only --all
```

Output paths already present are not replaced unless `--overwrite` is set
(or the GUI confirms replacement). Each successful asset is written to a
temporary file, checked for its exact final size, and atomically renamed.
The GUI runs builds on a background thread and will not terminate an active
build on close. It accepts no URLs or remote data.

The following 13 local merged parent/fallback archives provided complete
coverage of the 34 variants in the owner-ROM parity test. Split ROM sets may
require corresponding clone archives too.

```
fantasia.zip  fantsia2.zip  galpanic.zip  galsnew.zip  missw02.zip
missw96.zip   newfant.zip   pgalvip.zip   smissw.zip   supmodel.zip
supmodl2.zip  wownfant.zip  zipzap.zip
```

## EXP2 asset format

All 34 MRA variants / nine board modes use a fixed 16-byte header followed
by an exact 0xB00000-byte B96 MRA index-0 image; total 0xB00010 bytes
(11,534,352). APF slot ID 0, extension `.bin`.

| File offset | Bytes | Meaning |
| -- | --: | -- |
| 0x00 | 4 | ASCII EXP2 |
| 0x04 | 1 | Unmodified B96 MRA index-1 metadata selector; low nibble board mode 0–8 |
| 0x05 | 1 | Container version 1 |
| 0x06 | 2 | Reserved zero |
| 0x08 | 4 | Big-endian payload size 0x00B00000 |
| 0x0C | 4 | Reserved zero |
| 0x10 | 0x500000 | Main/bitmap ROM bytes |
| 0x500010 | 0x200000 | Sprite ROM bytes |
| 0x700010 | 0x200000 | OKI sample ROM bytes |
| 0x900010 | 0x200000 | VIEW2 raw graphics |

Preserve file byte order: MRA masks 0001/0010 select even/odd bytes.
The full-width MRA map 12 swaps consecutive bytes; map 21 is identity.
Padding follows each MRA's literal FF repeat length. The parser and original
B96 downloader handle their own halfword transformation. Do not swap the
container a second time.

The tool checks the SHA-256 of every MRA against `docs/COMPATIBILITY_TARGETS.json`.
It identifies each local chip part by declared CRC, prioritizing archives in
the MRA's list (including declared parent archives) and tolerates alternate
names/merged ZIP subfolders. It validates decoded CRC/length, expected final
payload size and metadata. Unknown XML layouts are rejected. ZIP archives
are not unpacked to disk, and unlisted archives are not searched.

MRA files, catalog and tools are relative to P002 root. For eventual public
packaging, retain these relative paths and the applicable license/provenance:
`tools/{rom_builder.py,rom_builder_gui.py,rom_builder_gui.cmd}`,
`reference/B96/mra/*.mra`, and `docs/COMPATIBILITY_TARGETS.json`.
No original game ROMs should be included.

## Verification ledger

- `verification/rom_builder_synthetic.log`: eight tests passed; synthetic
  merged and split layouts, CRC corruption, absent ZIP, required mapping,
  unknown XML, odd/unbalanced part lengths, header, exact output size,
  overwrite safeguards and all 34 locked catalog entries.
- `verification/rom_builder_owner_verify_retry.log`: 34/34 actual B96 MRA
  layouts rebuilt from the owner's local ROM set, no game data saved.
  The first attempt (preserved in `rom_builder_owner_verify.log`) rejected
  eight sets using output-only 16-bit map 12. The corrected implementation
  accepts this precise syntax, without relaxing other lane mapping checks.
- `verification/rom_builder_parity.log`: 34/34 byte-for-byte comparisons
  across all four memory regions against pre-existing independent
  MAME-source-derived simulator images in the MiSTer project. Zero ROM binary
  outputs were emitted by the test.
- `verification/rom_builder_parent_only_parity.log`: repeated the full
  parity checks using only the 13 listed merged parent/fallback archives;
  all 34/34 passed byte-for-byte again.
- Python 3 source compilation and Tk 8.6 imports passed. GUI has not been
  interactively exercised on a physical display and a standalone executable
  has not yet been generated. This is not a Pocket boot or SPI-loading test.

Reproduce synthetic tests:

```text
python verification/rom_builder_test.py
```

Reproduce read-only parity with independently generated B96 simulator images:

```text
python verification/rom_builder_parity.py --rom-dir <local-rom-dir> --reference-dir <b96-sim-romsets> --parent-only
```

Future release tasks: confirm APF slot integration and the native orientation/
DIP preset mapping; perform real on-device ROM load tests and GUI interaction
tests; bundle a Windows executable only when the Pocket core is ready.
