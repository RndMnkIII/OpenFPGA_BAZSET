# Rebuild the owner-tested P117 source

The original shared board RTL and T80 component are provided in their project-relative directories.
The Analogue Pocket APF developer framework is a separately obtained vendor prerequisite: obtain
the authorized APF SDK and install the matching files into p117_gameplay_candidate/apf/.
See source_lock.json for exact dependency SHA-256 values, including pin_reference.qsf (the
Cyclone V target pin reference, to be supplied from the matching framework project).
The project assignments are relocated from the original machine; original RTL is unchanged.

Open p117_gameplay_candidate/ap_core.qpf in the matching Intel Quartus Prime environment.
Run Analysis & Synthesis, Fitter, Timing Analyzer, Assembler and compressed RBF conversion
using the APF developer instructions. Reverse the RBF bit order for the Pocket installable file
when required by the APF packaging workflow. No game ROMs are used to synthesize the core.
The release ZIP contains the original owner-tested bitstream, not a fresh rebuild.

Builder source is in ../tools; Python 3 with tkinter, and PyInstaller for the Windows EXE
(bundle p006_game_profiles.json alongside the application). Run p006_rom_builder.py without
arguments for the GUI, or --roms DIRECTORY --output DIRECTORY [--game SET_ID].
