# B.Rap Boys — BAZSET openFPGA Pocket

Kaneko, 1992 | Analogue Pocket | BAZSET M14 hardware-tested source baseline

The original M14 Pocket build was reported working perfectly on actual hardware by bazset on 2026-12-10. This folder preserves the exact HDL and Quartus project references from that build, BAZSET metadata and branding, and its tested Windows ROM Builder. The tested M14 fit still reported a worst hold slack of -1.204 ns; it is not a timing-closed release.

## Downloads

- [Windows ROM Builder](tools/rom_builder/BAZSET_BRapBoys_Pocket_ROM_Builder.exe)
- [Build instructions](BUILD.md)
- [Required local inputs](LOCAL_INPUTS.json)
- [Notices](NOTICE.txt)

**Source and tools release only.** The M14 FPGA configuration embeds precomputed CALC3 protection data derived from the game's local MCU ROM and a local EEPROM initialization image. Neither these images nor the compiled bitstream are published. A ROM-free public installable core archive requires the protection initialization to be supplied at runtime from the user's own ROMs; it must be rebuilt, hardware-tested, and validated before an openFPGA Library submission.

## Controls

| Pocket / controller | Action |
| --- | --- |
| D-pad | Move |
| A | Attack |
| B | Jump |
| L | Pause |
| Start | Start |
| Select | Coin |

The same mappings are supplied for all three players. DIP options: Difficulty, Players, Coin Slots, Service Mode and Switch Test.

## Using the ROM Builder

Run the Windows executable with your own lawful **B.Rap Boys (World)** `brapboys.zip`, choosing the Pocket SD card root. The builder verifies the individual chip CRCs, output length and write readback. The resulting `Assets/brapboys/common/brapboys.rom` is local and must not be uploaded. The builder alone is not an installable FPGA core.

No game ROMs or compiled FPGA configuration are included.

[Patreon](https://www.patreon.com/c/bazset) | [X - @bazset_](https://x.com/bazset_)

**Happy Gaming!**
