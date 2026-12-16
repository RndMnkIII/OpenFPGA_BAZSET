# BAZSET Pocket Manager

Windows x64 | v0.1.3

[Download application](https://github.com/bazset/OpenFPGA_BAZSET/releases/download/pocket-manager-public-v0.1.3/BAZSET_Pocket_Manager.zip) · [Release and source](https://github.com/bazset/OpenFPGA_BAZSET/releases/tag/pocket-manager-public-v0.1.3) · [Setup guide and screenshots](https://bazset.github.io/OpenFPGA_BAZSET/pocket-manager/)

Install, update and verify official BAZSET cores; convert your own lawfully obtained local ROM ZIPs. No game-file downloading, third-party core installer or game ROMs included. The local authorization agreement is recorded locally.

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
