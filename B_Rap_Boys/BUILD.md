# Build M15 from source

- Intel Quartus Prime 17.0.2 Lite with Cyclone V support (5CEBA4F23C8).
- Python 3.10+ for local packaging and verification.

This M15 project uses runtime CALC3 and EEPROM initialization. No game data or MAME references
are required to compile the FPGA. The supplied CPU micro/nanorom tables, filter coefficients
and generic APF build ID are implementation dependencies, not arcade ROM dumps.

Verify the active source and project identities with python verify_local_inputs.py (no ROM required).
Keep the existing directory structure and original upstream license notices.

From a Quartus-enabled shell:

    cd source/Brap_Boys_Pocket_P001/fpga_m15_runtime
    quartus_sh --flow compile brap_pocket

Review Map/Fit/STA/Assembly reports; the distributed preview has negative minimum slack and
is not timing-qualified. The RBF must be compressed. Run python package_local.py from the core
folder to package a local build with the same metadata and builder. Do not publish unvalidated builds.

The older M14 source baseline remains in repository history at
860324a6893d04a06fbabec2ef73fca8a62e99d0; the active M15 project is
fpga_m15_runtime, not the old fpga_m14_oe project.

## Rebuild the builder

On Windows run tools/rom_builder/build.ps1 in PowerShell. The portable Python/Tkinter builder
does not need compilation; see its README. Runtime ROMs and downloaded MAME files stay local.
