# BAZSET arcade cores with Analogizer support, {{DATE}}

Community builds of {{COUNT}} cores from [bazset/OpenFPGA_BAZSET](https://github.com/bazset/OpenFPGA_BAZSET) with the full Analogizer layer: 15 kHz analog video, scandoubler and HQ2x for VGA, and SNAC pads (including generic N64 pads). They are compiled in GitHub Actions with Quartus Prime Lite 17.0.2, the same version the author uses. Every build meets timing (worst setup, hold, recovery and removal slack above 0 ns). They are not the author's releases and have not been tested on hardware.

Each ZIP installs as its own core, author RndMnkIII, name ending in `_Analogizer`, next to the original core, so both can stay on the same SD card. The version is the original core's version. The release date in `core.json` is the day the build was generated. Assets are the original core's. The ZIPs contain no game data: bring your own ROMs, as the original cores require (`ANALOGIZER_BUILD.txt` inside each ZIP says where the files go).

You need an Analogizer adapter and `analogizer.bin` (Analogizer Toolbox).

## Cores

{{CORES}}

Each core's `.build.json` gives the exact source commit, Quartus version, fitter seed and worst slack; `SHA256SUMS.txt` has the checksum of every file. {{COMMITS}} The tag of this release points at the tip of the `analogizer` branch when the draft was made, which is only where the packaging files live: the source of every binary is the commit in its `.build.json`.

## Known issues

- Bonze Adventure with Analogizer has no sound, while a rebuild of the original sources does. Asuka & Asuka uses the same sound hardware and may be affected. The cause is under investigation.
- Not hardware-tested: other problems may exist.

## Not included

- Seta 68K, UPL Arcade Collection and Mr. Do! Castle Family only fit without the scandoubler and HQ2x. They are in the `analogizer-latest` pre-release (15 kHz and SNAC only).
- B.Rap Boys, Taito L System and Krull do not fit with the Analogizer layer. Solomon's Key does not meet timing even without it.
- Sega System 1/2, Galaxian hardware, Zero Team, Mr. Do!, Gals Panic II, Turtle Ship, Diamond Run, Dooyong and CPS3 cannot be integrated by the generator or do not close timing.
- The Berlin Wall, Dragon Gun and Locked 'n Loaded are pending core-specific work.
