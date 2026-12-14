# 0.3.0 private test qualification

Final compiled Windows x64 executable: 0.3.0.0 (BAZSET icon and version resources).
Prior private qualification ZIP: BAZSET_Pocket_Manager_v0.3.0_PRIVATE_TEST.zip (24,945,615 bytes, 167 entries; SHA-256 b21c731d0d30d5b91e1c4f3f3d4ee646b5809e7c2852c4fd655a624a51c32363).

Verified on temporary copies of the SD layout, not on the physical Pocket:
- All 31 catalogue packages, 262 canonical ROM paths/byte hashes and 926 total verified ROM/APF files; zero missing or errors. Two intentional legacy conflict/reference fixtures were preserved.
- All 31 installed core marquees and icons (62 art files): deliberately corrupt two art files, repair them using verified offline cache, then compare with the actual live official OpenFPGA_BAZSET release revision. Two repaired; zero live discrepancies or errors.
- Fresh Asuka install without network using an official ZIP supplied by local folder and local MAME input: five games created and verified.
- Asuka removal: all ten installed core files copied to PC backup and byte-verified before removing the exact owned tree; all other files unchanged. Offline reinstall restored exactly the original byte inventory.
- Installed version recognition: Asuka old version shows Update, Blood Warrior current version does not, Gorf newer-than-catalogue version does not.
- Valid newer catalogue fallback from local cache; deliberately malformed cache ignored in favour of bundled catalogue. All 31 embedded marquee hashes and content-addressed art files match.
- UI regression: search, selection, scroll, empty results, new-core discovery through the same catalogue apply function, new release ordering, Installed and Updates filters, update banner, standard and compact renders.
- Verified application ZIP extraction into separate version directory; invalid SHA and path traversal test archive rejected. No extracted game ROMs. The local manifest and archive are consistent.
- The preceding private qualification was completed before the public endpoint migration. Public release qualification is documented separately. New-core discovery and banner states were tested locally; physical Pocket gameplay is not a claim of these PC-side verification tests.
