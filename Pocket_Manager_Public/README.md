# BAZSET Pocket Manager

Windows x64 | v0.1.5.4

[Download application](https://github.com/bazset/OpenFPGA_BAZSET/releases/download/pocket-manager-public-v0.1.5.4/BAZSET_Pocket_Manager.zip) · [Release and source](https://github.com/bazset/OpenFPGA_BAZSET/releases/tag/pocket-manager-public-v0.1.5.4) · [Setup guide and screenshots](https://bazset.github.io/OpenFPGA_BAZSET/pocket-manager/)

Install, update and verify official BAZSET cores; convert your own lawfully obtained local ROM ZIPs. No game-file downloading, third-party core installer or game ROMs included. The local authorization agreement is recorded locally.

## Import external MRA files (new in v0.1.5)

Select **MRA Import** in the left sidebar. Browse for individual MRA files, select a folder including subfolders, or drag them into the list. The list is remembered locally. Select your own MAME ZIP folder and an export folder, then choose **Build ROMs**.

The importer processes explicitly referenced ZIP alternatives (including split-set parent ZIPs where specified), parts, CRC32, declared MD5, slices, repeats, common interleave maps and replacement/XOR patches. Separate ROM indices are exported separately, not silently combined. Existing exports are never overwritten; missing or mismatched inputs and unsupported instructions are reported. Only exact size and SHA-256 matches are identified as compatible with the BAZSET catalogue. Other exports remain unverified for Pocket. No core is installed, no SD card is modified automatically, and no game-file retrieval is performed. A MiSTer MRA is not automatically a Pocket-compatible layout. Addressed streams, explicit input-width maps, unusual layouts, and images over 128 MiB need a reviewed converter.

The 16 synthetic MRA regression checks passed on Windows x64. Real MAME 0.289 collections and physical Pocket playback have not yet been tested. Run tests/run-mra-tests.ps1 to repeat the fixtures.
## Verify an existing collection

Verify is read-only. It recognizes matching ROM contents under supported legacy filenames and case variants, and accepts authentic original APF metadata as well as the renamed version. Absent or incompatible ROMs, changed or missing APF files, filename/reference warnings and actual scan errors are reported separately. Source MAME ZIP-name checks are advisory; Verify does not build ROMs or validate the contents of a split set. Use Install/Repair for conversion or naming migration when needed. Detailed logs are available under **Settings > Open activity logs**.

v0.1.3 passed synthetic verification regression fixtures and public update extraction; physical Pocket and complete MAME 0.289 split-set conversion tests remain outstanding.

## Universal marquee gallery

My Pocket lists each installed core separately, including third-party, manually installed, shared-platform and unreadable-metadata entries. Only the BAZSET collection is available for installation and ROM conversion. Removing a selected core retains a verified local backup and protects shared assets and saves.

Browse every platform detected on your SD card, including non-BAZSET cores. Gallery thumbnails and all choices use the Pocket's 521 × 165 grayscale format. Click an available image to apply it immediately, or import your own image. Artwork is backed up locally before replacement. Missing, invalid, or generic Jotego artwork is clearly indicated. Returning from the chooser preserves gallery scroll. Generated title cards are no longer offered. Original arcade marquee sources are linked where verified, and user-imported images remain supported. No existing card artwork is automatically overwritten. The artwork-only index links to the upstream repositories below; availability varies per platform. Custom imports and cached art work offline. Shared platform art affects all cores using that platform. Select a core explicitly when removing cores and exclusive assets; backups, saves and shared assets are protected.

Artwork sources (external art only; rights remain with the respective owners):
- https://github.com/Shissa43/Analogue-Pocket-Platform-Art
- https://github.com/Skyyblaze/Hyperdimension-Pocket-Core-Art
- https://github.com/dyreschlock/pocket-platform-images
- https://github.com/syltendo/pocket-platform-images
- https://github.com/terminator2k2/Analogue-Pocket-Core-Art

## Build and verification

Run build_public.ps1 using the 64-bit Windows .NET Framework compiler and PowerShell. The internal executable and source directory retain their original identifiers for compatible in-place updates. The fresh download uses BAZSET_Pocket_Manager.exe. See upstream-licenses/ and theme/PROVENANCE.txt for converter and artwork attribution.

The existing conversion engine was qualified across 32 released core packages and 285 game sets in PC fixtures. v0.1.2 adds verified third-party marquee discovery, native grayscale application, import and cache tests, and in-place updater compatibility. Physical SD-card/Pocket verification remains outstanding.

MRA import v0.1.5: supports assembled-image asm_md5 verification before patches. Nonzero MiSTer load addresses are retained in separate .indexN.addrXXXXXXXX.rom export filenames (no padding, automatic merge, or Pocket install). Ambiguous repeated nonzero destinations and overflow are rejected; address zero behaves like a normal transfer. Detailed per-run reports are saved under Settings > Open activity logs. 28 synthetic checks passed; third-party Pocket compatibility and full real-archive conversion remain unverified.


Pocket Manager v0.1.5.1: released packages are shown first; experimental and non-installable development tiles are separated at the bottom. Experimental installation remains opt-in. Original arcade marquee links for confirmed platforms are downloaded on demand and converted locally to native 521 x 165 grayscale; cached choices work offline. Third-party marquee files are not redistributed. Corrected native BAZSET artwork is bundled. Missing color artwork is retried regardless of catalogue timestamp.


Pocket Manager v0.1.5.2: improved header layout and updater button, unified sidebar buttons with icons, Settings last, and Allow experimental BAZSET package downloads instead of a visibility toggle. All 43 catalogue color marquees audited at exact 521:165 proportions and the tiles no longer letterbox; original logo backgrounds are retained. Native Pocket images are unchanged from the verified v0.1.5.1 release.

Exact-name gallery aliases support older and sideloaded platform titles without assuming platform IDs. Missing artwork is previewed from verified indexed sources; nothing is written to the SD until a choice is applied. Game-logo crops are from the original title graphics, not generated title cards. The Gaelco collection offers actual supported game marquees, and the Guts n Glory prototype community marquee is labeled with unverified origin.
