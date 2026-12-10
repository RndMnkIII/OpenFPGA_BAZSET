# Build the hardware-tested M14 source locally

## Prerequisites

- Intel Quartus Prime 17.0.2 Lite Edition with Cyclone V support (5CEBA4F23C8).
- Python 3.10+ for verification and local packaging.
- Your own legally obtained World-version game data, including the original CALC3 MCU ROM and the exact EEPROM initialization listed in LOCAL_INPUTS.json. These are intentionally not distributed.
- Keep both source directories at their existing relative locations; Quartus uses the donor directory as a search path.

## Local initialization

From the B_Rap_Boys folder, put your own CALC3 input at `source/B.Rap Boys/sim/roms/calc3_rom.bin`. Obtain the matching BSD-3-Clause MAME kaneko_calc3.cpp from its upstream project (see LOCAL_INPUTS.json) and put it at `source/B.Rap Boys/docs/mame/kaneko_calc3.cpp`. Use the pinned SHA-256 to identify the matching source. Run:

```powershell
python "source/B.Rap Boys/scripts/gen_calc3_decrypted_image.py"
```

Place the separately obtained matching EEPROM initialization at `source/B.Rap Boys/rtl/io/brapboys_eeprom.hex`. Verify the three local initialization files with:

```powershell
python verify_local_inputs.py
```

The CPU microcode tables and JT6295 filter coefficients are provided as HDL implementation dependencies, not game ROMs.

## Compile

Open `source/Brap_Boys_Pocket_P001/fpga_m14_oe/brap_pocket.qpf` in Quartus 17.0.2 Lite and compile the brap_pocket revision. Alternatively, from a Quartus-enabled shell:

```powershell
cd source/Brap_Boys_Pocket_P001/fpga_m14_oe
quartus_sh --flow compile brap_pocket
```

Check the fitter and STA results. M14 was owner-tested on hardware, but hold timing was not closed, so do not represent the compiled output as timing-qualified. Generate a raw binary configuration file (`output_files/brap_pocket.rbf`) using the project assembler settings.

## Local installation

After a successful compile, from the B_Rap_Boys folder run:

```powershell
python package_local.py
```

The script makes a local-only ZIP with the Pocket metadata, byte-bit-reversed configuration and ROM Builder. Extract it to your Pocket SD card root. Then use your own World ROM archive with the builder. **Do not publish the resulting ZIP**: this hardware baseline embeds locally derived protection initialization. Neither this source preview nor the local ZIP is an approved openFPGA Library release.

## Rebuild the Windows ROM Builder

In a Windows PowerShell shell:

```powershell
cd tools/rom_builder
.\build.ps1
```

The checked-in executable matches the M14 owner-tested package byte for byte. Rebuilding may produce a different PE hash even from identical sources.
