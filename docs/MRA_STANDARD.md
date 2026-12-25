# BAZSET Pocket MRA standard

Owner directive — December 15, 2026. Applies to every public Pocket core and new game/revision in a multi-core collection. This is additive to, not a replacement for, the native Windows BAZSET ROM Builder and the existing ROM-free release process.

## Deliverables

- A `mra/` directory beside the core's public ZIP in GitHub, with one standard `.mra` for **each supported game/set whose complete Pocket ROM can be assembled by the format**; use stable MAME set names as filenames where practical.
- A `mra/README.md` giving the exact required user-owned ZIPs (including parent/BIOS dependencies), output name, size, known expected SHA-256, destination `Assets/...` path, independent converter command and validation status per set.
- The exact same qualified `mra/` files (including any audited ROM-free local input-verifier source) at the root of the ROM-free install ZIP. Include a clear disclaimer instead of a fictitious recipe for each unsupported game/core: why plain MRA cannot reproduce the Pocket asset, how to use the existing ROM Builder, and whether a helper would be required.
- Link the MRA directory/instructions from the core README and [ROM Builder guide](ROM_BUILDER_GUIDE.md). Keep the builder EXE and START_HERE in every public package; update supported-game lists and the owner-only collection catalogue as required by existing rules.

## Generate from the Pocket ROM contract

Use the exact current released builder manifest (not a historical MiSTer MRA, unless verified equivalent). Preserve source CRCs, parent and BIOS fallback, output ordering, word/byte lanes, offsets, exact padding, configuration headers and any required separate assets. Never embed extracted copyrighted ROM data or large computed ROM blobs in XML. A generated manifest must not contain a downloadable ROM URL. Include upstream credits and license notices when adapting an existing description.

For reviewed manifests using the direct `variants[].recipe` XML schema, `python tools/generate_mra_from_builder.py <manifest.json> <empty-mra-directory> --reviewed-direct` generates review candidates and their exact size/hash/asset instructions. First inspect the actual builder source for any postprocessing; the generator deliberately refuses ambiguous operations or unreviewed inline tables. Custom builders need an audited adapter or documented exception.

A conventional MRA is an offline ROM-assembly recipe, not something the Pocket firmware reads and not a promise of MiSTer core compatibility. Encryption, custom graphics-address/bit permutations, data-dependent checksums, runtime protection table synthesis, and specialized sound/PROM preprocessing may require a separate converter or make direct assembly unsuitable. Only publish a direct recipe if the *final* Pocket asset is identical. Partial/hybrid formats must explicitly say that standard MRA alone is insufficient. Never claim unsupported variants are playable.

## Qualification gates (each supported set)

1. Parse and inspect the XML, including every source CRC, byte-lane map, ROM length and output name. Reject embedded game code, hidden payloads and path traversal. Compare against the checked-in production builder, data/instance JSON and the exact release version. Use [MiSTer MRA format documentation](https://mister-devel.github.io/MkDocs_MiSTer/developer/mra/) and pin an actual independent standalone converter such as [mra-tools-c](https://github.com/mist-devel/mra-tools-c). Converters do not all interpret `map`, `repeat`, part-level ZIP dependencies, and output names alike: verify observed behavior, not the XML syntax alone.
2. Run deterministic synthetic fixtures and compare reference builder ordering, padding, maps, slices and split/merged dependency behavior against the actual independent converter. This is a useful structural test, **not** verification of real ROM payloads or gameplay.
3. On the owner's local PC only, run the qualified BAZSET builder and the pinned independent MRA converter on lawfully held archives; compare actual output byte-for-byte, exact length, complete expected SHA-256, headers and filenames. Test missing, incorrect-CRC, split and merged inputs where applicable. Never trust converter exit code alone: some tools produce a partial output or fall back by filename. A known expected hash is not proof that this new converter produced it. Use a new empty temporary output folder; do not overwrite saved assets.
4. Record converter version/commit, manifest hash, output size, output SHA-256, comparison result, and exact asset destination. No ROM data or generated payloads leave the local PC. `tools/verify_mra_release.py qualify` automates the single-ROM comparison with a previously qualified local builder output. For multiple required assets, verify each explicitly. A public GitHub review candidate may be published with clear **synthetic-tested / real-ROM parity pending** labels; it must not be described as release-qualified or enter a Library archive before this gate passes.
5. Include the exact qualified `mra/` directory in the ROM-free Pocket ZIP (or a directory containing the documented unsupported disclaimer). Run `python tools/verify_mra_release.py package --zip <release.zip> --mra-dir <core>/mra` and the normal ROM-leak audit and current openFPGA Library validator on that exact archive. Preserve the owner-tested bitstream and native EXE bytes. Update checksums, download documentation and tracked existing ZIP; do not open duplicate Library issues.

## Local example

From the directory holding a recipe, use an empty output folder and the filename shown in the core's table:

```sh
mra -z /path/to/owned/mame/roms -O /path/to/empty/output -o exact-pocket-name.rom game.mra
```

Check the exact size and SHA-256 before copying to the documented `Assets` path; use the existing native builder if they do not match. No Quartus rebuild is necessary for MRA-only changes.


## Beside-JSON placement (Golden Rule 68, 2026-12-19)

In addition to the root `mra/` folder, each ROM-free release ZIP places the matching `.mra` next to every instance JSON using the same base name (`Assets/<platform>/<core>/Game.json` + `Game.mra`). Run `tools/package_mras_beside_json.py` to add them and `tools/verify_mra_beside_json.py` to gate the ZIP. Sets that cannot be expressed as a conventional MRA get no file and a disclaimer in `mra/README.md`.
