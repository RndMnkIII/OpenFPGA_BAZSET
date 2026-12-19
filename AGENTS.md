# BAZSET openFPGA release and library submission rules

Applies to every Analogue Pocket core in this repository. Read this before packaging or submitting any new core. These are standing BAZSET release requirements, not optional suggestions.

## 1. Release preflight (required before upload)

- Use the standard BAZSET branding, About/info text, correctly named and mapped controls, intended video orientation, and ROM builder. Test on hardware when available; a schema pass does not prove gameplay correctness.
- Keep the tested FPGA bitstream unchanged for metadata-only repairs. No Quartus rebuild is needed for a JSON-only packaging fix.
- Preserve ROM loading and game-specific behaviour. Public repository and release archives must not contain copyrighted game ROMs. Include the ROM builder and instructions instead. Preserve upstream license notices.
- Package the Pocket SD-card layout at the ZIP root: `Cores/<author>.<shortname>/`, `Platforms/`, `Assets/` (ROM placeholders/instructions and instance definitions, not game ROMs), plus `Presets/` if used. Avoid an extra outer directory. Ensure the core folder equals the author and shortname in core.json, with consistent case and platform IDs.
- Require the seven standard definition files: core.json, audio.json, data.json, input.json, interact.json, variants.json, video.json. Confirm the core.json bitstream filename exists, all JSON parses, data slots and instance filenames match, and icons/platform artwork and licenses are packaged.
- In `core.framework.hardware.cartridge_adapter`, use a JSON **integer**: `-1` for arcade cores that do not use cartridge power, or `0` for an intentional existing default. The Library's validator v0.7.0 accepts only these two values. Do not use the quoted string `"0x80000000"`, even though Analogue firmware supports it. `-1` retains the same cartridge-power-off behaviour. Do not change a working `0` merely to normalize an already released core.
- For new cores follow Analogue's current official schema and review Dock support and all firmware requirements. Use valid release dates and preferably SemVer metadata (the current validator treats B01 as a recommendation, not an error); do not rename existing releases solely for this recommendation.
- Build the final ZIP from the corrected source, test its archive integrity, and verify that its embedded core.json matches the intended source. For a metadata-only fix, compare all other ZIP entries before and after, including the bitstream hash.
- Run the official Library validator against the exact deliverable, not just the source tree. From a machine with Node/npm available:

  ```sh
  npx --yes openfpga-validator@0.7.0 check path/to/Core_Pocket.zip
  ```

  Confirm the version used by the Library's current toolkit before future submissions; if it changes, run that version too. Require exit code 0 and no validation errors. Review any warnings and recommendations. Do not claim a pass unless the command or an actual Actions log shows it. If the validator cannot run, report the blocker and do not silently skip validation.
- Commit the final ZIP and matching source files to `bazset/OpenFPGA_BAZSET`. Confirm the download path exists on the default branch and the fetched ZIP matches the tested artifact.

## 2. Submit to openFPGA Library only when Barry asks

Target repository: https://github.com/openfpga-library/analogue-pocket

First check `_data/sources.yml` and `_data/cores/bazset.<Shortname>.yml`. If the same path/core is already tracked, **do not create a duplicate New Core issue**: push the corrected or updated archive to the existing path instead. The Library's updater is scheduled at minutes 23 and 53 of each hour; it records repository-file releases by commit-pinned download URL, so an updated archive should be discovered automatically. Check the published inventory to confirm the new URL; do not promise completion before it appears.

For a genuinely new, validated core, create exactly one issue using the current New Core issue form, optionally through the authenticated GitHub connector. The form requires a repository slug, not a GitHub URL or folder URL. For repository-file distribution, use:

```text
Title: [New Core]: GAME NAME

### GitHub Repository

bazset/OpenFPGA_BAZSET

### Asset Filter

_No response_

### Path

Game_Folder/Game_Pocket.zip
```

Use the actual case-sensitive ZIP path from the repository root; no leading slash, no full URL. Confirm the latest issue template before submitting. For a repository ZIP, leave Asset Filter empty. If distribution changes to release assets, consult the template and use the appropriate filter instead.

After creation, report the issue link, inspect the New Core Issue Actions run and its **download_core** job logs, and verify the updater actually registered the intended ZIP. The workflow may continue on validation errors, so a green overall run or closed issue does not establish that the package passed. Look specifically for the validation command exit code 0. The connector may not have maintainer permissions to rerun third-party workflow jobs; do not claim a rerun occurred when forbidden.

## 3. Known incidents (2026-12-09)

- **Chack'n Pop / issue #2202:** Download succeeded, but the package's `core.framework.hardware.cartridge_adapter` was the string `"0x80000000"`. The validator rejected it. Fixed both `Chack_n_Pop/apf/core.json` and `Chack_n_Pop/ChacknPop_Pocket.zip` with integer `-1` (commit c046b51e92c1efda04157181f9e3fba67b42af59); verified every other uncompressed ZIP entry including the RBF remained identical. The upstream source was registered despite validation failure. The corrected ZIP is in the existing tracked path; await confirmation of the inventory refresh.
- **Turtle Ship / issue #2203:** Initial run 48226903070 failed before validation because its repository field was a folder URL (`https://github.com/bazset/OpenFPGA_BAZSET/tree/main/Turtle_Ship`). Later run 48227854213 downloaded the correct `Turtle_Ship/TurtleShip_Pocket.zip` using repository slug `bazset/OpenFPGA_BAZSET` and the actual validator exited 0 (only SemVer recommendation for B01). The source and packaged core.json already contain integer 0. No ZIP change or duplicate submission required. The core is already registered.

## References

- Official Analogue core JSON documentation: https://www.analogue.co/developer/docs/openfpga/core-definition-files/core-json
- Library validator: https://github.com/openfpga-library/openfpga-validator
- Validator schema: https://github.com/openfpga-library/openfpga-validator/blob/main/src/schemas/core_json.ts
- Library issue template: https://github.com/openfpga-library/analogue-pocket/blob/main/.github/ISSUE_TEMPLATE/new-core.yml
- Tracked sources: https://github.com/openfpga-library/analogue-pocket/blob/main/_data/sources.yml
- Library inventory updater: https://github.com/openfpga-library/analogue-pocket/blob/main/.github/workflows/update-library.yml

**BAZSET standard: validate the package first, upload second, submit only on request, and verify the outcome from the actual logs. Happy Gaming!**

## 4. Arcade collection documentation standard

**Owner-approved default (December 10, 2026):** the [Chack'n Pop README](Chack_n_Pop/README.md) is the canonical template for every new BAZSET Pocket GitHub entry, including development entries. Start by reading that live README and mirror its layout, presentation, content depth and navigation; substitute game-specific verified details rather than copying Chack'n Pop facts. This is the default, not an optional embellishment. Apply it when adding a core or refreshing documentation, and update the main [illustrated catalogue](README.md) and the [public arcade website](https://bazset.github.io/OpenFPGA_BAZSET/).

**Default section order:** branded hero and download/status badges → welcome → screenshots and arcade artwork → Did you know? → playing tips → original arcade hardware → game information → Pocket controls and visual guide → ROM Builder and installation → developer information, build instructions, credits and licenses → Follow BAZSET / Happy Gaming! Keep additional features unique to each game in clearly named sections. For development entries, mark unconfirmed details as such and replace download/install instructions with progress and availability notes.

**Publication check:** every game must have its own game-specific artwork on its README, the main GitHub catalogue, and the arcade website card. Never use the BAZSET logo as a substitute for a game's artwork; the shared chip logo remains in branding/header positions. Verify the artwork and links on the rendered pages, confirm the correct status and version, and verify the website deployment.

- Use the shared transparent BAZSET chip logo at `docs/assets/bazset-logo-transparent.png` (documentation only), the header **OpenFPGA COLLECTION**, original game title, developer/publisher and year, openFPGA/platform and accurate version/status badges.
- Place a prominent direct ZIP download link near the top when an installable package exists; for source-only projects link to the source. Label historical, experimental or public previews honestly and retain all qualification caveats.
- Include a short, engaging gameplay introduction, historical arcade artwork and at least two relevant reference images when available (prefer the owner's actual hardware captures). Credit image sources, distinguish reference images from actual Pocket captures and never distribute game ROMs.
- When an owner-approved public gameplay video is available, include a tested GitHub-compatible inline video (or a clearly labelled clickable thumbnail/link if inline playback is unsupported). Link the matching verified BAZSET Patreon post when available. Do not expose locked Patreon media, signed access URLs or private test clips; use the original media supplied by BAZSET for public playback and accurately label the footage and build.
- Add three or four sourced game-specific fun facts and a game/hardware information table. Verify obscure facts; don't invent them.
- Document the actual mapped controls, ROM Builder workflow, exact asset location and installation steps from the checked-in configuration and manifest. Add the [beginner ROM Builder tutorial](docs/ROM_BUILDER_GUIDE.md) link near every installable core's download button; update its verified ROM/asset table whenever a new core is released. If mappings or packaging are unverified, say so rather than guessing.
- Retain every current technical detail, build instructions, release qualifications, known limitations, licenses and upstream provenance. Documentation changes must not change the core, ROM builder, source or ZIP.
- End with **Follow BAZSET** and links to Patreon (https://www.patreon.com/c/bazset) for interaction, Quips and upcoming previews; Slop Goblins Discord (https://discord.gg/epjZXhukK) for community chat where BAZSET likes to lurk; and X (https://x.com/bazset_). Verify the Discord invite still works before publishing. Do not include fundraising, donation, paid membership, or financial-support appeals. End with **Happy Gaming!**
- Use GitHub-compatible Markdown, simple HTML tables/images and descriptive alt text; verify links and current repository paths.

- Maintain `docs/COMPATIBILITY.md`, `docs/WHATS_NEW.md`, the visual controller SVG and the searchable arcade site (`docs/index.html`, `docs/arcade.css`, `docs/arcade.js`) for each new public release. Keep original arcade features distinct from verified Pocket features. Link the bug report form. Do not include a community scoreboard or score submission form. Never publish unapproved private footage or ROMs.

- Apply the illustrated arcade page standard to **development announcements too**: original arcade artwork, at least two working historical gallery images where available, sourced history/fun facts, original hardware/control notes with unverified Pocket mappings explicitly labelled, progress goals, credits, and follow links. Use the same art in the README development lab and GitHub Pages cards. Never imply a downloadable release or completed hardware validation until documented.


## 5. Permanent catalogue order and website link

Owner-approved (December 11, 2026): whenever updating GitHub documentation, adding a game, or changing a release status, keep **all released games first in alphabetical order by displayed title**, followed by development and experimental entries in alphabetical order. The main README, arcade website and compatibility dashboard must match. Never leave a released game under Development Lab. Update the website card status and version first, then run `python tools/sort_arcade_catalogue.py` from the repo root and `python tools/sort_arcade_catalogue.py --check` before committing. This synchronizes all three catalogue orders and collection totals, and verifies that both compatibility tables contain every project with the correct release classification, released version and download link. Before running the script, update `docs/COMPATIBILITY.md` with the current public package version/status, download, orientation, multiplayer qualification, ROM requirements and builder/control guide. Do this for every project addition, release, or GitHub documentation update; never infer hardware qualification from a preview. The catalogue CI check runs on every push and pull request. Preserve all existing artwork, links and qualifications. Keep the large, prominent Arcade Collection website link near the top of the root README as the preferred way to browse Pocket games. Verify the deployed site after publication.

## 6. Standard public release workflow

Follow [the BAZSET Pocket release checklist](docs/POCKET_RELEASE_WORKFLOW.md) for all new public releases and Library submissions. Preserve owner-tested bitstreams, distinguish hardware testing from formal timing closure, and require approved artwork and exact-package validation before publication.

## Owner reaffirmation (2026-12-12)
Every release and update must mirror the existing BAZSET illustrated game README, main catalogue and public website cards, and update What's New, compatibility and ROM Builder guide together. Every ROM-free ZIP must include the tested standalone native Windows GUI ROM Builder EXE and START_HERE; scripts alone do not qualify. For authentic original game artwork matching the approved grayscale style, the owner has granted standing approval to use that style without seeking repeat approval, subject to permission to use the original source and the 521 x 165 grayscale/round-trip gate. Private test ROMs are never public. Validate and audit the final ZIP before publication.

## Golden Rule 57 — permission first
Before starting any new Pocket port, verify and record explicit redistribution rights for the modified HDL and compiled FPGA bitstream, including every incorporated component. Absent, TBD, ambiguous or incompatible terms require written upstream permission before port development, simulations or builds begin. Pending projects remain status-only; no HDL or bitstream uploads. See [Permission First](docs/BAZSET_PERMISSION_FIRST_GOLDEN_RULE_57_20261212.md).


## GOLDEN RULE 61 - ROM Builder parity with supported games (owner directive 2026-12-13)

Every change to the ROM sets, supported games, board profiles, revisions, ROM layout or asset naming of any BAZSET core must update and requalify the corresponding ROM Builder in the same change. The supported-game manifest, builder menu/recipes, Pocket instance metadata/data slots or MiSTer MRA, About text, README, website, compatibility table and ROM Builder guide must agree. Build the standalone graphical executable from the updated source; publish the same executable inside the ROM-free ZIP and separately, with identical SHA-256. Test every advertised set using lawful local archives (including relevant split/merged parent dependencies), exact output size/header/hash and SD path; verify GUI launch, bad-input rejection and safe overwrite behavior. Record the results and actual artifact hash before release. Do not ship a new game with a stale builder, and do not claim untested variants are supported. Where a core's ROM contract is unchanged, revalidate and reuse the exact passing builder; no unnecessary FPGA/Quartus build. Development-only core builders stay private until release gates are met.


<!-- BAZSET_GOLDEN_RULE_64 -->
## GOLDEN RULE 64 - No game ROM uploads — mandatory legal protection (owner directive 2026-12-13)
Never upload any game ROMs, extracted or converted payloads, ROM-bearing caches, archives or embedded ROM data to public OR private remote services. Keep owner test ROM assets on the local PC/SD only. Users supply their own ROMs. Recursively audit staged files, packages and builder/adapter resources and verify public downloads; BLOCK release on ROM data or uncertain provenance.
Read [the full mandatory standard](docs/BAZSET_NO_ROM_UPLOADS_GOLDEN_RULE_64_20261213.md).


<!-- BAZSET_GOLDEN_RULE_65 -->
## GOLDEN RULE 65 - Private manager and ROM-free public core releases (owner directive 2026-12-14)
The full Pocket Manager, its online game-file functionality, source, executable, release ZIPs, adapters and application update manifest are private-use only. Do not restore their public distribution or website links. Keep the owner-only catalogue and qualified adapters synchronized locally when releasing a core. Continue normal ROM-free core releases, individual ROM builders and public arcade catalogue updates. The separate public BAZSET Pocket Manager is local game-file conversion only: no online game-file retrieval, community library downloader, private binaries or settings. Require a local ownership/authorization agreement before conversion. Maintain its separate ROM-free catalogue and authorized package/adapter checksums with each core release after publication. Public build and website may reference only the qualified public edition.


### Website core information synchronization

After the public Pocket Manager catalogue is updated for a release, run `python tools/sync_website_core_info.py` from the repository root, followed by `python tools/sync_website_core_info.py --check` and the existing catalogue sorter and audit. The website must use the same release status, package version, build, orientation, qualification and selectable ROM-set count as the public compatibility dashboard and conversion catalogue. The generated core-info panels and ROM tables are refreshed without erasing the original artwork, game history, verified controls or technical notes. Preview packages remain explicitly experimental; never publish private builds or game ROMs.


<!-- BAZSET_GOLDEN_RULE_67 -->
## GOLDEN RULE 67 — Mandatory Pocket MRA generation and compatibility (owner directive 2026-12-15)

Every released BAZSET Pocket core and supported game/revision must provide a standard offline `.mra` ROM-generation recipe wherever the exact Pocket ROM format is representable. Keep the native GUI ROM Builder EXE. Generate against the exact Pocket ROM contract; verify independent MRA conversion against lawful local builder output byte-for-byte, expected size, SHA-256, and exact Pocket asset path. Include the qualified `mra/` directory inside the ROM-free release ZIP and beside it in GitHub; provide a per-core/set README disclaimer and the existing builder workflow where conventional MRA cannot produce the exact final asset. Do not claim synthetic-only tests as real-ROM parity, or embed any game ROM data. Historical previews and development/permission-pending projects retain their qualifications and restrictions. Follow [the complete Pocket MRA standard](docs/MRA_STANDARD.md) and the existing Library validation, packaging and no-ROM-upload gates. No Quartus build is required for MRA-only changes.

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
