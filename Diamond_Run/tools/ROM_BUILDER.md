# Diamond Run ROM Builder
Double-click DiamondRun_ROM_Builder.exe (Windows standalone GUI). Select your own exact MAME diamrun.zip and save diamrun.rom. The builder verifies all 14 used ROM chips by CRC32 and SHA-1 and produces a 409,600-byte asset.
Place it at Assets/diamrun/common/diamrun.rom on the Pocket SD card. No game ROMs are included.
Alternatively run Python 3: python diamrun_rom_builder.py (GUI), or python diamrun_rom_builder.py path/to/diamrun.zip path/to/diamrun.rom. Use --overwrite only when replacing an existing output.
