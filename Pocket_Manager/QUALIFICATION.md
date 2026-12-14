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

## v0.3.3 qualification — 2026-12-13
- Public catalogue: 32 released packages / 285 verified game recipes; 2 opt-in previews / 9 additional verified conversions. Full manager install of both previews used published ROM-free archives and local MAME ZIPs: 9/9 exact outputs, 0 errors. No gameplay qualification asserted for previews.
- Actual Windows application UI: alphabetical default, release date sorts, card selection, preview individual-only opt-in, update/discovery and filters passed UI regression. Responsive sizing and compact window screenshots generated. Library UI search and listing passed.
- Folder persistence: saved both paths, removed simulated SD folder and checked remembered path, passed. Application update extracts verified ZIP into temporary storage only, replaces the original application folder using verified copies and rollback backups, and checks the new UI startup before deleting temporary files. No persistent version slots.
- Community Library live v2 feed: 510 indexed entries (476 non-BAZSET, 456 eligible direct downloads); actual Atari VCS (2600) and The Combatribes downloaded official developer packages and installed into disposable SD fixture. Atari app used declared .rev and Chip32 binary, removal tested with backup. Community ROM/BIOS conversion not claimed.

- In-place update regression: extracted actual v0.3.2 ZIP in one disposable folder, staged new package under Windows TEMP, replaced executable and assets in the original folder, confirmed assembly 0.3.3.0 and preserved a user-created text file. No persistent version folder created. Missing-ROM regression: Bonze Adventure and Jigoku Meguri with empty MAME folder reported exact expected bonzeadv.zip, jigkmgri.zip and cchip.zip, zero bogus ROMs generated.

## v0.3.4 cleanup qualification
Actual v0.3.3 worker installed v0.3.4 in its exact original fixture folder, restarted the actual Windows UI, confirmed version 0.3.4.0, and the temporary staging directory was fully removed. Cleanup now runs from outside the staging directory and the restarted build schedules an independent cleanup after startup acknowledgement.

## v0.3.5 community assets qualification
- Real community package instance plan: Combatribes declares Assets/combatribes/common/combatribes.rom. Both Pupdate-compatible source indexes returned an exact matching filename (Internet Archive 4,151 index records, RetroDriven 4,977); commercial game payload was not fetched for qualification.
- Local offline synthetic fixture: exact MD5/size matched one file, mismatched file rejected; license and save slots omitted from the plan; no network required.
- Online Internet Archive end-to-end test used a non-game public-domain LibriVox publication (190,646 bytes); downloaded exact indexed filename into disposable APF fixture and verified index digest and declared MD5/size. No game ROMs uploaded, packaged, or used as test download.
