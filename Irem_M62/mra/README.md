# Irem M62 — Pocket MRA recipes

Alternative to the existing BAZSET Windows ROM Builder. Use only your own matching MAME ZIPs. These XML recipes are for **offline Pocket ROM generation**, not MiSTer launcher files. No actual arcade ROM bytes are included.

Assembly source: checked-in tools/rom_builder/manifest.json. Exact payload size: 657,700 bytes. The Pocket SD-card destination is Assets/iremm62/bazset.IremM62/roms/.

Use [mra-tools-c](https://github.com/mist-devel/mra-tools-c) with a writable staging directory, not directly on your card. Generate one game at a time using the required MAME ZIPs in the same input directory:

    mra -z "/path/to/mame/roms" -o "/path/to/staging/EXACT_OUTPUT.rom" setname.mra

Replace setname.mra and EXACT_OUTPUT.rom using the table. Verify the output byte count and SHA-256 before placing that file in the SD-card destination. Linux/macOS: shasum -a 256 file.rom; Windows PowerShell: Get-FileHash file.rom -Algorithm SHA256. **Do not copy an unverified output.** The tool may return success after a missing part or fall back to matching file names. Preserve the existing ROM file if it differs.

Validation: generated recipes passed the standalone mra-tools-c against deterministic synthetic chip fixtures at the exact MAME chip lengths (and split archive layout where applicable) with byte-for-byte comparison against the released builder algorithm. Owner-local real-ROM qualification (2026-12-15): 15/15 generated ROMs matched the existing published builder SHA-256 baselines and exact output sizes using the standalone Windows mra-tools-c. Actual hardware retest was not performed; no bitstream changes. No ROM bytes were transferred.

| MRA | Exact Pocket output | ZIP archives (game / optional parent) | SHA-256 |
|---|---|---|---|
| horizon.mra | horizon.rom | horizon.zip | 662cf4f789ac65559e7cdf05adfe019588d18447984367d966481dbc55b247dd |
| kidniki.mra | kidniki.rom | kidniki.zip | 03604fa10b615985997475fa4e88f0b697165600b15a1c2886210a73b20ea906 |
| kungfum.mra | kungfum.rom | kungfum.zip | c79d2401a77543e34efc7dc618196f1e67390f6a4389a12e758004f9a5e39bdc |
| ldrun.mra | ldrun.rom | ldrun.zip | 169e09f9ec93eb6f43fd5bb0abf66968b2545b4858e734f743cd590d9f358993 |
| ldrun2.mra | ldrun2.rom | ldrun2.zip | b3493ee4d5dce85d26417658efa7132e83de0b21b73e907e047a6a5d6cf1f4a2 |
| ldrun3.mra | ldrun3.rom | ldrun3.zip | 09069735bc0ddcff91ba5beae64d65d92a11f8f8c4e30d1e7e65a6baaa02caac |
| ldrun4.mra | ldrun4.rom | ldrun4.zip | 85fc86d04dbd63b46b5a24d84cc22128e2ad12695b8290ee6f8c4dc1f8301e61 |
| spelunk2.mra | spelunk2.rom | spelunk2.zip | ceba699a2c4fcf5503d231be0c948513a34f6d61268555fdae59a17af5a9c61d |
| spelunkr.mra | spelunkr.rom | spelunkr.zip | 0c5ff7dd5b1400fb8375e3f44bc50244007f25bfca5d2c27b3bcf9683f78074c |
| battroad.mra | battroad.rom | battroad.zip | e1d5c9ad9176de4b0690dcd3230da5358f72cff418c1799567b248c57020184c |
| youjyudn.mra | youjyudn.rom | youjyudn.zip | 3518ed25d4d61e7332c7f51bee693e422d7e06d0fc4a310ddec09f160cd255a2 |
| spartanx.mra | Spartan X (Japan).rom | spartanx.zip, kungfum.zip | 949873f07654681a537162be9b30c6686695d3946598cf33c0f2a4c0abd7cd03 |
| spelunkrj.mra | Spelunker (Japan).rom | spelunkrj.zip, spelunkr.zip | 1d3e803c5f6c64ab751ff988421a361c7c55ab4d1c2dc7e639e1a95c0e50a5e9 |
| ldrun3jc.mra | Lode Runner III (Japan).rom | ldrun3jc.zip, ldrun3.zip | c5026f20bf3df7e2f1e12ea3cc25b9dbccc2839758296ad0cab72e640492129c |
| yanchamr.mra | Kaiketsu Yanchamaru (Japan).rom | yanchamr.zip, kidniki.zip | c6b57273a7410babe73d54117099db0d2d0a4fe3938c0dcab2007b796fd1930e |
