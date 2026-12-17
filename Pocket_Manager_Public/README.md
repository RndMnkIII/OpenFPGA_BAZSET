# BAZSET Pocket Manager

Windows x64 | v0.1.5

[Download application](https://github.com/bazset/OpenFPGA_BAZSET/releases/download/pocket-manager-public-v0.1.5/BAZSET_Pocket_Manager.zip) · [Release and source](https://github.com/bazset/OpenFPGA_BAZSET/releases/tag/pocket-manager-public-v0.1.5) · [Setup guide and screenshots](https://bazset.github.io/OpenFPGA_BAZSET/pocket-manager/)

Install, update and verify official BAZSET cores; convert your own lawfully obtained local ROM ZIPs. No game-file downloading, third-party core installer or game ROMs included. The local authorization agreement is recorded locally.

## Import external MRA files

Select **MRA Import** in the left sidebar. Browse for individual MRA files, select a folder including subfolders, or drag them into the list. The list is remembered locally. Select your own MAME ZIP folder and an export folder, then choose **Build ROMs**.

The importer processes explicitly referenced ZIP alternatives (including split-set parent ZIPs where specified), parts, CRC32, declared MD5 and assembled-image asm_md5 (before patches), slices, repeats, common interleave maps and replacement/XOR patches. Separate ROM indices are exported separately, not silently combined. Existing exports are never overwritten; missing or mismatched inputs and unsupported instructions are reported. Only exact size and SHA-256 matches are identified as compatible with the BAZSET catalogue. Other exports remain unverified for Pocket. No core is installed, no SD card is modified automatically, and no game-file retrieval is performed. A MiSTer MRA is not automatically a Pocket-compatible layout. Nonzero MiSTer load addresses are retained in distinct .indexN.addrXXXXXXXX.rom exports, with no padding or automatic merge. Addressed exports remain unverified for Pocket installation; ambiguous repeated destinations, unsupported maps, unusual layouts and images over 128 MiB are rejected. Detailed MRA activity logs are saved locally under **Settings > Open activity logs**.

All 28 synthetic MRA regression checks and update-payload extraction passed on Windows x64. Real MAME 0.289 collections and physical Pocket playback have not yet been tested. Run tests/run-mra-tests.ps1 to repeat the fixtures.
## Verify an existing collection

Verify is read-only. It recognizes matching ROM contents under supported legacy filenames and case variants, and accepts authentic original APF metadata as well as the renamed version. Absent or incompatible ROMs, changed or missing APF files, filename/reference warnings and actual scan errors are reported separately. Source MAME ZIP-name checks are advisory; Verify does not build ROMs or validate the contents of a split set. Use Install/Repair for conversion or naming migration when needed. Detailed logs are available under **Settings > Open activity logs**.

v0.1.3 passed synthetic verification regression fixtures and public update extraction; physical Pocket and complete MAME 0.289 split-set conversion tests remain outstanding.

## Universal marquee gallery

My Pocket lists each installed core separately, including third-party, manually installed, shared-platform and unreadable-metadata entries. Only the BAZSET collection is available for installation and ROM conversion. Removing a selected core retains a verified local backup and protects shared assets and saves.

Browse every platform detected on your SD card, including non-BAZSET cores. Gallery thumbnails and all choices use the Pocket's 521 × 165 grayscale format. Click an available image to apply it immediately, or import your own image. Artwork is backed up locally before replacement. Missing, invalid, or generic Jotego artwork is clearly indicated. Returning from the chooser preserves gallery scroll. All 94 indexed Jotego platforms have an offline original title-card alternative; 80 have at least one live verified non-JT artwork source. The other 14 title cards are not historic arcade marquees. No existing card artwork is automatically overwritten. The artwork-only index links to the upstream repositories below; availability varies per platform. Custom imports and cached art work offline. Shared platform art affects all cores using that platform. Select a core explicitly when removing cores and exclusive assets; backups, saves and shared assets are protected.

Artwork sources (external art only; rights remain with the respective owners):
- https://github.com/Shissa43/Analogue-Pocket-Platform-Art
- https://github.com/Skyyblaze/Hyperdimension-Pocket-Core-Art
- https://github.com/dyreschlock/pocket-platform-images
- https://github.com/syltendo/pocket-platform-images
- https://github.com/terminator2k2/Analogue-Pocket-Core-Art

## Build and verification

Run build_public.ps1 using the 64-bit Windows .NET Framework compiler and PowerShell. The internal executable and source directory retain their original identifiers for compatible in-place updates. The fresh download uses BAZSET_Pocket_Manager.exe. See upstream-licenses/ and theme/PROVENANCE.txt for converter and artwork attribution.

The existing conversion engine was qualified across 32 released core packages and 285 game sets in PC fixtures. v0.1.2 adds verified third-party marquee discovery, native grayscale application, import and cache tests, and in-place updater compatibility. Physical SD-card/Pocket verification remains outstanding.
