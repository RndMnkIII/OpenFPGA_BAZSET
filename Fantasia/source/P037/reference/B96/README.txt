EXPRO02 Family, B96, exact build input snapshot

BAZSET's own core changes are distributed under GNU GPL version 3.
Original upstream component license and copyright notices remain in their respective files and are not replaced by this statement.

Credits: BAZSET for core integration and development; Jorge Cwik for fx68k;
Alexey Melnikov (Sorgelig) and MiSTer platform contributors for the MiSTer framework, video and memory infrastructure. Consult the source headers and vendor/fx68k/README.md for component-specific attribution. Intel/Altera generated PLL/IP source retains its original notices and applicable terms. CPU microcode, lookup tables and overlay font data are build-time FPGA implementation inputs, not arcade ROM dumps.
The overlay font file is supplied in the exact editable hexadecimal form used by this build; its historical generator tools/build_font.py was not present in the frozen source snapshot.

Build tools: Intel Quartus Prime Lite 17.0.2 (Cyclone V).
From this directory run:
  quartus_map EXPRO02 -c EXPRO02
  quartus_fit EXPRO02 -c EXPRO02 --seed=17
  quartus_sta EXPRO02 -c EXPRO02
  quartus_asm EXPRO02 -c EXPRO02
  quartus_cpf -c -o bitstream_compression=on output_files/EXPRO02.sof Arcade-EXPRO02B96.rbf

The project invokes the standard build-id generation script, so a rebuild at a different date may not be bit-for-bit identical.
The exact input hashes, canonical TimeQuest Tcl script and independent timing qualification are provided for reference. These are release snapshot inputs, not ROMs.
