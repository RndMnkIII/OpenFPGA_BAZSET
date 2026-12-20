# EXPRO-02 Arcade Collection Ã¢â‚¬â€ Analogue Pocket

**BAZSET V1 package candidate Ã¢â‚¬â€ P037 PSRAM row-map build.**

This package is prepared around the owner-selected P037 Pocket bitstream. It includes the Pocket core metadata, platform and presets, a standalone native ROM Builder, the complete ROM-free C# builder source/resources under ROM_BUILDER_SOURCE/, installation instructions and the MRA compatibility guide. The included builder source was independently rebuilt; its GUI smoke and all 34 output checks pass (the rebuilt binary is not byte-identical to the shipped EXE under the workstation compiler).

## Supported collection

The builder manifest contains 34 EXPRO-02 game/revision definitions. Native Windows builder parity passes for all 34 variants against owner-local P037 assets and local MAME archives. The independent MRA recipe plus EXP2 wrapper also passes 34/34 real-MAME-archive parity; missw02 uses the exact u81/u80 chips from the owner's local missw02.zip. The source archive and generated payloads remain local and are not distributed.

## ROM policy

No game ROMs, MAME ZIPs, extracted chip files or generated EXP2 .bin assets are included. Users must provide their own lawful local MAME archives. The builder writes the required .bin locally to Assets/expro02/common/.

## MRA compatibility

The package includes 34 offline MRA recipes plus the audited EXP2 wrapper. Independent mra-tools-c + wrapper real-MAME-archive parity is 34/34, including missw02 from the exact local MAME archive. All outputs match the P037 reference hashes. No ROM archive or generated payload is distributed. The MRA alone is not a Pocket install file; run the wrapper to create the exact EXP2 asset. See mra/README.md and mra/REAL_ARCHIVE_PARITY_RECEIPT.json.

## Installation

Follow START_HERE.txt. The ZIP root is the Pocket SD root; do not extract into an extra wrapper folder. See RELEASE_PROVENANCE.md for the P037 owner authorization and build provenance.

BAZSET Ã¢â‚¬â€ Happy Gaming!
