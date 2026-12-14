# BAZSET Pocket Manager v0.4.5 — Windows public preview

[**Download for Windows**](https://github.com/bazset/OpenFPGA_BAZSET/releases/download/pocket-manager-v0.4.5/BAZSET_Pocket_Manager.zip) · [Open Arcade](https://bazset.github.io/OpenFPGA_BAZSET/pocket-manager/) · [Release history](https://github.com/bazset/OpenFPGA_BAZSET/releases)

A free portable manager for Analogue Pocket openFPGA collections. Windows 10/11 (64-bit), .NET Framework 4.5+. No Quartus, Python or installer needed to run. No game ROMs are included.

![BAZSET Pocket Manager collection](../docs/assets/pocket-manager/windows-preview.png)

## What's new in 0.4.5

- Redesigned navigation: Overview, BAZSET Collection, OpenFPGA Library, Marquee Gallery, My Pocket, SD Profiles, Downloads and Settings.
- **Five active community core workers**, up to **12 concurrent network file transfers**, two card verification readers and one serialized verified game-file writer; a separate missing-file lane avoids waiting for large existing ROM checks. Package prefetch, bounded queues, retries, request deadlines and safe cancellation. Actual speed depends on the server, card and reader.
- Total and per-batch progress, elapsed time, approximate ETA, separate network and SD verification rates, animated activity indicator, persistent logs and safe stop.
- Reuse verified unchanged files using per-volume checksum receipts (length, timestamp and expected checksum); changed or unverified files are checked again. This is not a substitute for a complete checksum rescan after suspected card corruption.
- **Repair SD** in the OpenFPGA Library finds missing/invalid required named assets and repairs them from the configured permitted source. Unsupported, source-missing and manual files are reported, not silently called ready.
- Browse the collection and compact marquee gallery during background jobs without corrupting their visual theme or interrupting the queue. Artwork writes unlock when other card writes finish.
- Real game art is distinguished from the known shared Jotego placeholder. Choose Needs game art to find gaps; import a personal image, automatically fit it to native 521×165 grayscale, and reuse it offline. Find original art opens an external source/search. No external artwork binaries are redistributed.
- New readable handheld taskbar icon. CHKDSK scan or explicitly confirmed repair and safe Windows ejection.

## Quick start

1. Download BAZSET_Pocket_Manager.zip and extract the **BAZSET Pocket Manager** directory wherever you want it to live permanently. Start BAZSET_Pocket_Manager.exe.
2. Insert your already-formatted FAT32/exFAT card. Select the correct root (for example D:\). The program can create the documented Pocket folder layout; it never formats a card or installs firmware.
3. The BAZSET Collection uses online-first exact verified game files if an authorized source is configured; select your own MAME ZIP folder for offline conversion or fallback. The locations and view preferences are remembered.
4. Select desired cores and click **Install / update selected**. For third-party cores use **OpenFPGA Library → Batch install**. Arcade and Arcade Multi are preselected; consoles/computers, Analogizer variants and experimental BAZSET releases are opt-in.
5. Enable automatic game-file retrieval in Download source settings if desired. Confirm authorization; core installation alone does not install all game files. Monitor Downloads or return to the Library, and safely stop at any time.
6. Wait until work has finished. Open **My Pocket → Eject SD** before removing the card. Test actual games on hardware.

## Manage your collection

- Alphabetical by default, with original public release date sorting and compact/standard/large tiles; preferences persist. Search game titles or MAME archive names, and filter to installed, updates or selected.
- Installed versions are read from actual core metadata. An Update button appears when a newer supported release is detected; unknown versions are treated conservatively.
- Remove selected cores from My Pocket (or the BAZSET game card). Core files are backed up first; unrelated cores, game files, artwork, settings, saves and memories are preserved.
- Clean names standardizes verified legacy ROM filenames; byte-identical duplicates are backed up before removal, and unknown, different or externally referenced files are left alone.
- My Pocket supports CHKDSK scan-only or explicitly confirmed repair and Windows safe eject. Stop active operations and back up important files before repair. No formatting or forced dismount.
- SD Profiles saves a private complete local card backup including versions, chosen games, exclusions, artwork, settings and saves; restore a blank formatted card offline. A smaller download profile is optional. Treat full backups as private because they may contain your own game and save files.

## Community Library and game-file repair

The manager lists eligible community releases via the [openFPGA Library v2 API](https://openfpga-library.github.io/analogue-pocket/api/v2/cores.json) and their original developer packages. BAZSET cores appear in the BAZSET Collection rather than duplicated here. Latest-only filters matching core identities while preserving distinct hardware variants. License-restricted or unsupported cores link back to their developers; no licensing is bypassed.

Packages are downloaded directly, structurally checked and copied with verified hashes. The manager preserves user data and chosen artwork. Required named game files are determined from declared APF data slots, instance JSON, sizes and digests. The user can configure an authorized local asset directory or supported online index (including Pupdate-compatible settings). It does not guess custom ROM layouts, retrieve license keys or bundle/redistribute commercial ROMs. Manual assets, unavailable sources and incompatible formats remain explicit issues; a file check does not prove hardware gameplay.

Use **Repair SD** after an interrupted batch or missing-game error. Verified unchanged files need not be downloaded again; initial full checks can be slower for large collections such as CPS2. Sources vary in availability and throughput. The logs distinguish network transfers, existing-file verification, package repair, required and optional missing files, and safe cancellation.

## Marquee Gallery

![Marquee gallery](../docs/assets/pocket-manager/gallery-preview.png)

The gallery scans installed Pocket platforms and uses a compact virtualized grid. Filter Needs game art, Missing only, Invalid only or Generic only. Click a tile to preview artwork choices; clicking a choice applies immediately when the SD card is idle, with a verified backup and Undo. During downloads you can browse and preview; changes unlock automatically when the job ends. Import your own JPG, PNG or BMP using Use my image (converted to 521×165 native grayscale and saved as a reusable local choice). Find original art links to external reference sources; only import artwork you are authorized to use. Your selected art survives updates and profile restoration.

The online metadata index refers to [Dyreschlock](https://github.com/dyreschlock/pocket-platform-images), [Shissa43](https://github.com/Shissa43/Analogue-Pocket-Platform-Art), [Terminator2k2](https://github.com/terminator2k2/Analogue-Pocket-Core-Art), [Syltendo](https://github.com/syltendo/pocket-platform-images) and [Skyyblaze](https://github.com/Skyyblaze/Hyperdimension-Pocket-Core-Art). Respect their terms and original rightsholders. Downloads are verified and cached locally. Core authors retain their attribution.

## Updates, offline use and privacy

The schema-1 [live catalogue](catalogue.json) currently includes **32 BAZSET released packages with 285 game recipes**; the tool refreshes at launch and every five minutes. New games do not require an application update. The independent [application manifest](manager-release.json) announces new manager releases. Accept the update banner to download the official size/SHA-256-verified ZIP, stage it in Windows temporary storage, update the same permanent folder, restart and clean up. Failed copying or startup rolls back. No new version folders are created.

Settings → Work offline disables network access and uses validated cached/bundled metadata, cached or local developer ZIPs, your local assets and MAME folder. Unsupported or absent files are explained. Settings, verified-file receipts, private art choices, backups and logs stay at %LOCALAPPDATA%\BAZSET\PocketManager. No telemetry, ROM or save uploads are required for operation.

Public Windows preview: the executable is not code-signed. Download only from the official release, keep backups, and verify on actual Pocket hardware. See [qualification](QUALIFICATION.md) for automated test coverage and limits.

## Build from source

Run `powershell -ExecutionPolicy Bypass -File build_manager.ps1` on 64-bit Windows with .NET Framework 4.x. Package a ROM-free release with `python maintenance/package_manager.py --out PATH_TO_OUTPUT`. All manager, updater, UI and adapter-wrapper code is available here. Refer to [provenance](PROVENANCE.md), upstream-licenses and [maintenance](MAINTENANCE.md). The optional source settings are compatible with documented [Pupdate](https://github.com/mattpannella/pupdate) formats, independently implementing the [Analogue APF data slots](https://www.analogue.co/developer/docs/openfpga/core-definition-files/data-json) and [instance JSON](https://www.analogue.co/developer/docs/openfpga/core-definition-files/instance-json) specifications. A file appearing in an index does not establish redistribution rights.

**Follow BAZSET**: [Open Arcade](https://bazset.github.io/OpenFPGA_BAZSET/) · [GitHub](https://github.com/bazset) · [Patreon](https://www.patreon.com/c/bazset)

Happy Gaming!
