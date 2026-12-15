# Building the P001 (B01) Pocket core

The source directory contains the V10b fitted RTL and Quartus project with local source paths made relative. The original external RTL attachments were verified byte-for-byte against the fitted stage. No ROM data are included. The only MIF is a zero-filled APF build ID.

Use Quartus Prime Lite 17.0 in the source directory, project/revision ap_core; run map, fit, sta and asm sequentially. The exact target, pins and constraints are specified in ap_core.qsf and the SDC files. Enable compressed RBF generation and reverse the bits of each output byte (no byte reordering) to produce bitstream.rbf_r. See BUILD_QUALIFICATION.json for the actual fitted image and incomplete timing qualification. This relocated source distribution has not been independently rebuilt.

The Windows batch builder source and 57 profile recipes are under tools/rom_builder. The tested executable is included in the release ZIP. Use your own original MAME archives.

Original Sega System 1/2 implementation: MiSTer-X and Blackwine; BAZSET MiSTer enhancements and Pocket port. Third-party RTL retains its original headers and license notices. See LICENSE.
