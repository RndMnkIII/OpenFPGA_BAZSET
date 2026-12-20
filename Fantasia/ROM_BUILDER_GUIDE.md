# EXPRO-02 ROM Builder

Run BAZSET_EXPRO02_ROM_Builder.exe on Windows 10/11. It is a standalone native WinForms application; no Python runtime is required.

1. Choose one of the game/revision entries.
2. Select the required MAME ZIP or a folder containing your local MAME ZIPs. The builder searches only the exact ZIP names declared for the selected variant.
3. Choose the Pocket SD root or a staging folder. The destination is always Assets/expro02/common/<game title>.bin.
4. Select Verify & Build ROM. Each chip is matched by CRC, then the EXP2 header and exact output SHA-256 are checked.
5. Existing output with different bytes is never overwritten. Choose another output folder or remove the old file yourself after backing it up.

No network, ROM download or bundled game data is used. The builder contains only the MRA source recipes, metadata, CRCs and expected output hashes.


## Offline MRA conversion (advanced)

The package includes per-set offline MRA recipes in mra/ and beside the single-slot asset directory. mra-tools-c emits the raw index-0 payload; it does not create the Pocket EXP2 container by itself. Use mra/exp2_wrap.py to read the MRA board selector, add the 16-byte EXP2 header and verify the complete 11,534,352-byte output against the locked SHA-256. Native GUI builder and independent MRA+EXP2 real-MAME-archive parity are 33/34. A temporary reference-derived fixture verifies the missw02 recipe/adapter output hash, but it is not real-ROM parity under Golden Rule 67. The exact MAME source ZIP is unavailable locally; real-ROM parity remains pending. The fixture is not distributed. See mra/README.md for exact commands and archive dependencies.


## Builder source

The native WinForms application source, embedded 34-variant recipe manifest, BAZSET logo/icon resources and Windows build script are included under ROM_BUILDER_SOURCE/. The shipped executable is standalone; no Python or Quartus is required to run it. Rebuilding the executable requires the Windows .NET Framework C# compiler / Developer Pack. The source manifest contains only recipe XML, CRCs, ZIP names and expected hashes; it contains no ROM bytes.
