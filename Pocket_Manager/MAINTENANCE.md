# Release maintenance

**Golden rules:** every ROM-support change updates the core's public ROM builder AND the Pocket Manager catalogue/adapter in the same release. Bump the core version whenever supported ROM sets change. Keep all ports and the manager free, preserve upstream attribution, publish matching source and applicable licences, and publish no game ROMs. For RodimusFVC ports, check upstream weekly.

## Stable public update contract

The manager checks two separate documents at startup and every five minutes while open (manual Refresh also works).

* https://raw.githubusercontent.com/bazset/OpenFPGA_BAZSET/main/Pocket_Manager/catalogue.json - schema 1, additive fields only. Contains released core IDs, exact release version/date, package URL pinned to a distribution repository commit, package hash/size, expected APF files, ROM builder adapter and checksums, game titles and verified canonical output paths, and card display metadata. New entries and versions are discovered without changing the EXE. Clients cache only validated catalogues and do not downgrade to earlier generated_at dates. Older clients before 0.3 do not gain polling or the richer art UI retroactively.
* https://raw.githubusercontent.com/bazset/OpenFPGA_BAZSET/main/Pocket_Manager/manager-release.json - separate version, exact ZIP size, SHA-256, and official GitHub Release download URL. Change this only for an actual application release. The installed application compares assembly versions, offers a top banner only for a newer version, downloads and verifies the ZIP, extracts into a distinct PC folder, and asks whether to launch the new version. Settings and the previous executable remain intact. No automatic execution.

Keep these URLs and schema-1 field meanings stable for all public 0.3.1+ clients. Add fields; never remove or rename required fields. Add new converters via the established adapter modes; if a new engine is truly required, release a new manager first and keep existing clients compatible until then.

## Releasing or updating a core

1. Publish the ROM-free standard ZIP and matching source/ROM builder in OpenFPGA_BAZSET; update website and individual game documentation.
2. Snapshot the exact GitHub release commit and source of the ROM builder. Generate the manifest's expected package/file/ROM checksums with the same existing maintenance scripts. Preserve existing APF IDs. Compile the exact conversion adapter, use a content/version-specific path for changed adapter bytes; keep older immutable paths available.
3. Run conversion and checksum qualification on a temporary SD root with local user-owned ROMs. Confirm canonical, descriptive titles, region variants, no unwanted MAME aliases, all APF references, safe clean/repair, and no ROMs in the package. Verify new version and supported game count.
4. Add the website-derived colour marquee JPEG to theme/marquees/<core-id>.jpg and studio/description to theme/cards.json. Use the same art source as the published grayscale Pocket marquee. Run python maintenance/enrich_live_catalogue.py --previous <last-published-catalogue.json>. This validates coverage, adapter hashes, canonical ROM information and the version bump; copies image bytes into content-addressed theme/live-art/<sha256>.jpg; then updates generated_at and artwork fields.
5. Commit the updated catalogue, immutable artwork, adapters, corresponding sources, and licence notices together. Push this single coherent commit. Never delete old immutable artwork/adapter files that older cached manifests may still require.
6. Check the live catalogue in an older manager build: new core card, artwork, explicit Install/Update; compare actual SD version. An app update is not needed for catalogue-only changes.

## Releasing the application

Build with build_manager.ps1. Generate ROM-free ZIP with the exact folder layout BAZSET Pocket Manager/ and app, catalogue, adapters, theme, README.txt. Upload release asset to the intended manager repository's GitHub Release. Verify the downloaded asset SHA-256 and file length, then update manager-release.json with the exact release tag, URL, version and SHA-256. Never set the live version document before the release asset is reachable.

The live manager is in OpenFPGA_BAZSET/Pocket_Manager. The initial Windows release is tagged pocket-manager-v0.3.1. Publish each verified ZIP as a release asset first, then update manager-release.json. Do not update the program version for a catalogue-only change. Private 0.3.0 builds used a staged endpoint and require a one-time upgrade to 0.3.1.

## Safe remove, reinstall, artwork

Removal is explicit, per installed BAZSET card. It checks the non-system SD root, backs up the exact catalogued BAZSET Cores/<id> tree on the PC with SHA-256 verification, then removes only that tree. All Assets (ROMs and instances), Platforms, saves, Memories, and third-party cores are left in place for reinstall. A removed core is deselected and stays excluded on launch unless selected and reinstalled. Removal is recoverable from the backed-up files or verified reinstall; a failed removal attempts to restore deleted files. No automatic removal of unrelated cores or unexpected ROMs.

Artwork action compares installed Pocket marquee and icon bytes with the current official release (pinned verified package when offline) and backs up replaced artwork. The gallery colour art is separately checksum-verified from the catalogue and cached.

Public preview 0.3.2 fixes long Windows temporary-file paths for newly downloaded marquee artwork and adapters, and ensures all official adapter EXEs are included in the repository despite its general executable ignore rule. The existing 0.3.1 release remains available for verified self-update.


<!-- BAZSET_GOLDEN_RULE_64 -->
## GOLDEN RULE 64 - No game ROM uploads — mandatory legal protection (owner directive 2026-12-13)
Never upload any game ROMs, extracted or converted payloads, ROM-bearing caches, archives or embedded ROM data to public OR private remote services. Keep owner test ROM assets on the local PC/SD only. Users supply their own ROMs. Recursively audit staged files, packages and builder/adapter resources and verify public downloads; BLOCK release on ROM data or uncertain provenance.
Read [the full mandatory standard](../docs/BAZSET_NO_ROM_UPLOADS_GOLDEN_RULE_64_20261213.md).


<!-- BAZSET_GOLDEN_RULE_65 -->
## GOLDEN RULE 65 - Mandatory Pocket Manager catalogue update for every core release (owner directive 2026-12-13)
Every Pocket core/game release or update must update and verify the live Pocket_Manager/catalogue.json in the same release workflow, including all supported games, exact pinned ROM-free ZIP, hashes, metadata, artwork and any qualified immutable adapter. Run catalogue consistency checks and verify existing manager refresh/install. Never change manager app code, executable, application version or manager-release.json merely for a core release. Completion is blocked until catalogue parity and live refresh pass.
Read [the full mandatory standard](../docs/BAZSET_POCKET_MANAGER_CATALOGUE_PARITY_GOLDEN_RULE_65_20261213.md).
