# BAZSET Pocket Manager v0.3.2 - Public preview
Windows 10/11, 64-bit. Uses Windows .NET Framework 4.5+; no Python or Quartus needed.

## Quick start
1. Extract the entire ZIP into a folder on your PC, not onto the Pocket SD card.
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
The stable schema-1 catalogue refreshes at launch, every five minutes, and when Refresh is clicked. It lists newly released cores, support changes, release versions and hash-verified colour marquee images. New cores are shown first with a NEW RELEASE badge, with their own artwork and game information. The latest validated catalogue and images remain cached for offline use. Your PC's actual core versions are compared with the current catalogue. A newer supported core displays Update; a new core displays Install.
The independent manager-release.json manifest controls application updates. The top update banner appears only when a newer manager version is available. With your approval the manager downloads the official ZIP, verifies size and SHA-256, installs in a separate PC folder, and asks to launch the new version. Your old version and saved settings remain available.
The live catalogue and application release checks are hosted in the same OpenFPGA_BAZSET repository as the core ZIPs. The live catalogue now includes 32 released packages and 285 game sets. This is a public Windows preview: verify the SD drive before installing and keep a backup of important data.

## Offline
In Settings, turn on Work offline to disable GitHub requests. The manager uses your cached/bundled catalogue, cached release ZIPs, bundled/cached converters and your local MAME folder. Optionally choose a folder containing previously downloaded official release ZIPs. Only exact SHA-256 matches are accepted. If a package or dependency was never cached or supplied locally, it reports the missing dependency rather than attempting an online download. Settings, catalogue cache, package cache, backup copies and activity logs stay on the PC under %LOCALAPPDATA%\BAZSET\PocketManager.

## Links and credits
- Open Arcade: https://bazset.github.io/OpenFPGA_BAZSET/
- GitHub: https://github.com/bazset
- Patreon: https://www.patreon.com/c/bazset

BAZSET Pocket ports and ROM builders; upstream hardware/core authors and MAME contributors retain their attribution and applicable licences. Original core credits and About information are preserved in installed packages. The manager never downloads game ROMs or uploads your ROMs. No game ROMs included. Cores remain free. This preview executable is not code-signed; download only from the official BAZSET GitHub release.

Happy Gaming!
