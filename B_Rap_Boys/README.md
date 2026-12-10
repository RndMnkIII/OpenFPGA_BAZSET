# B.Rap Boys — BAZSET openFPGA Pocket

Kaneko, 1992 | Analogue Pocket | M15 (0.1.0-m15) public preview

## Download

- [Installable core ZIP with Windows and portable macOS/Python ROM Builder](BRapBoys_Pocket.zip)
- [Build the FPGA from source](BUILD.md)
- [ROM Builder instructions](tools/rom_builder/README.txt)

Extract the Cores, Platforms and Assets folders to the root of your Pocket SD card.
Run the included builder, approve its visible downloads of the pinned official MAME references,
choose your own legally obtained World brapboys.zip, and choose your Pocket SD root.
No MAME installation, separate reference-file download or FPGA compilation is needed by users.
The generated Assets/brapboys/common/brapboys.rom is exactly 16,156,724 bytes. M14 ROMs
are incompatible. Neither game ROMs nor generated CALC3/EEPROM initialization are distributed.
M15 initializes those memories at runtime from the user-generated asset.

The Windows consent workflow and ROM conversion were verified, including Yes/No, pinned SHA-256,
cache reuse and manual fallback. The portable conversion was verified on Windows; native macOS GUI
testing remains outstanding. The exact ZIP passed openFPGA Library validator 0.7.0 (exit 0).
The M15 bitstream is unchanged from the private test. Static timing is not closed (minimum reported
slack -1.204 ns), and full gameplay/hardware qualification is outstanding. This is a public preview,
not a timing-closed release.

## Controls

| Pocket / controller | Action |
| --- | --- |
| D-pad | Move |
| A | Attack |
| B | Jump |
| L | Pause |
| Start | Start |
| Select | Coin |

The same mappings apply for all three players. DIP options: Difficulty, Players, Coin Slots,
Service Mode and Switch Test.

[Patreon](https://www.patreon.com/bazset) | [X - @bazset_](https://x.com/bazset_)

**Happy Gaming!**
