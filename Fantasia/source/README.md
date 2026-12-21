# EXPRO-02 Pocket source

This folder contains the corresponding source for the P037 Pocket release and its standalone native ROM Builder.

## P037 FPGA source

P037 is the owner-selected final candidate. The project file is P037/ap_core.qpf. The P037 source lock is P037_SOURCE_LOCK.json; the underlying B96 snapshot lock is P037/reference/B96/SOURCE_LOCK.json. The original APF shell, Intel generated IP, BAZSET RTL, B96 source, MRA input recipes, FX68K vendor source and their original license notices are retained.

The source snapshot includes the exact P037 build log. The installable Pocket bitstream in the package is the byte-reversed representation of the original P037 RBF; the original RBF hash and size are recorded in BUILD.md and RELEASE_SHA256.json.

## Native ROM Builder

rom_builder/ contains Builder.cs, manifest.json, app.ico and logo.jpg used to produce BAZSET_EXPRO02_ROM_Builder.exe. The manifest contains only MRA recipe XML, source ZIP names, CRCs, selectors and expected output hashes; it contains no game ROM data.

Build the GUI with the .NET Framework C# compiler, targeting winexe and embedding manifest.json and logo.jpg as resources. The shipped builder passed GUI smoke plus 34/34 local output parity checks, including Miss World 2002 (missw02) using the exact local MAME archive. The included source was also rebuilt with the workstation .NET Framework C# compiler; the rebuilt executable passed GUI smoke and 34/34 output hash/size checks. Its binary is not byte-identical to the shipped EXE under this compiler environment; see rom_builder/SOURCE_REBUILD_PARITY.json. The independent MRA+EXP2 path also passes 34/34 real-archive parity; see the receipt under mra/.

## License and notices

BAZSET-authored code is GPL-3.0-or-later. FX68K is GPL-3.0-or-later by Jorge Cwik; upstream: https://github.com/ijor/fx68k. Analogue APF and Intel generated-IP notices are retained verbatim in the source files. See NOTICE.txt and the individual LICENSE files. The original B96 snapshot is hash-locked and includes the upstream notices.

No arcade game ROMs or MAME ZIP archives are included.
