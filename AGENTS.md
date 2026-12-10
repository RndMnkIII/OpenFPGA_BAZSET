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

The owner-approved [Chack'n Pop README](Chack_n_Pop/README.md) is the canonical visual baseline for every BAZSET Pocket game page. Apply it when adding a core or refreshing documentation, and update the main [illustrated catalogue](README.md).

- Use the shared transparent BAZSET chip logo at `docs/assets/bazset-logo-transparent.png` (documentation only), the header **OpenFPGA COLLECTION**, original game title, developer/publisher and year, openFPGA/platform and accurate version/status badges.
- Place a prominent direct ZIP download link near the top when an installable package exists; for source-only projects link to the source. Label historical, experimental or public previews honestly and retain all qualification caveats.
- Include a short, engaging gameplay introduction, historical arcade artwork and at least two relevant reference images when available (prefer the owner's actual hardware captures). Credit image sources, distinguish reference images from actual Pocket captures and never distribute game ROMs.
- When an owner-approved public gameplay video is available, include a tested GitHub-compatible inline video (or a clearly labelled clickable thumbnail/link if inline playback is unsupported). Link the matching verified BAZSET Patreon post when available. Do not expose locked Patreon media, signed access URLs or private test clips; use the original media supplied by BAZSET for public playback and accurately label the footage and build.
- Add three or four sourced game-specific fun facts and a game/hardware information table. Verify obscure facts; don't invent them.
- Document the actual mapped controls, ROM Builder workflow, exact asset location and installation steps from the checked-in configuration and manifest. If mappings or packaging are unverified, say so rather than guessing.
- Retain every current technical detail, build instructions, release qualifications, known limitations, licenses and upstream provenance. Documentation changes must not change the core, ROM builder, source or ZIP.
- End with **Follow BAZSET** and links to Patreon (https://www.patreon.com/c/bazset) and X (https://x.com/bazset_). Do not include fundraising, donation, paid membership, or financial-support appeals. End with **Happy Gaming!**
- Use GitHub-compatible Markdown, simple HTML tables/images and descriptive alt text; verify links and current repository paths.
