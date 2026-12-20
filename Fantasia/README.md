# EXPRO-02 Arcade Collection — Analogue Pocket

**Status: V1 packaging in progress — P037 is the selected release candidate.**

The owner has confirmed authority to distribute this candidate. The package workflow is being prepared around the existing P037 build only; no FPGA rebuild, synthesis, fitting, or Quartus operation is being run for this release preparation.

## P037 candidate identity

- Core: `bazset.EXPRO02`
- Platform: `expro02`
- Selected revision: **P037 — PSRAM row map**
- Pocket bitstream: `Cores/bazset.EXPRO02/bitstream.rbf_r`
- Pocket bitstream SHA-256: `9bd40389cae74887ad5172e71c2a8a2ac1f8144204859ebe90a56dcbfe4cfa44`
- Matching original Quartus RBF SHA-256: `5732268487abade39b1b51d74e5c3094406f144a3208e175b659f5cdebb4ad8b`

The bit-reversed Pocket representation was verified against the existing P037 RBF. The original build artifacts are preserved.

## ROM policy

No game ROMs, MAME ZIPs, extracted chip data, or generated EXP2 game assets will be uploaded. The public package will contain the core, metadata, presets, a standalone ROM Builder, and documentation only. Users supply their own lawful local MAME archives.

## MRA / EXP2 compatibility

The Pocket core expects a custom EXP2 asset: a 16-byte header (including the MRA index-1 board selector) followed by an exact 0xB00000-byte payload. A conventional MRA converter does not, by itself, produce this complete Pocket asset.

The release will include an `mra/` directory with an explicit compatibility notice and per-set asset requirements. No direct MRA recipe will be described as Pocket-compatible until independent converter output has been proven byte-identical. The supported workflow is the BAZSET ROM Builder.

See [MRA compatibility and asset requirements](mra/README.md).

## Remaining release checks

- Complete native Windows builder parity testing for all advertised variants.
- Final ROM-leak audit of the exact ZIP and all embedded builder resources.
- Exact APF metadata, install-path, and package validation.
- Pocket boot-regression evidence and honest hardware qualification notes.
- Pocket Manager catalogue parity.
- Submit the completed ROM-free package through the openFPGA Library's Add Core process.

## Download

**No public V1 download is published yet.** This page is a project status page, not an installable release. A release ZIP will be linked here only after the package and required release checks are complete.

BAZSET — Happy Gaming!
