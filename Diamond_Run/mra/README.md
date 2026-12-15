# Diamond Run Pocket MRA

This ROM-only MRA describes the public BAZSET 1.0.0 (P001) Pocket asset stream, derived from [the published builder](../tools/diamrun_rom_builder.py) and checked against its APF data size and instance filename. It is **not** a MiSTer launcher and contains no original ROM data. The 14 pins are referenced by ZIP member and CRC; padding is constant hardware-layout data. The original GUI builder remains available.

Use [sebdel/mra-tools-c](https://github.com/sebdel/mra-tools-c) (`mra`; tested from source commit `1452b094a438bcb88405905772f6a87d54bd5e56`). Supply your own exact MAME `diamrun.zip`, and generate into a fresh temporary directory on your computer, not directly onto your Pocket:

```sh
mkdir -p mra-output
mra -z "/path/to/owned/rom-zips" -o mra-output/diamrun.rom diamrun.mra
```

The output must be **409,600 bytes** and have SHA-256 `bd84ddc8b357859b1482eecef84b1f0e9bfc65ff5fe82cfc008b3c89e361ff9c` (confirmed 2026-12-15 using the owner's local lawful archive and published builder). For full input CRC/SHA-1 checking and exact byte comparison, independently generate a reference with the repository's Python builder (Python 3):

```sh
python ../tools/diamrun_rom_builder.py "/path/to/owned/rom-zips/diamrun.zip" mra-output/reference.rom
python -c "from pathlib import Path; assert Path('mra-output/diamrun.rom').read_bytes() == Path('mra-output/reference.rom').read_bytes(), 'ROM mismatch'"
```

Only after successful verification, copy `diamrun.rom` to `Assets/diamrun/common/diamrun.rom` on your Pocket SD card. Some generic MRA tools can report missing parts yet leave incomplete files, so do not rely on exit status alone. Never distribute the generated ROM.

**Qualification:** an actual standalone MRA invocation and the released Python builder produced byte-for-byte identical complete output from synthetic ZIP fixtures with matching synthetic chip CRC/SHA-1 pins (409,600 bytes including all padding spans). On 2026-12-15, the pinned Windows standalone MRA executable and published Python builder also passed a byte-for-byte comparison using the owner’s local lawful game archive: 409,600 bytes and the expected SHA-256 above. Temporary generated files were removed. No original ROM data was transferred or uploaded. No new hardware gameplay test was performed.
