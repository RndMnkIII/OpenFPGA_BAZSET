# EXPRO-02 Arcade Collection ? Analogue Pocket

**BAZSET V1 candidate ? P037 PSRAM row-map ? 1.0.0**

[Open the dedicated BAZSET website page](https://bazset.github.io/OpenFPGA_BAZSET/fantasia/).

P037 is the owner-selected build. The existing FPGA bitstream is reused unchanged; no Quartus build, synthesis or fitting was started for this release preparation.

## Candidate files

- [ROM-free Pocket package](EXPRO02_Pocket_1.0.0_P037_CANDIDATE.zip)
- [Standalone Windows ROM Builder](BAZSET_EXPRO02_ROM_Builder.exe)
- [ROM Builder C# source, embedded manifest, branding assets and build script](source/rom_builder/)
- [P037 core source](source/)
- [Release hashes and package audit](RELEASE_SHA256.json)
- [MRA / EXP2 compatibility guide](mra/README.md)
- [MRA per-set qualification receipts](mra/QUALIFICATION.json)
- [Install instructions](START_HERE.txt)
- [ROM Builder instructions](ROM_BUILDER_GUIDE.md)
- [Build provenance](BUILD.md)
- [openFPGA Library review issue #2429](https://github.com/openfpga-library/analogue-pocket/issues/2429)
- [License and notices](NOTICE.txt)

## Current qualification

- The P037 Pocket bitstream is unchanged; its bit-reversed Pocket representation matches the original P037 RBF.
- The standalone Windows ROM Builder GUI smoke test passed.
- Native Windows builder parity is byte-identical for 33 of 34 variants against the owner-local P037 reference assets.
- Independent mra-tools-c plus the EXP2 wrapper is also byte-identical for 33 of 34 variants.
- The EXP2 wrapper passes 5/5 ROM-free synthetic tests. The pinned Windows converter's 12 binary ROM fixture outputs match the upstream expected fixtures; the full upstream shell suite has Windows-specific ARC metadata and filename-list differences, which are disclosed in the qualification receipt.
- Miss World 2002 (missw02) remains pending because the required u81 chip (CRC 86ca4d5f) is absent from the local missw02.zip and parent fantsia2.zip archives. The native builder and MRA wrapper correctly reject the incomplete input.
- The package contains 34 Input presets and 34 Interact presets.
- No game ROMs, MAME ZIPs, extracted game chips or generated EXP2 game assets are included.

## MRA / EXP2 compatibility

The package includes 34 offline MRA recipes in mra/ and mirrors the same recipes into Assets/expro02/common, as required for this single-slot core. The pinned mra-tools-c converter emits the raw index-0 payload; mra/exp2_wrap.py reads the board selector from MRA index 1, adds the required 16-byte EXP2 header and validates the exact 11,534,352-byte output against the locked SHA-256. The MRA file alone is not a Pocket install asset. Independent MRA-plus-wrapper parity passes for 33/34 variants; missw02 remains pending its missing u81 chip.

## Installation

Extract the candidate ZIP to the root of the Analogue Pocket SD card and follow START_HERE.txt. Run the included standalone Windows ROM Builder and supply your own local MAME ZIPs. The builder creates the required EXP2 asset locally; no ROMs are bundled or downloaded.

## Library review

The New Core review request is open in [issue #2429](https://github.com/openfpga-library/analogue-pocket/issues/2429). Its repository and ZIP-path fields have been corrected. The first automated attempt failed before download because review notes were appended to the path field; the issue has not been reopened to retrigger automated intake while the final qualification gates remain open. Library acceptance is not confirmed.

## Release status

This is a V1 review candidate, not delivery approval. The package-structure gate, MRA inventory gate, sidecar parity and ROM-leak audit pass. Miss World 2002 real-ROM parity and the full Rule 63 Pocket hardware boot regression remain pending. The owner confirmed distribution rights for this build and its release materials.

BAZSET ? Happy Gaming!
