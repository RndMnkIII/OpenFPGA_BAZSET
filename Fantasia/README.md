# EXPRO-02 Arcade Collection ? Analogue Pocket

**BAZSET V1 candidate · P037 PSRAM row-map · 1.0.0**
[Open the dedicated BAZSET website page](https://bazset.github.io/OpenFPGA_BAZSET/fantasia/).

P037 is the owner-selected final build. The existing FPGA bitstream is reused unchanged; no Quartus build, synthesis or fitting was started for this release preparation.

## Candidate files

- [ROM-free Pocket package](EXPRO02_Pocket_1.0.0_P037_CANDIDATE.zip)
- [Standalone Windows ROM Builder](BAZSET_EXPRO02_ROM_Builder.exe)
- [Release hashes and package audit](RELEASE_SHA256.json)
- [P037 source and native builder source](source/)
- [MRA / EXP2 compatibility guide](mra/README.md)
- [Install instructions](START_HERE.txt)
- [ROM Builder instructions](ROM_BUILDER_GUIDE.md)
- [Build provenance](BUILD.md)
- [openFPGA Library review issue #2429](https://github.com/openfpga-library/analogue-pocket/issues/2429)
- [License and notices](NOTICE.txt)

## Current qualification

- Existing P037 bitstream is unchanged and its Pocket bit-reversed representation matches the original P037 RBF.
- Native Windows builder GUI smoke test passed.
- Native Windows builder parity passed for 33 of 34 variants against the owner-local reference assets. Independent mra-tools-c plus EXP2-wrapper parity also passed byte-for-byte for 33 of 34 variants.
- Miss World 2002 (missw02) remains pending because the required u81 chip (CRC 86ca4d5f) is not present in the local missw02.zip or parent fantsia2.zip archives. Its expected output hash is recorded, but the native builder and independent MRA wrapper correctly refuse the incomplete input.
- The package contains 34 Input presets and 34 Interact presets.
- No game ROMs, MAME ZIPs, extracted game chips or generated EXP2 game assets are included.

## MRA compatibility

- Miss World 2002 (missw02) remains pending because the required u81 chip (CRC 86ca4d5f) is not present in the local missw02.zip or parent fantsia2.zip archives. Its expected output hash is recorded, but the native builder and independent MRA wrapper correctly refuse the incomplete input.

## Installation

Extract the candidate ZIP to the root of the Analogue Pocket SD card and follow START_HERE.txt. Supply your own lawful MAME ZIP archives to the builder. The builder creates the required asset locally.

## Release status

This remains a V1 candidate under openFPGA Library review in [issue #2429](https://github.com/openfpga-library/analogue-pocket/issues/2429); acceptance is pending. The ZIP structure gate passed, but this is not delivery approval: Miss World 2002 real-ROM parity and the full Rule 63 Pocket hardware boot regression are still pending. No ROM payloads are present. The owner confirmed distribution rights for this build and its release materials.

BAZSET ? Happy Gaming!
