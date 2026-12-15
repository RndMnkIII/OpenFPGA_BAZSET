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

Pushing the branches `baseline` or `sweep` does the same as those two inputs without needing the *Run workflow* button (`sweep` reads `.github/analogizer/sweep.env`, with `INPUT_CORES` and `SWEEP_SEEDS`). A push to `analogizer` builds only the enabled cores whose folder changed, or all of them when
`common/analogizer/`, `tools/analogizer_ci/`, `.github/analogizer/` or the workflow itself changed (docs and ZIP-only pushes are ignored).

## Release (automatic)

After a push to `analogizer`, every core that met timing, was packaged and passed the validator sends
a release candidate: `<core>-analogizer.zip` and `<core>-analogizer.build.json` (source commit and
link, Quartus version, fitter seed, worst setup slack, SHA-256 of the ZIP and of the bitstream,
`hardware_tested: false`). The `publish` job puts them in the pre-release **`analogizer-latest`**
(Releases page of the fork). It is created on first use; later runs replace only the assets of the
cores they built, so the other cores keep theirs, each with its own `.build.json`. Cores that miss
timing or fail the validator, `TIMING-FAIL` ZIPs, baseline runs and sweeps never publish. Ticking
`publish` in *Run workflow* additionally creates a dated pre-release.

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
   Metadata is derived from the ZIP's own JSON, so upstream version/date bumps are kept; the repo
   copy is only compared (warning).
6. `npx openfpga-validator@0.7.0 check <zip>` must exit 0.

The package step refuses ROM-like entries (`.rom .sof .nv .eep .zip .7z .rbf`) and unusually large
entries (Golden Rule 64), and writes `<zip>.receipt.json` with the SHA-256 of the RBF, the entry and
the ZIP.

## Per-core settings

`cores.json` entry: `project_dir` (folder of the `.qpf`), `revision`, `base_zip`, `metadata_dir`
(only for the comparison), optional `diag_tcl`, `watch` (push selection), `fit_seed` (Quartus fitter
seed; valid only for the exact source it was found with), `enabled: false` plus a `note` (left out
of `all` and push builds; naming the id still builds it). Global:
`config_slot_id` 10 and `config_address` `0xF7000000`. Gals Panic II already uses `0xF7000000`
for slot 103, so a core like that needs its own address; the packager stops on any slot or address
collision instead of guessing.

## Results so far

First runs on 2026-12-15, Quartus Prime Lite 17.0.2 Build 602 (the version the cores' `.qsf` name). The
table is in [Analogizer.md](../Analogizer.md#quartus-results); in short, Chack'n Pop, Toki and
Pack 'n Bang Bang meet timing, Blood Warrior meets it with fitter seed 2, and B.Rap Boys does not fit
with the Analogizer layer. The runs also found a real clock-domain crossing in the shared layer, now fixed.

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
