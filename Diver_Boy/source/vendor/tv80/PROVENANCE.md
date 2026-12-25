# TV80 independently sourced Z80-compatible CPU — BAZSET Toki
Vendor: TV80 Z80-compatible processor by Guy Hutchison (2004), based on
Daniel Wallner's T80 VHDL implementation. Independent of JTFRAME/Jotego.
Original public source: https://github.com/hutch31/tv80
Pinned upstream commit: 66a131c38d05ef58b3d8c4f1507a72e6e4aa5d65
Acquisition date: 2026-11-21
Source checkout staged privately in ignored build/upstream_tv80/.
Source snapshot included: six unchanged files under rtl/, and the full
upstream LICENSE at vendor/tv80/LICENSE. No nested .git or binary ROMs.
Upstream RTL files have their own copyright and license notices.

License: PERMISSIVE MIT-style text in upstream LICENSE and TV80 source
headers (Copyright (c) 2004 Guy Hutchison). The original OpenCores
project is labelled BSD; the exact vendored files provide a complete
permission notice and disclaimer. Do not strip or replace these notices.
The BAZSET Toki project also vendors Jorge Cwik FX68K GPLv3; packaging
and redistribution require a complete combined license audit.

Do not confuse original TV80/T80 hardware with JTFRAME's downstream
T80 fork. No TV80 RTL was sourced from another BAZSET core's JTFRAME
directory or from an unsupported generated netlist.
Integration status: SOURCE CANDIDATE, not real PCB-sound acceptance,
not Quartus fitted, and not a complete Seibu sound system.

Required hardware: single shared 60MHz sys/video clock and fractional
Z80 CE at 14,318,181/(4*60,000,000). Use TV80's core cen port directly,
NOT divided/gated FPGA clock nets. YM3812 and OKI still require their
own qualified synthesis and audio oracle.
