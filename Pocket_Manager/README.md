# BAZSET Pocket Manager v0.3.6 - Public preview
Windows 10/11, 64-bit only. macOS and Linux are not currently supported. Uses Windows .NET Framework 4.5+; no Python or Quartus needed.

## Quick start
1. Download BAZSET_Pocket_Manager.zip and extract its BAZSET Pocket Manager folder wherever you want it to live permanently. Run BAZSET_Pocket_Manager.exe from that folder. No installer or admin rights are needed.
2. Insert the Pocket SD card; launch BAZSET_Pocket_Manager.exe.
3. Browse to the SD drive root (e.g. D:\) and your own MAME ZIP folder.
4. Select the arcade cores you want. Search by title, game or MAME archive name, and use Show: All / Installed / Updates / Selected to change the view.
5. Click Install / Update / Repair, or the Install/Update button on an individual card. Confirm the SD card. Wait for the completion summary before ejecting it.
6. Safely eject your SD card; open openFPGA on the Pocket.

## Manage your collection
- Each installed card shows the version read from the card itself and displays an Update action only if a newer core version is known. The newer-version detection is conservative for unusual version formats, e.g. B01 versus P01.
- Remove only appears on an installed BAZSET core. It backs up and verifies the installed Cores/<id> files on your PC, then removes that core directory. ROMs, platform artwork, saves, Memories and other developers' cores stay on the card. The removed core is deselected on future startups. Reinstall whenever you like.
- Game info lists the full, descriptive names of supported games.
- Clean names standardizes verified old MAME-shortname ROMs to the proper titles and updates verified APF references. It backs up known exact duplicates before removing them. Unknown files, different bytes, externally referenced ROMs and saves remain untouched. No internet or MAME folder is required for this action. The manager's Gorf recipe installs only the standard Gorf game; other manually added variants are not removed.
- Artwork compares installed Pocket marquees/icons against the official GitHub release (or its verified local copy offline), backs up outdated artwork and replaces it.
- Verify files is a checksum audit, not a hardware boot test. It never writes to the SD card.

## Live catalogue and application updates
The stable schema-1 catalogue refreshes at launch, every five minutes, and when Refresh is clicked. It lists newly released cores, support changes, release versions and hash-verified colour marquee images. New cores are marked with a NEW RELEASE badge and remain alphabetically ordered by default, with their own artwork and game information. The latest validated catalogue and images remain cached for offline use. Your PC's actual core versions are compared with the current catalogue. A newer supported core displays Update; a new core displays Install.
The independent manager-release.json manifest controls application updates. The top update banner appears only when a newer manager version is available. With your approval the manager downloads the official ZIP, verifies size and SHA-256, stages the verified files in Windows temporary storage, closes the running application, replaces the files in the original folder, and reopens the same executable. If copying or startup fails, the previous files are restored. Temporary files are removed after the update. The program never installs a second version elsewhere.
The live catalogue and application release checks are hosted in the same OpenFPGA_BAZSET repository as the core ZIPs. The live catalogue now includes 32 released packages and 285 game sets. This is a public Windows preview: verify the SD drive before installing and keep a backup of important data.

## Offline
In Settings, turn on Work offline to disable GitHub requests. The manager uses your cached/bundled catalogue, cached release ZIPs, bundled/cached converters and your local MAME folder. Optionally choose a folder containing previously downloaded official release ZIPs. Only exact SHA-256 matches are accepted. If a package or dependency was never cached or supplied locally, it reports the missing dependency rather than attempting an online download. Settings, catalogue cache, package cache, backup copies and activity logs stay on the PC under %LOCALAPPDATA%\BAZSET\PocketManager.

## Links and credits
- Open Arcade: https://bazset.github.io/OpenFPGA_BAZSET/
- GitHub: https://github.com/bazset
- Patreon: https://www.patreon.com/c/bazset

BAZSET Pocket ports and ROM builders; upstream hardware/core authors and MAME contributors retain their attribution and applicable licences. Original core credits and About information are preserved in installed packages. The manager never uploads ROMs, bundles commercial game ROMs, or automatically enables third-party online asset sources. No game ROMs included. Cores remain free. This preview executable is not code-signed; download only from the official BAZSET GitHub release.

Happy Gaming!

## Collection preferences and previews

The folder you extract is the permanent program location. Updates overwrite the application there, and any shortcut pointing to it continues to work. No new desktop or application-version folders are created. The SD and MAME paths are remembered even when the card or disk is unplugged. Choose Title A-Z (default), Newest releases or Oldest releases and Compact, Standard or Large tiles; the settings are saved immediately. The gallery fits more columns when maximized. Experimental is off on every launch; click the Experimental button, acknowledge the warning and individually select a preview. Bulk select never includes previews. The historical CPS3 P066 (5 recipes) and Gals Panic II P029 (4 recipes) have qualified conversion but are not fully gameplay-qualified.

## Community openFPGA Library

Use the **OpenFPGA Library** button to browse and search the community catalogue, select and install/update multiple eligible developer packages, see installed versions, and back up/remove selected core files. The listing is refreshed from the [official Library v2 API](https://openfpga-library.github.io/analogue-pocket/api/v2/cores.json); a metadata-only snapshot is bundled for offline browsing. BAZSET entries remain in their own collection rather than duplicating them. License-required and nonstandard/unavailable downloads link to their developer; the manager does not bypass licensing. Community packages are fetched directly from their listed developer GitHub repository, structurally validated against declared APF core/bitstream/Chip32 metadata and copied with verified file hashes; existing shared platform files are preserved. Community release hashes are not independently published by this manager. ROMs, BIOS and other binary game assets are not included with core packages by this manager. Optional asset retrieval matches exact named APF slots from authorized local or configured online sources; unrecognized game conversions remain developer-specific. No third-party updater or executable is run. No community package is redistributed in the Manager repository.

### Friendly Pocket names and marquee studio
The community Library opens maximized and owns keyboard and mouse-wheel input while open. Choose SD lets you select the actual connected card without leaving the Library. Search lists readable platform titles instead of internal IDs (for example Bubble Bobble, not jtbubl). Installation repairs a raw platform name in Platforms/<id>.json; the Fix Pocket names action repairs selected already-installed cores. Internal APF IDs, filenames and previously customized platform names are preserved. Failed installations produce a copyable diagnostic report and a persistent PC log. SD replacement uses verified same-directory writes with a FAT/exFAT-compatible rename fallback.
Select one community core and click Marquee studio to preview the actual 521x165 greyscale art on your SD card or choose an artist's alternative. The metadata-only index describes 839 alternatives across 362 platform IDs. Art is downloaded on demand, verified against the original Git blob hash and validated for native Pocket format. It is cached for offline use. Apply marquee backs up the previous artwork and changes only the shared platform marquee; future community core updates preserve it. No external art binaries are bundled or redistributed. Artwork credits and source: [Dyreschlock](https://github.com/dyreschlock/pocket-platform-images), [Shissa43](https://github.com/Shissa43/Analogue-Pocket-Platform-Art), [Terminator2k2](https://github.com/terminator2k2/Analogue-Pocket-Core-Art). Friendly naming uses Dyreschlock's platform metadata and developer-confirmed labels, following the convention used by [Pupdate's Jotego platform-names plugin](https://github.com/mattpannella/pocket-plugin-jotego-platform-names). Artists' rights are respected; inspect their repositories for terms. Metadata refresh script: maintenance/community_art_index.py.
Game tile details now open only through Game info rather than a hover popup. The hero banner renders one full-width panorama and repaints completely on resize.

## Build from source

On 64-bit Windows with .NET Framework 4.x (included with supported Windows versions), run `powershell -ExecutionPolicy Bypass -File build_manager.ps1` in Pocket_Manager. Python 3 is needed for packaging: `python maintenance/package_manager.py --out PATH_TO_OUTPUT`. All manager, updater and adapter wrapper source is in this repository; see PROVENANCE.md and upstream-licenses for adapter provenance.

## Missing or incompatible ROMs
If a BAZSET conversion fails, the manager displays and saves a copyable report of the exact expected MAME game, parent and device ZIP filenames; it separates archives found by name from those not found, and includes the converter failure. A present filename does not guarantee matching content. A current full non-merged MAME collection from lawful sources is usually easiest; split/merged sets can work with the required parent/device archives. No universal MAME version is asserted. For community releases use ROM requirements to inspect the Library asset formats and installed APF data slots, then follow the developer’s instructions. The manager never guesses arcade conversion layouts; optional community asset retrieval uses explicitly configured authorized sources.

## Community asset retrieval (offline / online)

Choose OpenFPGA Library → Asset source. Offline: select a local authorized Pocket asset folder and, when needed, an original developer core ZIP. The main Settings offline mode disables all network access. Online: choose an Internet Archive item or HTTPS index, use Pupdate-compatible source presets, or import archive settings from your own pupdate_settings.json (credentials and unrelated settings are not imported). Confirm that you are authorized to obtain the files; enabling automatic asset retrieval after installation is optional. Sources are saved. Use Get missing assets for installed community cores or enable retrieval after install/update. The resolver uses APF data slots, core-specific/common folders, alternate filenames and instance JSON references. It validates declared sizes and any core MD5, plus the online index SHA-256/SHA-1/MD5 or CRC32 (the latter is a basic integrity check, not cryptographic authenticity). Existing assets are preserved; saves, license keys, executable files and bulk ZIP/7z packs are not retrieved. Free-form console game selection, custom ROM builders, plugin-dependent workflows and unrecognized formats still require the developer instructions. No ROM payloads are bundled, uploaded or redistributed by BAZSET.

Inspiration and interoperable archive format: [Pupdate](https://github.com/mattpannella/pupdate), including its archive settings and named asset indexes; independent implementation based on the published [Analogue APF data slot](https://www.analogue.co/developer/docs/openfpga/core-definition-files/data-json) and [instance JSON](https://www.analogue.co/developer/docs/openfpga/core-definition-files/instance-json) specifications. Source licensing/rights are not established simply by a file appearing in an index.
