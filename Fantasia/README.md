# EXPRO-02 Arcade Collection Ã¢â‚¬â€ Analogue Pocket

**BAZSET V1 package candidate Ã¢â‚¬â€ P037 PSRAM row-map build.**

This package is prepared around the owner-selected P037 Pocket bitstream. It includes the Pocket core metadata, platform and presets, a standalone native ROM Builder, the complete ROM-free C# builder source/resources under ROM_BUILDER_SOURCE/, installation instructions and the MRA compatibility guide.

## Supported collection

The builder manifest contains 34 EXPRO-02 game/revision definitions. Native Windows builder parity passes for 33 of 34 variants against the owner-local P037 assets. The MRA recipe plus EXP2 wrapper now reproduces all 34 expected output hashes: 33 from local MAME archives and missw02 from a temporary reference-derived u81/u80 fixture. The actual missw02 MAME source ZIP remains unavailable locally, so native GUI source-archive parity for that one set is still pending.

## ROM policy

No game ROMs, MAME ZIPs, extracted chip files or generated EXP2 .bin assets are included. Users must provide their own lawful local MAME archives. The builder writes the required .bin locally to Assets/expro02/common/.

## MRA compatibility

The package includes 34 offline MRA recipes plus the audited EXP2 wrapper. Independent mra-tools-c + wrapper real-MAME-archive parity is 33/34. A temporary reference-derived fixture proves the missw02 recipe/adapter output hash, but it does not replace real-ROM parity; the original MAME source ZIP is unavailable locally and real-ROM parity remains pending. The fixture is not distributed. The MRA alone is not a Pocket install file; run the wrapper to create the exact EXP2 asset. See mra/README.md.

## Installation

Follow START_HERE.txt. The ZIP root is the Pocket SD root; do not extract into an extra wrapper folder. See RELEASE_PROVENANCE.md for the P037 owner authorization and build provenance.

BAZSET Ã¢â‚¬â€ Happy Gaming!
