# BAZSET standard Pocket release checklist

Apply this process to every new public core or update. The owner expressly requested this release sequence on December 12, 2026.

1. Freeze the exact owner-tested bitstream and source revision; record the real hardware outcome and any timing or other qualification caveats. Do not silently rebuild a confirmed bitstream.
2. Stage buildable corresponding HDL, licence and attribution, verification sources, metadata and build instructions; no original game ROMs or generated ROM payloads in public repositories, assets or ZIPs.
3. Build the approved native Windows BAZSET GUI ROM Builder from the shared template. Validate user-owned source archive CRCs, expected output size and hash, correct SD location, GUI startup and no embedded ROMs. Publish the native Windows EXE as a standalone download next to the public ZIP as well as inside the ZIP, with identical SHA-256. Link it directly in the README hero and game dossier. Keep private owner test assets separate.
4. Use owner-approved authentic high-contrast grayscale 521 x 165 title logo centered on black, matching the collection; verify the 171,930-byte platform image reversibly matches it. Include the separate BAZSET core icon and About branding, credit the artwork source. Collection-matching authentic grayscale title artwork has standing owner approval; obtain separate approval only for deviations or unclear source permission.
5. Stage root-layout installable ROM-free ZIP with core definitions, compressed bit-reversed FPGA image, platform metadata/art, Assets placeholders, GUI builder, START_HERE, applicable licenses. Check structure, exact case/filenames, cartridge_adapter integer, checksum and ZIP CRC. Compare the bitstream checksum to the owner-tested baseline.
6. Run the current Library validator against the exact deliverable. Require exit code 0; keep receipt, review warnings, never claim a pass if missing. Keep timing caveats distinct from package validation.
7. Write game README using the established BAZSET illustrated game-page template (hero, badges, screenshot gallery and controller guide), link ZIP, guide, actual controls/build, caveats and upstream credits. Update root README, WHATS_NEW, compatibility dashboard, ROM Builder guide and arcade website. Run catalogue sorter and --check. Verify links and public status.
8. Audit staged git diff and all archive members for ROM leaks; push source, metadata, approved art, public ZIP and documentation to bazset/OpenFPGA_BAZSET main. Verify the downloaded ZIP SHA-256 and deployed Pages site.
9. Check Library tracked source and core inventory and existing issues. For a new core, after owner authorization create exactly one New Core issue with repository slug and exact case-sensitive ZIP path. For an existing core, update existing path, never file a duplicate. Inspect validation job and actual inventory; mark pending until registered.
10. Preserve final receipt with build/source/ZIP/builder/art checksums, owner hardware result, formal qualification caveats, commit, Pages URL and Library issue/registration status. Do not publish private media or copyrighted ROMs.

For engineering, continue to apply Golden Rule 50 and the project-specific testing rules. For new Pocket work include a mappable pause where qualified and support reset-free game switching for applicable multi-cores; document limitations rather than claim unsupported features.

## Owner reaffirmation (2026-12-12)
Every release and update must mirror the existing BAZSET illustrated game README, main catalogue and public website cards, and update What's New, compatibility and ROM Builder guide together. Every ROM-free ZIP must include the tested standalone native Windows GUI ROM Builder EXE and START_HERE; scripts alone do not qualify. For authentic original game artwork matching the approved grayscale style, the owner has granted standing approval to use that style without seeking repeat approval, subject to permission to use the original source and the 521 x 165 grayscale/round-trip gate. Private test ROMs are never public. Validate and audit the final ZIP before publication.

## Golden Rule 57 — permission first
Before starting any new Pocket port, verify and record explicit redistribution rights for the modified HDL and compiled FPGA bitstream, including every incorporated component. Absent, TBD, ambiguous or incompatible terms require written upstream permission before port development, simulations or builds begin. Pending projects remain status-only; no HDL or bitstream uploads. See [Permission First](BAZSET_PERMISSION_FIRST_GOLDEN_RULE_57_20261212.md).


## GOLDEN RULE 61 - ROM Builder parity with supported games (owner directive 2026-12-13)

Every change to the ROM sets, supported games, board profiles, revisions, ROM layout or asset naming of any BAZSET core must update and requalify the corresponding ROM Builder in the same change. The supported-game manifest, builder menu/recipes, Pocket instance metadata/data slots or MiSTer MRA, About text, README, website, compatibility table and ROM Builder guide must agree. Build the standalone graphical executable from the updated source; publish the same executable inside the ROM-free ZIP and separately, with identical SHA-256. Test every advertised set using lawful local archives (including relevant split/merged parent dependencies), exact output size/header/hash and SD path; verify GUI launch, bad-input rejection and safe overwrite behavior. Record the results and actual artifact hash before release. Do not ship a new game with a stale builder, and do not claim untested variants are supported. Where a core's ROM contract is unchanged, revalidate and reuse the exact passing builder; no unnecessary FPGA/Quartus build. Development-only core builders stay private until release gates are met.

## Website quality gate

- Use locally hosted, verified colour artwork and arcade reference images; document their original source in docs/assets/references/README.md. Label external MAME/upstream screenshots as references, never as Pocket captures.
- Every game card must include its complete information within the dossier element (including curated ROM additions), and a release-quick section linking the game guide, ROM builder or installation tutorial, and compatibility/known issues.
- Run python tools/audit_public_site.py and python tools/sort_arcade_catalogue.py --check. Both run automatically on GitHub Actions.
- Keep released cores, experimental previews, and permission-pending projects distinct. Do not claim unverified hardware support.


## Pocket Manager release parity (required for every new core and update)

Update the verified schema-1 catalogue, exact package/file/game checksums, adapter and artwork in [Pocket_Manager](../Pocket_Manager/) as part of each core release. See [manager maintenance](../Pocket_Manager/MAINTENANCE.md). Pin the package to the actual committed release ZIP; where necessary push the ROM-free core package first, then publish the verified catalogue update using that commit SHA. Do not infer or advertise a recipe before the conversion audit passes. Run python tools/check_pocket_manager_catalogue.py; the existing catalogue CI check also runs this guard and fails on missing released cores, stale ZIPs, artwork or converters. A manager application release is separate: upload the versioned ZIP release asset and verify SHA-256 before updating Pocket_Manager/manager-release.json. Normal core updates do not need a manager rebuild.


<!-- BAZSET_GOLDEN_RULE_64 -->
## GOLDEN RULE 64 - No game ROM uploads — mandatory legal protection (owner directive 2026-12-13)
Never upload any game ROMs, extracted or converted payloads, ROM-bearing caches, archives or embedded ROM data to public OR private remote services. Keep owner test ROM assets on the local PC/SD only. Users supply their own ROMs. Recursively audit staged files, packages and builder/adapter resources and verify public downloads; BLOCK release on ROM data or uncertain provenance.
Read [the full mandatory standard](BAZSET_NO_ROM_UPLOADS_GOLDEN_RULE_64_20261213.md).


<!-- BAZSET_GOLDEN_RULE_65 -->
## GOLDEN RULE 65 - Mandatory Pocket Manager catalogue update for every core release (owner directive 2026-12-13)
Every Pocket core/game release or update must update and verify the live Pocket_Manager/catalogue.json in the same release workflow, including all supported games, exact pinned ROM-free ZIP, hashes, metadata, artwork and any qualified immutable adapter. Run catalogue consistency checks and verify existing manager refresh/install. Never change manager app code, executable, application version or manager-release.json merely for a core release. Completion is blocked until catalogue parity and live refresh pass.
Read [the full mandatory standard](BAZSET_POCKET_MANAGER_CATALOGUE_PARITY_GOLDEN_RULE_65_20261213.md).


<!-- BAZSET_GOLDEN_RULE_66 -->
## GOLDEN RULE 66 - Mandatory BAZSET core-menu branding (owner directive 2026-12-14)
Every BAZSET public Pocket core and update, including previews, must contain the approved 2,592-byte BAZSET menu icon at Cores/<BAZSET core ID>/icon.bin. Canonical SHA-256: a44007aa5cd5fd9657830b2ec7f63812278f4e40d3fef0134d2699bf60062873. The game marquee remains the approved authentic title art; do not overlay the BAZSET logo on it. Verify the icon inside the final package and the Pocket Manager catalogue; block publication if missing or different. Artwork-only updates never rebuild or change the qualified FPGA bitstream or ROM recipe.
