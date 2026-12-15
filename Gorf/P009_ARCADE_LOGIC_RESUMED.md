# P009 — arcade logic integration resumed

Date: 2026-12-11

## Licensing and provenance

[MacroFPGA clarified the arcade-module GPL scope](https://github.com/MiSTer-devel/Arcade-Astrocade_MiSTer/issues/32#issuecomment-7602860837) for the modules requested except bram.vhd, whose original provenance he could not establish. He described the star-position intervals as measurement-derived from MAME. [BAZSET acknowledged the reply](https://github.com/MiSTer-devel/Arcade-Astrocade_MiSTer/issues/32#issuecomment-7621549694), requested source headers, and is using an original inferred RAM replacement. The pinned top-level header specifies GPL-2.0-or-later; preserve the actual per-file notices and confirm the version on the newly clarified files as upstream adds headers.

The separate [speech wrapper / coefficient clarification](https://github.com/shufps/votrax-sc01a-vhdl/issues/4) remains open and unanswered at this checkpoint. Original game and phoneme ROM data remain external. No speech RTL or unknown-provenance RAM implementation was imported into the P009 candidate. This is not a licence grant for third-party ROM data.

## Private source-only work

- Staged 17 pinned, explicitly licensed or author-cleared arcade and T80 VHDL files, with hashes and provenance. The original sources are unchanged; redundant entity-binding syntax and a VHDL-2008 reserved identifier were adapted in a separate candidate copy.
- Original inferred dual-port 2,048 x 8 RAM candidate replaces the unidentified upstream implementation. Verified every address on both ports, write-through output, enable, chip-select and distinct-address simultaneous writes. Same-address dual write is explicitly unsupported pending board-level collision verification.
- Actual BALLY hierarchy elaborates in GHDL 6.0.0. The three intentionally excluded Seawolf, Votrax and RC-filter components remain unbound; no claim about speech or complete gameplay.
- Synthetic NOP stream exercised 16,383 distinct BIOS fetch address changes, 249,648 pixel enables, 1,104 horizontal sync rising edges and 5 vertical sync rising edges over 35.11528 ms; even/odd high-score RAM readback passed. These are activity counts, not a calibrated frame-rate or image-accuracy claim.
- Actual Z80 synthetic program wrote both byte lanes and read/copied through the arcade memory path. A second synthetic program jumped to Gorf's specific D080-D084 RAM instruction aperture and performed the expected store.
- The actual BALLY pattern board copied four synthetic bytes, honored a stalled read and returned the Z80 bus.
- Original 16 KiB external program store verified all addresses twice, reload/reset, and rejected partial, out-of-order, duplicate and overflow transfers. CPU-reset-gated integration with actual BALLY executed a synthetic program after completion and passed RAM read/write checks.
- GHDL synthesis recognized the 2,048 x 8 and 16,384 x 8 arrays as inferred RAM. This is not a Quartus mapping, fitting or timing report.

Next: wire the new memory/controller path to the previously qualified Pocket host CDC and video/audio/input shell, verify Gorf control rows and raster timing, and resolve/replace the remaining speech wrapper/filter components and load authorized speech data separately. No playable RBF, public ZIP or game ROM was produced. No Quartus run started.
