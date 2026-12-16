# Dragon Gun Pocket ROM builder
1. On Windows open BAZSET_Dragon_Gun_ROM_Builder.exe. Choose your own local MAME archives directory, output directory, and the US/Japan region (or Both).
2. A merged archive or split parent/clone archives can be used where the exact required dumps are present. The additional reconstructed dvi_decrypt.bin lookup must be in your archive or selected as a separate lawfully obtained local file (1,024 bytes, CRC32 2d049a30). Older archives often lack this additional table; no table or ROM download is bundled. The manager accepts a separate dvi_decrypt.bin beside the local archives.
3. Confirm ownership, then Build verified ROMs. Output files are Dragon Gun (US).rom and/or Dragon Gun (Japan).rom, each exactly 42,795,016 bytes (DGR2). Existing output files are not overwritten.
4. Copy generated files to Assets/dragngun/bazset.DragonGun/ on the Pocket SD card.
5. Launch Dragon Gun and select your ROM. Aim with direction pad; A Fire, B Bomb/Reload, L Pause, R Service Coin, Start and Select (Coin). Aim Speed and Arcade Test Mode are available.
The builder pipeline was verified locally against authenticated Q205 US and Japan images using owner's existing archives; this establishes file parity, not independent hardware tests for each region.
MRA: the included builder-input MRA describes the raw archive interleave. A generic MRA loader cannot generate the DGR2 sprite-cache permutation and DVI reconstruction. Do not directly launch it. The builder performs and verifies those transforms.
No game ROMs are shipped.
