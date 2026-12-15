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
| `publish` | create a pre-release with the ZIPs that met timing |

A push to `analogizer` builds only the cores whose folder changed, or all of them when
`common/analogizer/`, `tools/analogizer_ci/`, `.github/analogizer/` or the workflow itself changed (docs and ZIP-only pushes are ignored).

## What each job does

1. Frees disk, pulls the Quartus image, prints `quartus_sh --version` and fails if it does not match
   `expected_quartus`. The cores document Quartus Prime Lite 17.0.x (17.0.2 in several `.qsf`),
   and Quartus 17.1 already broke the timing of the Analogizer layer once. If 17.0.2 itself is
   needed and the image has plain 17.0, build your own image and set `quartus_image`.
2. `quartus_map`, `quartus_fit`, `quartus_sta` for the core's revision, run from the repository root.
3. Timing gate: every slack in `<revision>.sta.summary` must be >= 0 (the rule of the cores' own
   `BUILD.md`). If not, nothing is assembled; reports are uploaded, and `diag_tcl`
   (Pack 'n Bang Bang) dumps the failing paths.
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
(only for the comparison), optional `diag_tcl`, `watch` (push selection). Global:
`config_slot_id` 10 and `config_address` `0xF7000000`. Gals Panic II already uses `0xF7000000`
for slot 103, so a core like that needs its own address; the packager stops on any slot or address
collision instead of guessing.

## Limits

- It was not run in GitHub (no Quartus here). The scripts, planner, timing parser and packager were
  run locally on the real upstream ZIPs with a dummy RBF.
- A CI bitstream is a different binary from the author's tested one: label it a community build and
  test it on hardware before sharing.
- Fitting is not deterministic across machines or versions; a design with little slack can pass on
  one machine and fail on another.
- The image is about 5.6 GB compressed. If the job runs out of disk, remove more preinstalled
  tools in the *Free disk space* step.
