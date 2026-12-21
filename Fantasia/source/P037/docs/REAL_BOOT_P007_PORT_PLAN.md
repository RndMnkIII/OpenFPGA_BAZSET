# Real-ROM logical board harness port to P007: plan only

No change to P007 production RTL or source locks. No generation/compile/run
has been admitted for this harness port. Reuse the P004 verification-only
harness interface and ingress checks, but NOT its executable/model objects.

## Exact logical sources

- Replace reference/B96/rtl/baz_history_ddr.sv in the logical simulation source
  list with rtl/baz_history_ddr_pocket.sv (P007 QSF selects it).
  It has explicit lane-banked SDPRAM addresses/read enables and forwarding;
  model should exercise its actual RTL, never substitute old B96 history logic.
- The QSF still selects rtl/fantasia_core_pocket.sv and the actual FX68k
  sources. Use P007 copies of all 23 logical RTL and 3 initialization inputs;
  audit finalized P007 lock for exact SHA-256 and manifest/delta, rather than
  copying P006 lock or merely trusting timestamps. Verify all wrapper hierarchical
  monitor references remain valid. Source identity differs from P004; generate
  a new directory and tool stamps (expro02-realboot-p007), no old object reuse.
- Keep the complete production asset parser, clear, bitmap prime and owner
  checks; no fixture-size/CPU shortcuts. Pin timing/APF/physical memory still
  remain out of this functional model.

## PSRAM1 interface adaptation

P007 board exports ps1_count[7:0], ps1_burst_wdata[255:0]; PS0 remains the
old 5-bit count + 16-bit masked write. Verification wrapper must match exactly.
Represent host PS1 data as 16 uint16_t lanes (or eight uint32_t words), copy
Verilator wide ports explicitly by low-to-high word index; no truncation to
uint64_t. Convert PS0 write data to one lane. Update PS model request capture
with immutable accepted-lane array; read and write aperture checks.

P007 history bridge coalesces contiguous 64-bit logical writes in a four-word
collection buffer while a separate immutable 256-bit physical payload is in
flight. Physical writes counts 4/8/12/16 halfwords, full mask, aligned base.
Read chunks max 32 logical words = 128 halfwords, with four-beat reassembly.
Physical PS1 count must be a positive multiple of four up to 128 (read) or
16 (write); one completion after all write beats, one response per read beat;
preserve ordered response and independent PS0/PS1 state. Verify lanes in wire
order, low lane == ps1_wdata, accepted payload remains unchanged until physical
write completion (including fabric-only reset). Detect any early read acceptance,
misalignment, range, response count, unexpected writes and aperture crossing.
Use deterministic row-boundary stalls as before. The functional model does
not emulate pin-level timing or prove the physical watchdog.

Static unit matrix: all 4/8/12/16 write sizes including unique lane patterns and
delayed completion, read sizes 4/16/128 and tail chunks, row transition, count
boundary rejection, overrun, low-lane mismatch, concurrent PS0 mask/PS1
independence and stale payload lifetime. Validate wrapper ports and generated
adapter binding. Compile C++/Verilator checks only after separate resource
gates. P004 70-object baseline stage peaks can seed provisional measured
comparators (generation 61.6 MB, runtime TU 556.9 MB, largest PCH 577.4 MB,
adapter 384.6 MiB, link 83.9 MiB); do not blindly claim P007 exact peaks.

Separate gated generation, make normalization/dry-run, adapter/harness split
at -O0, runtime/PCH, at most 8 model TUs per single-job batch, hash every
object, link only complete manifest. Then one bounded private actual
Fantasia session using only owner-local ROMs via stdin. Keep P004 and P007
artifacts independent. Report CPU unique fetches, frame/nonblack/colors, audio,
sprite/PS1 traffic and line misses. CPU/raster-only passing is not title-screen
or release readiness. No ROM data or private images should be packaged.
