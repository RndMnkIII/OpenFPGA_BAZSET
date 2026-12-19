# BAZSET standard Pocket release checklist

Apply this process to every new public core or update. The owner expressly requested this release sequence on December 12, 2026.

1. Freeze the exact owner-tested bitstream and source revision; record the real hardware outcome and any timing or other qualification caveats. Do not silently rebuild a confirmed bitstream.
2. Stage buildable corresponding HDL, licence and attribution, verification sources, metadata and build instructions; no original game ROMs or generated ROM payloads in public repositories, assets or ZIPs.
3. Build the approved native Windows BAZSET GUI ROM Builder from the shared template. Validate user-owned source archive CRCs, expected output size and hash, correct SD location, GUI startup and no embedded ROMs. Publish the native Windows EXE as a standalone download next to the public ZIP as well as inside the ZIP, with identical SHA-256. Link it directly in the README hero and game dossier. Keep private owner test assets separate.
3a. Generate a Pocket-specific MRA for every compatible game/revision, or record the precise unsupported reason in `mra/README.md`. Use the [MRA standard](MRA_STANDARD.md), review builder preprocessing and qualify each output locally against the exact released builder, size, SHA-256 and SD destination. Include the existing GUI builder regardless.
4. Use owner-approved authentic high-contrast grayscale 521 x 165 title logo centered on black, matching the collection; verify the 171,930-byte platform image with the actual openFPGA Library decoder: rotate the grayscale image 90 degrees counter-clockwise, encode inverted luminance in the low byte with the high byte zero, and decode by reading little-endian signed 16-bit values, inverting luminance and rotating clockwise. Require all 85,965 pixels to match the approved PNG exactly and reject uniform black output. Include the separate BAZSET core icon and About branding, credit the artwork source. Collection-matching authentic grayscale title artwork has standing owner approval; obtain separate approval only for deviations or unclear source permission.
5. Stage root-layout installable ROM-free ZIP with core definitions, compressed bit-reversed FPGA image, platform metadata/art, Assets placeholders, GUI builder, START_HERE, applicable licenses. Check structure, exact case/filenames, cartridge_adapter integer, checksum and ZIP CRC. Compare the bitstream checksum to the owner-tested baseline.
5a. Include the exact tested `mra/` directory (or explicit incompatibility/status disclaimer) at the root of the installable ROM-free ZIP and beside the ZIP in the repository. Run `python tools/verify_mra_release.py package --zip <release.zip> --mra-dir <core>/mra` to check every packaged recipe, instruction and receipt matches source; no embedded game ROMs.
6. Run the current Library validator against the exact deliverable. Require exit code 0; keep receipt, review warnings, never claim a pass if missing. Keep timing caveats distinct from package validation.
7. Write game README using the established BAZSET illustrated game-page template (hero, badges, screenshot gallery and controller guide), link ZIP, guide, actual controls/build, caveats and upstream credits. Update root README, WHATS_NEW, compatibility dashboard, ROM Builder guide and arcade website. Run catalogue sorter and --check. Verify links and public status.
8. Audit staged git diff and all archive members for ROM leaks; push source, metadata, approved art, public ZIP and documentation to bazset/OpenFPGA_BAZSET main. Verify the downloaded ZIP SHA-256 and deployed Pages site.
8a. Synchronize both Pocket Manager catalogues for the same public release, including qualified ROM-free package, local converter, per-game metadata and artwork. Test every affected game in an isolated SD fixture and verify the live public feed (Golden Rule 65); preserve the separate owner-only edition locally. Record catalogue revision, checksums, test results and any blockers. Both Rule 65 and Rule 67 are required release gates.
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


## Owner-only collection tool parity

Maintain the owner-only core catalogue and qualified converters locally. Public game documentation and ROM-free ZIP checks remain required. Do not publish the private manager or its adapters.

<!-- BAZSET_GOLDEN_RULE_64 -->
## GOLDEN RULE 64 - No game ROM uploads — mandatory legal protection (owner directive 2026-12-13)
Never upload any game ROMs, extracted or converted payloads, ROM-bearing caches, archives or embedded ROM data to public OR private remote services. Keep owner test ROM assets on the local PC/SD only. Users supply their own ROMs. Recursively audit staged files, packages and builder/adapter resources and verify public downloads; BLOCK release on ROM data or uncertain provenance.
Read [the full mandatory standard](BAZSET_NO_ROM_UPLOADS_GOLDEN_RULE_64_20261213.md).


<!-- BAZSET_GOLDEN_RULE_65 -->
## GOLDEN RULE 65 - Private manager and ROM-free public core releases (owner directive 2026-12-14)
The full Pocket Manager, its online game-file functionality, source, executable, release ZIPs, adapters and application update manifest are private-use only. Do not restore their public distribution or website links. Keep the owner-only catalogue and qualified adapters synchronized locally when releasing a core. Continue normal ROM-free core releases, individual ROM builders and public arcade catalogue updates. The separately audited public manager is BAZSET-only local game-file conversion; update its ROM-free catalogue, adapter and artwork hashes with every core release.



<!-- BAZSET_GOLDEN_RULE_66 -->
## GOLDEN RULE 66 - Mandatory BAZSET core-menu branding (owner directive 2026-12-14)
Every BAZSET public Pocket core and update, including previews, must contain the approved 2,592-byte BAZSET menu icon at Cores/<BAZSET core ID>/icon.bin. Canonical SHA-256: a44007aa5cd5fd9657830b2ec7f63812278f4e40d3fef0134d2699bf60062873. The game marquee remains the approved authentic title art; do not overlay the BAZSET logo on it. Verify the icon inside the final package and the owner-only catalogue; block publication if missing or different. Artwork-only updates never rebuild or change the qualified FPGA bitstream or ROM recipe.


<!-- BAZSET_GOLDEN_RULE_67 -->
## GOLDEN RULE 67 — Mandatory Pocket MRA generation and compatibility (owner directive 2026-12-15)

Every released BAZSET Pocket core and supported game/revision must provide a standard offline `.mra` ROM-generation recipe wherever the exact Pocket ROM format is representable. Keep the native GUI ROM Builder EXE. Generate against the exact Pocket ROM contract; verify independent MRA conversion against lawful local builder output byte-for-byte, expected size, SHA-256, and exact Pocket asset path. Include the qualified `mra/` directory inside the ROM-free release ZIP and beside it in GitHub; provide a per-core/set README disclaimer and the existing builder workflow where conventional MRA cannot produce the exact final asset. Do not claim synthetic-only tests as real-ROM parity, or embed any game ROM data. Historical previews and development/permission-pending projects retain their qualifications and restrictions. Follow [the complete Pocket MRA standard](MRA_STANDARD.md) and the existing Library validation, packaging and no-ROM-upload gates. No Quartus build is required for MRA-only changes.

<!-- BAZSET_GOLDEN_RULE_68 -->
## GOLDEN RULE 68 — MRA beside every instance JSON in every release ZIP (owner directive 2026-12-19, from issue #4)

Every Pocket release ZIP must ship one `.mra` for every instance JSON, in the same folder and with the same base name, so users and automated tools can build ROMs from the release alone:

```text
Assets/<platform>/<author.CoreName>/Game 1.json
Assets/<platform>/<author.CoreName>/Game 1.mra
Assets/<platform>/<author.CoreName>/Game 2.json
Assets/<platform>/<author.CoreName>/Game 2.mra
```

- **Automatic, no owner action needed.** Whenever the owner asks to upload, release or update a core on GitHub, run `python tools/package_mras_beside_json.py <repo-root> --apply <Core_Folder>` before committing. It pairs each instance JSON to its qualified recipe in `<Core_Folder>/mra/` (by the JSON's ROM data-slot filename, then MRA setname/name), adds the `.mra` beside the JSON inside the ZIP, mirrors it into the source `Assets/` tree, syncs the ZIP's root `mra/` folder (Rule 67) and leaves every other ZIP entry, including the FPGA bitstream, byte-identical (the script asserts this). Single-game cores with no instance JSON only need the Rule 67 `mra/` folder.
- **Never ship a wrong or fictitious MRA.** If a game cannot be expressed as an MRA (MC8123 decryption, custom address permutation, etc.), ship no `.mra` for it and name the set and the reason in `mra/README.md` with the builder workflow, as Rule 67 already requires.
- **Gate:** `python tools/verify_mra_beside_json.py <zip>` must report every instance JSON paired or documented as unsupported; also run `tools/verify_mra_release.py package` and the Library validator on the exact ZIP (exit code 0). No game ROMs or generated payloads, ever.
- **Records:** a ZIP rebuilt only to add MRAs is a metadata-only repair: no Quartus rebuild. Record old and new ZIP SHA-256 in a dated receipt (see `docs/MRA_IN_ZIPS_RECEIPT_20261219.json`) and keep historical hashes in older receipts unchanged. Because the ZIP hash changes, refresh the public and owner catalogue pin, SHA-256, size and file list in the same cycle (Rule 65).

## Mandatory combined release gates: Golden Rules 65, 67 and 68

Owner reaffirmation, 2026-12-15: both gates are required for every applicable public Pocket core release or update, including releases that reuse an already tested FPGA bitstream.

- **Rule 65 — Pocket Manager:** In the same release cycle, synchronize the public BAZSET Pocket Manager ROM-free catalogue and the separate local owner-only catalogue. Verify every supported game/revision, core ID, version, build, release status, exact pinned package URL, SHA-256 and size, safe APF install paths, independently qualified local converter and native grayscale art. Refresh both catalogues; test the released package and every affected game's converter/install path in an isolated SD-card fixture. Verify the live public feed and record results, package/adapter/art hashes and catalogue revision. Do not declare the release workflow complete if catalogue parity or install qualification is missing. Keep the owner-only manager and all game files strictly local, and never publish its private adapters, binaries or settings. Do not rebuild the FPGA or bump/recompile the manager application merely to add a catalogue entry.
- **Rule 67 — MRAs:** Provide one qualified Pocket-specific offline MRA for each representable game/revision. Compare independent conversion with the released native Windows ROM Builder on lawful local ROM archives: exact output bytes, size, SHA-256 and SD destination. Include identical recipes and receipts in the ROM-free ZIP and repository; for every incompatible set, include a precise disclaimer and supported GUI builder workflow. The native GUI builder remains mandatory; never ship game ROMs or generated game payloads.
- **Rule 68 — MRA beside JSON:** every instance JSON in the release ZIP has a same-named `.mra` beside it, or a documented unsupported-set disclaimer.
- Record all gates in the final release receipt alongside the frozen tested bitstream, exact ZIP validation, GitHub/source, website and authorized Library submission. Manager metadata or MRA changes alone never justify another FPGA build.
