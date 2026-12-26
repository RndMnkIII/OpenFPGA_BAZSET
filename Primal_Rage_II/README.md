<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OPENFPGA COLLECTION</a></strong>

<img src="../docs/assets/readme/primalrage2.jpg" alt="Primal Rage II experimental artwork" width="800">

# Primal Rage II

**Atari · Sony ZN-1 · ANALOGUE POCKET · Arcade**

![PLATFORM](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![STATUS](https://img.shields.io/badge/STATUS-EXPERIMENTAL-b7791f?style=for-the-badge) ![CORE](https://img.shields.io/badge/CORE-0.83.0--experimental-555?style=for-the-badge)

[![Download experimental core](https://img.shields.io/badge/DOWNLOAD-EXPERIMENTAL_CORE_ZIP-b7791f?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Primal_Rage_II/PrimalRageII_Pocket.zip) [![ROM Builder](https://img.shields.io/badge/DOWNLOAD-WINDOWS_ROM_BUILDER-238636?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Primal_Rage_II/BAZSET_PrimalRageII_ROM_Builder.exe)

[ROM Builder guide](../docs/ROM_BUILDER_GUIDE.md) · [MRA recipes](mra/README.md) · [Source](source/) · [Build notes](BUILD.md) · [All BAZSET cores](../)

</div>

---

> **Experimental preview — version 0.83.0.** This is an in-development port, not a finished or fully tested release. Expect graphical, audio, loading and gameplay issues. The download does not include game ROMs, BIOS data or the hard-disk image.

## Welcome

Primal Rage II is the unreleased sequel to Atari's prehistoric fighting game. This Pocket project runs the arcade test build identified by MAME as **Primal Rage II (Test Version 0.36a)**, using the Sony ZN-1 platform and its custom Atari board.

The current experimental build has been reported working on a real Analogue Pocket: it can boot, play the intro and attract mode, and reach fights. That is a useful milestone, but it does not mean the game is finished or that every match, character, control path or Pocket feature has been verified.

## At a glance

| | Details |
|---|---|
| Game | Primal Rage II (Test Version 0.36a) |
| Arcade manufacturer | Atari |
| Arcade period | 1996–1997 prototype |
| Arcade platform | Sony ZN-1 with custom Atari top board |
| MAME set | `primrag2` |
| Required BIOS set | `coh1000w` — Time Warner ZN-1 |
| Players | 1–2 |
| Original controls | 8-way joystick, 6 action buttons per player |
| Pocket platform | Analogue Pocket / openFPGA |
| Core version | 0.83.0-experimental |
| Release state | Experimental preview / in development |
| Game data included | No |

## What is working — and what is not

The current owner test report confirms that the build boots on Pocket and reaches the intro, attract mode and fights. The following issues remain known:

- **Animation:** fight animation can look uneven, with missing frames.
- **Audio:** crackling or short beeps can occur around game start.
- **Graphics:** background corruption has been observed. A correction in this build has only been tested in simulation and partly on hardware.
- **Loading:** loading screens are slow, and fights can pause briefly while data is read from the SD card.
- **Start/reset:** an earlier build reset the core on the first Start press after loading; a second attempt worked. Treat this as a historical warning, not a confirmed current-build failure.
- **Unverified Pocket features:** Dock operation, sleep/resume, save states and two-player play have not been verified.

This list describes the current test status, not a promise that the problems are limited to these items.

<a name="guide-buttons"></a>

## 🎮 Analogue Pocket controls

The mapping below is transcribed from the two controller definitions in the shipped `input.json`. Both player definitions use the same layout.

| Pocket input | Game action |
|---|---|
| D-pad | 8-way movement |
| X | Punch 1 |
| Y | Punch 2 |
| L | Punch 3 |
| A | Kick 1 |
| B | Kick 2 |
| R | Kick 3 |
| Select | Coin |
| Start | Start |

The core metadata defines six action buttons for each player. The D-pad supplies directional movement; the six named action buttons are mapped exactly as shown. Two-player operation is not yet verified on Pocket.

<a name="guide-board"></a>

## 🛠️ Original arcade hardware

Primal Rage II runs on **Sony ZN-1**, a PlayStation-derived arcade platform. MAME identifies the game as a standard Time Warner ZN-1 main board with a custom Atari top board. The documented board includes a Sony CXD8530CQ processor, CXD8561Q graphics hardware, PlayStation SPU audio, a CAT702 security device and an IDE hard disk.

The original arcade machine is horizontal 4:3. MAME's machine record lists a 640 × 480 raster display at 60 Hz, two players and six buttons per player. The shipped Pocket video metadata offers several 4:3 scaler modes, including 640 × 240, 320 × 240, 256 × 240, 368 × 240, 512 × 240 and 640 × 480 / 512 × 480 / 368 × 480 modes. These are Pocket scaler choices, not a claim that the original arcade board used each of those output timings.

**Technical references:**
- [MAME — Sony ZN driver and Primal Rage II board notes](https://github.com/mamedev/mame/blob/master/src/mame/sony/zn.cpp)
- [MAME machine record — primrag2](https://data.spludlow.co.uk/mame/machine/primrag2)
- [Museum of the Game — Primal Rage II (Test Version 0.36a)](https://www.arcade-museum.com/tech-center/machine/primrag2)

<a name="guide-history"></a>

## 💡 Did you know?

- **It was a prototype, not a commercial arcade release.** MAME identifies the preserved set as test version 0.36a.
- **It is a ZN-1 game, not a cartridge-only conversion.** The original board uses a hard disk as well as separate program ROMs and a Time Warner ZN-1 BIOS.
- **The Atari board is customised.** MAME's driver notes describe a standard ZN-1 main board with a custom Atari top board.
- **The disk matters.** The Pocket builder creates a fast-load image using data from the supplied raw disk image; the program ROMs and BIOS are separate inputs and cannot be recovered from the disk alone.

The game/version and hardware details above follow the MAME machine record and driver source. The experimental Pocket status is based on the local BAZSET release receipt.

## 📦 Required game files

You must provide your own legally obtained source files. **Nothing containing game ROM data, BIOS data or the hard-disk image is included in the ZIP.**

| Input | Required file | Purpose |
|---|---|---|
| Game ROM archive | `primrag2.zip` — MAME set `primrag2` | Game program ROMs and board data |
| BIOS archive | `coh1000w.zip` — Time Warner ZN-1 | Correct BIOS for this Atari board |
| Raw hard-disk image | `primrag2.vhd` | Game disk data used to build the fast-load image |

### Game ROM archive

Use MAME 0.289 set `primrag2.zip`. The builder checks these entries:

| File | CRC-32 |
|---|---|
| `pr2_036.u14` | `c86450cd` |
| `pr2_036.u16` | `3ee39e4f` |
| `pr2_036.u15` | `4b24bd54` |
| `pr2_036.u17` | `3681516c` |
| `tw02` | `583e8e1c` |
| `at28c16` | `62c21283` |

### BIOS archive

Use the **Warner / Atari** BIOS archive `coh1000w.zip`. The builder checks:

| File | CRC-32 |
|---|---|
| `msm27c402zb.ic353` | `45e8a4b4` |
| `tw01.ic652` | `1cac067e` |

Other ZN-1 BIOS archives such as `coh1000a`, `coh1000c` and `coh1000t` are for other boards and are not substitutes for this game.

### Raw hard-disk image

The builder expects `primrag2.vhd` as a raw image with exactly **1,081,737,216 bytes**.

| Check | Expected value |
|---|---|
| File | `primrag2.vhd` |
| Size | 1,081,737,216 bytes |
| SHA-256 | `791c03d81e21ad16b9cd01206c94a5efae12cc1e2b055a1c01f096de74b75fa0` |

If you have MAME's `primrag2.chd`, the documented conversion suggestion is:

```powershell
chdman extracthd -i primrag2.chd -o primrag2.vhd
```

**Important:** this CHD-to-VHD conversion is a suggested route and has not been tested by BAZSET. Verify the resulting raw image with the size and SHA-256 above.

## 📥 Installation and building the Pocket files

### Option 1 — BAZSET Pocket Manager

1. Open the [BAZSET Pocket Manager](https://bazset.github.io/OpenFPGA_BAZSET/pocket-manager/).
2. Enable experimental downloads in the manager settings.
3. Find Primal Rage II and install the experimental core to your Pocket SD card.
4. Keep your own `primrag2.zip`, `coh1000w.zip` and `primrag2.vhd` together in a folder on your PC.
5. Run the BAZSET ROM Builder to create the required Pocket files.
6. Copy `primrag2.vhd` to `Assets/primalrage2/common/` yourself. The manager does not copy this large disk image.

The manager adapter output is recorded as verified in the current release receipt. The disk image remains a manual copy step.

### Option 2 — Manual installation

1. Download the [experimental Pocket ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Primal_Rage_II/PrimalRageII_Pocket.zip).
2. Extract it and copy the `Assets`, `Cores` and `Platforms` folders to the root of the Pocket SD card.
3. On your PC, place `primrag2.zip`, `coh1000w.zip` and `primrag2.vhd` in one folder.
4. Run [BAZSET_PrimalRageII_ROM_Builder.exe](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Primal_Rage_II/BAZSET_PrimalRageII_ROM_Builder.exe).
5. Select the folder containing the three source files, then choose the root of your Pocket SD card as the output destination.
6. Press **VERIFY & BUILD ROM** and wait for validation and conversion to finish.
7. Confirm that the builder has written the required files to `Assets/primalrage2/common/`.
8. Copy `primrag2.vhd` into that same folder if it is not already there, then safely eject the card.
9. On the Pocket, open **openFPGA → Arcade → Primal Rage II**.

### Files created by the builder

| Pocket output | Created from |
|---|---|
| `bios.rom` | Warner / Atari BIOS archive |
| `board.rom` | Required game and board ROM data |
| `fastload.rom` | Program ROMs plus disk data read from `primrag2.vhd` |
| `primrag2.vhd` | Raw hard-disk image copied to the Pocket |

The BIOS and program ROMs are separate physical board components. The hard-disk image does not replace either ZIP archive.

## 🧰 MRA recipes and manual conversion

The Pocket does not load MRA files directly. The two checked-in recipes document the BIOS and board ROM conversion:

- [MRA recipe guide and checksums](mra/README.md)
- [BIOS recipe](mra/primrag2_bios.mra)
- [Board recipe](mra/primrag2_board.mra)

The recipes can create `bios.rom` and `board.rom` using `mra-tools-c`. **They cannot create `fastload.rom`**: that file requires the raw disk image and the BAZSET Windows ROM Builder. The release receipt records that recipe parity was checked under earlier `.bin` output names and was not rerun after the output rename to `.rom`. Do not read that as a fresh post-rename parity test.

## 🧪 Build and verification status

The local release receipt for version 0.83.0-experimental records:

- Build identifier: **P083 seed 7**.
- Shipped bitstream SHA-256: `308331fc4eb8d42f6546b9d12578992f3989b0e2277ecd6a94b991783ccdc23a`.
- Pocket ZIP size: **1,050,184 bytes**.
- The ZIP contains no game ROMs.
- The builder output list includes `bios.rom`, `board.rom`, `fastload.rom` and the copied `primrag2.vhd`.
- Manager adapter output is marked verified.
- The P083 timing summary reports **+0.049 ns worst slack** and no negative timing checks.
- A rebuild from the published source folder layout has **not** been attempted.
- Gameplay screenshots are not yet part of the release evidence.

The ROM builder and the FPGA core have different test scopes. Successful file validation does not prove every game scene or every Pocket feature works correctly.

## Developer information

- [Build instructions](BUILD.md)
- [MRA recipes and checksums](mra/README.md)
- [Release receipt](RELEASE_RECEIPT.json)
- [Source tree](source/)
- [Credits and third-party notices](NOTICE.txt)
- [ROM Builder guide](../docs/ROM_BUILDER_GUIDE.md)
- [Compatibility dashboard](../docs/COMPATIBILITY.md)

### Credits and licensing

- **Primal Rage II / ZN-1 arcade logic:** Meathax (Andrea Bogazzi), used with permission as recorded in [NOTICE.txt](NOTICE.txt).
- **PlayStation-derived CPU, GPU, SPU and related logic:** PSX_MiSTer contributors, including Robert Peip (FPGAzumSpass) and Sorgelig; see the bundled notices.
- **Pocket adaptation, integration, ROM Builder and packaging:** BAZSET.
- **Licensing:** the combined work is distributed under GPL version 2 or later, with component-level notices and licences retained in the source tree. Read [NOTICE.txt](NOTICE.txt) and [THIRD_PARTY_NOTICES.md](source/reference_pocket_psx/THIRD_PARTY_NOTICES.md) before reusing components.

Primal Rage II and its artwork are the property of their respective rights holders. This project is an independent preservation and compatibility effort and is not affiliated with or endorsed by Atari.

---

<div align="center">

## Follow BAZSET

Follow the arcade builds on [Patreon](https://www.patreon.com/c/bazset), catch releases on [X / Twitter](https://x.com/bazset_), and join the community on [Discord](https://discord.gg/epjZXhukK).

**Happy Gaming!**

</div>
