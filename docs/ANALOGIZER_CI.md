# Analogizer CI: build the bitstreams in GitHub

Workflow: `.github/workflows/analogizer-build.yml`. Cores: `.github/analogizer/cores.json`.
Scripts: `tools/analogizer_ci/`.

It compiles the Analogizer variant of a core with Quartus inside a container, checks timing,
packages it on top of the author's published ROM-free ZIP and validates the exact ZIP. Nothing is
committed back: ZIPs are workflow artifacts (and, if asked, pre-release assets).

## Run it

Actions -> **Analogizer build** -> *Run workflow*:

| Input | Meaning |
|---|---|
| `ref` | branch or commit to build (default `analogizer`). The workflow file is also kept on `main`, because GitHub only shows *Run workflow* for files on the default branch |
| `cores` | `all` or ids such as `toki,blood-warrior` (ids are in `cores.json`) |
| `quartus_image` | blank = the image in `cores.json` (`raetro/quartus:17.0`) |
| `allow_timing_fail` | assemble and package anyway; the ZIP is named `...-TIMING-FAIL.zip` and is never published |
| `baseline` | compile the author's original sources from `main` (no Analogizer) with the same tools, to compare timing and fit; nothing is packaged |
| `seeds` | a seed sweep: comma separated Quartus fitter seeds, one job per core and seed |
| `publish` | also create a separate dated pre-release (the rolling `analogizer-latest` one is already updated by every push to `analogizer`, see below) |

Pushing the branches `baseline` or `sweep` does the same as those two inputs without needing the *Run workflow* button (`sweep` reads `.github/analogizer/sweep.env`, with `INPUT_CORES` and `SWEEP_SEEDS`; `baseline` reads `.github/analogizer/baseline.env`, with `INPUT_CORES`). A push to `analogizer` builds only the enabled cores whose folder changed, or all of them when
`common/analogizer/`, `tools/analogizer_ci/`, `.github/analogizer/` or the workflow itself changed (docs and ZIP-only pushes are ignored).

## Release (automatic)

After a push to `analogizer`, every core that met timing, was packaged and passed the validator sends
a release candidate: `<core>-analogizer.zip` and `<core>-analogizer.build.json` (source commit and
link, Quartus version, fitter seed, worst slack (setup, hold, recovery and removal), SHA-256 of the ZIP and of the bitstream,
`hardware_tested: false`). The `publish` job puts them in the pre-release **`analogizer-latest`**
(Releases page of the fork). It is created on first use; later runs replace only the assets of the
cores they built, so the other cores keep theirs, each with its own `.build.json`. Cores that miss
timing or fail the validator, `TIMING-FAIL` ZIPs, baseline runs and sweeps never publish. Ticking
`publish` in *Run workflow* additionally creates a dated pre-release.

### A release with the full cores (draft, by hand)

`analogizer-latest` is a rolling pre-release that also holds the cores with the lean layer. To publish a
release with only the cores that have the full layer (enabled in `cores.json` and not `lean`): *Actions →
Analogizer build → Run workflow*, branch `analogizer`, fill **`release_tag`** (for example
`analogizer-2026-12-20`) and leave the rest alone. Nothing is compiled. `tools/analogizer_ci/make_release.py`
downloads those ZIPs from `analogizer-latest`, checks each one against its `.build.json` (SHA-256, author
`RndMnkIII`, name ending in `_Analogizer`, data slot 10, no game data, timing slack above 0, not marked
hardware-tested) and creates a **draft** release with the ZIPs, the `.build.json` files, `SHA256SUMS.txt` and the
text of `.github/analogizer/release-notes.md` (edit that file for the known issues and the list of cores that are
not included). If any check fails, nothing is created. The same run removes the diagnostic `*-bisect*` ZIPs from the
`analogizer-diagnostics` pre-release unless `keep_bisect` is ticked. Review the draft on the Releases page and
press *Publish release*. Locally: `make_release.py --repo OWNER/REPO --tag TAG --dry-run` downloads and checks, and
creates and deletes nothing.

## What each job does

1. Frees disk, pulls the Quartus image, prints `quartus_sh --version` and fails if it does not match
   `expected_quartus`. The cores document Quartus Prime Lite 17.0.x (17.0.2 in several `.qsf`),
   and Quartus 17.1 already broke the timing of the Analogizer layer once. If 17.0.2 itself is
   needed and the image has plain 17.0, build your own image and set `quartus_image`.
2. `quartus_map`, `quartus_fit`, `quartus_sta` for the core's revision, run from the repository root.
3. Timing gate: every slack in `<revision>.sta.summary` must be >= 0 (the rule of the cores' own
   `BUILD.md`). If not, nothing is assembled; reports are uploaded, and the worst setup, hold and
   recovery paths are printed in the job log (groups `slow85_setup_summary`, `slow85_setup_full`, ...):
   read the *From Node* and *To Node* columns first. A core may also have its own `diag_tcl`.
4. `quartus_asm` and `quartus_cpf -c -o bitstream_compression=on` -> `<revision>_compressed.rbf`.
5. `package_core.py` copies the author's ZIP entry by entry and changes only `bitstream.rbf_r`
   (bits of every byte reversed, like the author's `package_local.py`), `core.json` (platform id
   `analogizer`, `cartridge_adapter` integer 0), `data.json` (slot 10 `analogizer.bin` at
   `0xF7000000`) and the matching lines of `SHA256SUMS.txt` when the ZIP has one. The ROM Builder
   EXE and everything else stay byte-identical (Golden Rule 61: the ROM contract is unchanged).
   Metadata is derived from the ZIP's own JSON, so upstream version bumps are kept; the repo
   copy is only compared (warning).

   **Version and date.** `version` is always the original core's: when the fork takes in a new
   upstream release, the next build carries its number. `date_release` is the day the build is
   generated (`--release-date "$(date -u +%Y-%m-%d)"`, UTC), not the author's date, because the
   same version is rebuilt whenever the Analogizer layer or the toolchain changes. The original
   version and date stay readable in the base ZIP; `.build.json` and the receipt record
   `core_version`, `date_release` and (receipt) `original_date_release`.

   **The package is a separate core** that installs next to the original one. The workflow passes
   `--author RndMnkIII --name-suffix _Analogizer --url https://github.com/RndMnkIII --icon
   common/analogizer/pocket/icon.bin`, so the core folder becomes `Cores/RndMnkIII.<Name>_Analogizer`
   (`core.json` author and shortname follow; the validator limits both to 31 characters and the
   packager stops if a name would exceed it). `icon.bin` (the author icon) is the one of the
   Analogizer Toolbox core. `info.txt` gets a notice in front (it is not the original author's
   build), `ANALOGIZER_BUILD.txt` is added, and platform ids are unchanged, so the original and the
   Analogizer core share the platform and its `Assets/<platform>/common/` folder.

   **Assets.** A folder `Assets/<platform>/<original core id>/` is renamed to the new core id,
   because the Pocket looks for a core's own game files in the folder named after the core.
   Files in `Assets/<platform>/common/` are not renamed: both cores read them. Where the ROMs go
   is set by the core's ROM data slot (`data.json`, parameters bit 1) and by the original ROM
   Builder, which is not changed:
   - Blood Warrior, Chack'n Pop, Toki, Pack 'n Bang Bang, Gorf and Wizard of Wor keep everything in
     `common`: nothing to rename, nothing to copy.
   - Mysterious Stones, Nintendo 8080 and Sunsoft keep only the game list (`.json` files) in the
     renamed folder; the ROM Builder writes the ROMs to `common` (`asset_directory` of the
     builder), so the new core finds them: nothing to copy.
   - Irem M62 and Sega System E read the ROMs from `Assets/<platform>/<core id>/roms/` and the
     original builder writes them to `Assets/<platform>/bazset.<Core>/roms/`, so that `roms`
     folder has to be copied into the new folder once the ROMs are built. Moving these two to
     `common` would not remove the copy (the builder would still write to the original folder) and
     would change the core's data slot flags, so the packager does not do it.

   `package_core.py` works this out from the ZIP itself (a renamed folder with anything besides
   `.json` files, and the slot flags), writes the exact instructions into `ANALOGIZER_BUILD.txt`,
   and lists the renamed folders and the folders to copy in each `.build.json`
   (`assets_folders_renamed`, `assets_to_copy`).
6. `npx openfpga-validator@0.7.0 check <zip>` must exit 0.

The package step refuses ROM-like entries (`.rom .sof .nv .eep .zip .7z .rbf`) and unusually large
entries (Golden Rule 64), and writes `<zip>.receipt.json` with the SHA-256 of the RBF, the entry and
the ZIP.

## Per-core settings

`cores.json` entry: `project_dir` (folder of the `.qpf`), `revision`, `base_zip`, `metadata_dir`
(only for the comparison; hand-made cores), `integration` (generated cores, see above), optional `diag_tcl`, `watch` (push selection), `fit_seed` (Quartus fitter
seed; valid only for the exact source it was found with), `enabled: false` plus a `note` (left out
of `all` and push builds; naming the id still builds it). Global:
`config_slot_id` 10 and `config_address` `0xF7000000`. Gals Panic II already uses `0xF7000000`
for slot 103, so a core like that needs its own address; the packager stops on any slot or address
collision instead of guessing.

## Generated integration (no rework when the author commits)

Five cores carry a hand-made integration in git (Blood Warrior, B.Rap Boys, Chack'n Pop, Toki, Pack 'n
Bang Bang). Every other core gets the layer **at build time**: `tools/analogizer_ci/apply_analogizer.py`
rewrites a checkout of the author's current sources right before Quartus, and nothing generated is
committed. When the author commits, the next build starts again from his files, so there is nothing
to merge or redo, unless he changes the exact lines the generator anchors on.

What the generator does, the same for every core:

- `core_top.v`: removes the standard cartridge-port block, adds the bridge read-back window, routes the data-slot
  requests, the two pad words and `video_rgb` through `bazset_analogizer`, and instantiates it
  (`MASTER_CLK_FREQ`, `LINE_LENGTH`, the NTSC/PAL phase increments and the colorburst window are computed from the
  two numbers in the manifest).
- the glue module (and the adapter below it, if the raster lives there): adds the `ana_*` output ports and
  the assigns that export the core's own native raster.
- the `.qsf`: adds `common/analogizer/analogizer.qip`.
- optional `links`: symlinks the author's build layout needs (Sega System E refers to `rtl/mboot.mif`, which resolves only
  from another folder).

The only per-core knowledge is the `integration` entry in `cores.json`: the module names, `master_clk`
(Hz of the clock that carries the raster), `line_length` (widest visible line) and the "tap", i.e. the names
of the core's pixel enable, syncs, blanks and RGB. Syncs are used as the board makes them; the layer detects their polarity.

Every edit is anchored on a pattern. If an upstream change breaks one, the step fails with the pattern that no
longer matches, so a core is never silently built wrong. The diff that was applied is in the job log and in the
`generated-integration.diff` artifact, and each `.build.json` says whether its integration was generated.
The generator reproduces the hand-made Chack'n Pop integration from the author's untouched files (same lines, only
ordering and number formatting differ).

Limits: the sync timing is the board's own, provisional until checked on a monitor; and a core that was already close to the
size of the device can fail to fit once the layer is added (see the results below).

## Following the original repository

This fork keeps its own Analogizer infrastructure and takes in the original author's work
automatically. `.github/workflows/sync-upstream.yml` runs every day at 03:37 UTC (and from
*Actions → Sync upstream → Run workflow*) and calls `tools/analogizer_ci/sync_upstream.sh`:

1. fetch `bazset/OpenFPGA_BAZSET` `main`; nothing new → it stops (`uptodate`);
2. merge it into `analogizer` with a merge commit, never a rebase or a force push;
3. check the merged tree **before** pushing: the illustrated catalogue
   (`tools/sort_arcade_catalogue.py --check`), that every enabled core still has its base ZIP, and a
   dry run of the build-time generator on every generated core (`apply_analogizer.py --dry-run`),
   which fails with the pattern that no longer matches;
4. push, work out which cores the merge touches with the rules `plan_matrix.py` uses for a push, and
   start `analogizer-build.yml` for those cores with `rolling=true`, so the result updates the
   rolling `analogizer-latest` pre-release exactly as a push does. A push made with the built-in
   token does not start other workflows, which is why the build is started explicitly.

When the sync cannot finish it changes nothing, writes the reason to the job summary and fails the
run, so GitHub notifies you as it does for any failed workflow:

| Status | Meaning | What to do |
|---|---|---|
| `conflict` | The merge conflicts (files listed). Usually the README navigation line | Merge `upstream/main` by hand, keep the original text and the Analogizer link |
| `checks-failed` | The merge is clean but the merged tree fails a check (new upstream layout, a generator pattern, a missing base ZIP) | Adapt `.github/analogizer/cores.json` or `apply_analogizer.py`, then merge |
| `needs-token` | The original changed a file under `.github/workflows`; GitHub does not let the built-in token push those | Add the secret `SYNC_TOKEN` (fine-grained personal access token with *Contents* and *Workflows* write access to this fork) and run it again, or merge by hand |
| `push-rejected` | The remote refused the push (the log is in the summary) | Same as above when it mentions workflow files |

Things to know: scheduled workflows only run from the default branch (`main`), so
`sync-upstream.yml` is kept there too (a copy of the file on `analogizer`; it checks out `analogizer`
and uses the script from that branch); `main` itself is not synced. A new core added upstream is not
Analogizer-enabled automatically: it needs an entry in `.github/analogizer/cores.json` (and an
`integration` block if it should be generated). GitHub pauses scheduled workflows after 60 days
without repository activity, which the daily sync commits prevent.

## A new core appears upstream

The sync lists every core the merge adds (a new `<folder>/*_Pocket.zip` that `cores.json` does not
know) in its job summary and as a warning annotation. Nothing is enabled automatically. Every new
core goes through the same review as the first twelve:

1. **Read the author's numbers** (`BUILD.md` and `evidence/fit.summary` in the core's folder): ALMs,
   M10K blocks, DSPs and the timing margin. The layer costs about 1,900 ALMs and 7 M10K blocks. A core
   in the size class of UPL (15,793 ALMs) needed 2,042 LABs with the layer against 1,848 in the device,
   and Taito L and Mr. Do! Castle Family needed more than the 308 M10K blocks.
2. **Look at the top level.** A standard `core_top.v` with the cartridge-port block gets an
   `integration` entry in `cores.json` (the generator does the rest). A custom top (Dragon Gun and
   Locked 'n Loaded have their own) needs a hand integration in git, like the first five cores.
3. **Add the entry with `"enabled": false`**, push with `[skip ci]` in the message, and start
   *Actions → Analogizer build → Run workflow* naming the core id. That builds it without releasing it.
4. **Fits and meets timing** (all four corners, hold included): remove `enabled: false`, push (the
   build publishes it), add it to the tables in `README.md` and `Analogizer.md`.
5. **Does not fit or misses timing**: keep it disabled with a `note` and record the numbers in
   `Analogizer.md`. A core that was reviewed only from the author's reports, without a fit, is
   recorded as such.

## Results so far

Runs on 2026-12-15, Quartus Prime Lite 17.0.2 Build 602 (the version the cores' `.qsf` name). The
full table is in [Analogizer.md](../Analogizer.md#quartus-results). In short:

- **Meet timing, ZIP packaged and validated:** Chack'n Pop, Toki, Pack 'n Bang Bang, Blood Warrior (seed 2),
  Irem M62, Sega System E, Mysterious Stones, Nintendo 8080, Sunsoft (seed 2), Gorf, Wizard of Wor.
- **Do not fit with the layer (disabled, build by id):** B.Rap Boys, Taito L System, UPL Arcade Collection,
  Mr. Do! Castle Family. The layer costs about 1,900 ALMs and a few M10K blocks.
- **Miss timing without the layer too (disabled):** Krull (setup -6.29 ns in the original, -4.86 ns with the layer).

The runs also found a real clock-domain crossing in the shared layer, now fixed.

## Limits

- The ZIPs have not been tested on hardware. A CI bitstream is a different binary from the author's
  tested one: label it a community build and test it before sharing.
- Fitting depends on the source and the tool version: a design with little slack can pass with one
  seed and fail with another, and a recorded `fit_seed` has to be searched again after any RTL or
  constraint change (use the `seeds` input).
- Start it from the Actions tab (*Run workflow*), or by pushing to `analogizer` (tooling, shared layer
  and enabled cores), `baseline` or `sweep`.
- The image is about 5.6 GB compressed. If the job runs out of disk, remove more preinstalled
  tools in the *Free disk space* step.
