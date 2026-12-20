# EXPRO-02 Arcade Collection Ã¢â‚¬â€ Analogue Pocket

**BAZSET V1 package candidate Ã¢â‚¬â€ P037 PSRAM row-map build.**

This package is prepared around the owner-selected P037 Pocket bitstream. It includes the Pocket core metadata, platform and presets, a standalone native ROM Builder, the complete ROM-free C# builder source/resources under ROM_BUILDER_SOURCE/, installation instructions and the MRA compatibility guide.

## Supported collection

The builder manifest contains 34 EXPRO-02 game/revision definitions. Native builder parity currently passes for 33 of 34 against the owner-local reference assets. Miss World 2002 (missw02) remains pending because its two 512 KiB main-program chips u81 (CRC 86ca4d5f) and u80 (CRC 96d40592) are not present in exact CRC form in the available local archives. The shipped GUI manifest lists missw02.zip and fantsia2.zip; see mra/README.md for the advanced MRA fallbacks.

## ROM policy

No game ROMs, MAME ZIPs, extracted chip files or generated EXP2 .bin assets are included. Users must provide their own lawful local MAME archives. The builder writes the required .bin locally to Assets/expro02/common/.

## MRA compatibility

The package includes 34 offline MRA recipes plus the audited EXP2 wrapper. Independent mra-tools-c + wrapper parity is byte-identical for 33/34 variants. The missw02 MRA recipe checks missw02.zip, fantsia2.zip, missw02d.zip, wownfant.zip and wownfanta.zip; these provide the other parts, but their u81/u80 chips have different CRCs. The two required 512 KiB chips (u81 CRC 86ca4d5f and u80 CRC 96d40592) remain unavailable, leaving a 0xA00000-byte partial output that the wrapper rejects. The MRA alone is not a Pocket install file; run the wrapper to create the exact EXP2 asset. See mra/README.md.

## Installation

Follow START_HERE.txt. The ZIP root is the Pocket SD root; do not extract into an extra wrapper folder. See RELEASE_PROVENANCE.md for the P037 owner authorization and build provenance.

BAZSET Ã¢â‚¬â€ Happy Gaming!
