# P005 post-MAP CDC binding audit (candidate, not an SDC)

Native P005 Analysis & Synthesis passed (0 errors, 223 warnings). Its Info
12128 elaboration identifies the typed hierarchies in
tools/discover_p005_cdc_endpoints.tcl. This is not proof of timing closure:
there is no verified TimeQuest register collection/clock graph or path count.
The helper only discovers names, counts and selector expansion from an
already-open timing netlist; it does not create one, start Quartus, change
constraints or install an artifact. Source it and call
expro02_discover_p005_cdc in a separately authorized post-MAP session, not
in the locked project SDC. Review all missing/ambiguous names, all duplicate
aliases, and all actual source/destination bit paths. Mock Tcl parser/control
flow exercised exact bracketed names, missing, ambiguous and duplicate
expansion; no vendor tool was invoked for this helper.

## Clocks and constraints

* HOST = clk_74a ~13.468 ns; SYS = game_pll outclk[0] ~20.833 ns;
  CAP = outclk[1] SYS+5.208 ns; MEM = outclk[2] SYS+10.417 ns;
  MCLK = audio_pll outclk[0] ~81.380 ns. These are requested RTL values
  pending actual generated clock period, phase and clock-graph verification.
* SYS/CAP/MEM are related. Keep SDRAM launch/capture and normal SYS-only
  paths timed, including PSRAM posedge/negedge gates. No set_clock_groups
  -asynchronous, no global false paths, no clock-domain-wide reset waivers.
  Host/PLL clocks share refclk but independent protocols deliberately cross
  them; bound only the specific endpoints. Do not waive related half-cycle
  paths.
* For real first-stage and bundled data crossings, use exact live matched
  collections and initially 12 ns maximum/0 ns minimum (provisional,
  conservative relative to HOST 13.468 ns and SYS 20.833 ns).
  For Gray buses also use set_max_skew between exact source and first-stage
  groups, per-bit connectivity, including duplicate expansion (the licensed
  Seta P058 prior project used set_max_skew -from $src -to $dst $bound).
  Max/min alone is not a proof of bus skew. Inspect actual min/max/skew,
  source/receiver clocks and stage1->stage2 timing after fit. Review any
  exception conflicts and ensure intended paths actually exist. Do not
  broaden collection to force a non-zero count.
* APF PHY SPI bridge_spiclk external candidate period 13.468 ns and
  bridge_1wire external asynchronous. Verify documented interface periods,
  external input/output delay and pulse-hold requirements; the 12 ns
  budget is provisional, not a substitute for those physical checks.
* MAP Warning 10335 shows async_reg/ASYNC_REG ignored in this Quartus 17
  project (loader, controls, clocks, AV, PSRAM). SDRAM cold_pipe's
  altera_attribute="-name SYNCHRONIZER_IDENTIFICATION FORCED" is recognized.
  Review targeted identification on genuine synchronizer chains in a
  successor only; do not mark payload registers or all async signals.
  Inspect fitted synchronizer placement/metastability report if supported.

## Exact logical crossing/retention plan

All names are source names under the elaborated hierarchy, not confirmed live
post-MAP names. '[n]' is literal bit index; arrows are logical relationships.
Keep same-clock second-stage paths normally timed.

| Block | Source -> first stage / destination | Domain | Expected logical count |
|---|---|---|---|
| loader FIFO | head_gray[8:0] -> head_m[8:0] -> head_s[8:0] | HOST->SYS | 9 each |
| loader FIFO | tail_gray[8:0] -> tail_m[8:0] -> tail_s[8:0] | SYS->HOST | 9 each |
| loader control | start_seq/end_seq/run_request/dip_req -> start_s/end_s/run_s/dip_req_s [0], then [1] | HOST->SYS | 1 each |
| loader control | start_ack/end_ack/dip_ack -> start_ack_h/end_ack_h/dip_ack_h [0], then [1] | SYS->HOST | 1 each |
| DIP bundle | dip_held[7:0]/[23:16] -> dip1_data[7:0]/dip2_data[7:0] | HOST->SYS | 16 |
| DIP mask | dip_held_mask[0]/[1] -> dip1_wr/dip2_wr | HOST->SYS | 2 |
| pad bundle | pad_mail payload -> dst_data bits {0..9,14,15,16..23,30,31} | HOST->SYS | 22 |
| pad offer | pad_mail offer -> offer_sync[0], then [1] | HOST->SYS | 1 each |
| pad ack | pad_mail ack -> ack_sync[0], then [1] | SYS->HOST | 1 each |
| AV PCM | audio_payload[15:0] -> latest_pcm[15:0] | SYS->MCLK | 16 |
| AV request | req_tgl -> req_meta -> req_sync | SYS->MCLK | 1 each |
| AV ack | ack_tgl -> ack_meta -> ack_sync | MCLK->SYS | 1 each |
| AV mute | controls pause -> mute_meta -> mute_sync | SYS->MCLK | 1 each |
| APF SPI | ibs rx_byte[7:0] -> rx_byte_1[7:0] -> rx_byte_2[7:0] | SPI->HOST | 8 each |
| APF SPI | ibs rx_byte_done -> synch_3:s03 stage_1 -> stage_2 -> o -> stage_3 | SPI->HOST | 1 each |
| APF SPI | bridge_spiss -> ibs synch_3:s02 stage_1 -> stage_2 -> o | pin->HOST | 1 each |
| APF pad | bridge_1wire -> ipm synch_3:s01 stage_1 -> stage_2 -> o -> stage_3 | pin->HOST | 1 each |
| APF POR | reset_n -> ibs/ipm synch_3:s00 stage_1 -> stage_2 -> o | HOST->HOST | normally timed |

MAP shows loader fifo_rtl_0 inferred 256x32 8192-bit simple dual port,
dual-clock same-address read/write undefined (Warning 276027). Verify actual
RAM clock port assignments and prevent same-address collision by pointer
invariant and coherent Gray constraints through reset, burst, wrap. Never
blanket-false-path the RAM's entire neighborhood. High pointer binary MSB
may alias Gray MSB (both value equal) and MAP reports this; verify actual
aliases. DIP high bytes are unused and expected pruned. DIP req/ack keeps
bundle stable until acknowledgment with extra settle cycle. Pad payload is
held until ack and captured after three extra SYS cycles; MAP reports split
10/12-bit payload mux and 22-bit dst_data; exact retention still needs query.
Audio payload held until ack. All mailbox bundles MUST retain exact bit
pairing; do not use broader wildcard partial subsets.

SPI bundled RX is captured continuously in host rx_byte_1 and rx_byte_2;
rx_byte_done passes through synchronizer and delayed host rx_byte_done_r_1/2.
Byte launched only once per four SPI clocks. Verify actual host phase/pulse
capture and data valid window including APF physical SPI transmit turnaround.
The unused endian_little constant-false synch_3:s01 within ibs is optimized
away; do not require it. SPI chip-select also asynchronously resets receive
logic; check release recovery/removal, and no general reset false path.

## Composite statuses and local reset release (not ordinary data waivers)

Loader boot_h[0] takes memory_ready (SD/PS0/PS1 init, PS fault, reset),
ready_h[0] board_start_ready, setup_h[0] setup_ready,
board_fault_h[0] board_fault||ps_fault||av_fault, running_h[0] run_enable.
clock_h[0] and clock_s[0] take clock_ok = both PLL locks; stream_fault_s[0]
takes composite host_fault. Every [1] is local; inspect complete actual
fan-in and first-stage timing. No fake source register binding. Consider
source-registering statuses in a successor, if needed, but preserve the
raw clock-lost fail-closed behavior in loader/control outputs.
clock_lost asynchronously asserts when clock_ok drops and clears only when
no host session. Raw PLL lock, configuration reset and game reset are
control assertions; check recovery/removal and synchronous release.

Loader host_rel[1:0] HOST and sys_rel[1:0] SYS separately release the local pointer/control logic after asynchronous config_reset assertion. Every same-domain stage remains normally timed. Clock POR por[15:0] (HOST), config_reset=por[15], and board_reset_pipe[3:0]
(SYS async assertion plus SYS-edge release) are distinct from APF reset_n.
SDRAM cold_pipe[1:0] SYS releases safe command output after local clock
recovery. PS0 and PS1 each have reset_meta->reset_sync SYS release and
clk_run->clock_run_meta->clock_run_sync SYS (clk_run async cleared),
clk_gate SYS negedge. Keep clock gate half-cycle checks, external PSRAM
clock/pin timing and generated clocks. Dropped clock/reset safe pin
behavior has a separate test; CDC review is still required.

pad_mail src_release[1:0] HOST and dst_release[1:0] SYS are local release
chains. Raw reset = board_reset||config_reset also resets functional flops
asynchronously, so source-release gates alone do not prove recovery/removal;
audit and consider local async-assert/synchronous-release functional reset
amendment in successor. AV audio_reset_meta->audio_reset MCLK, game_reset
async from composite runtime/fault logic; inspect recovery/removal, no
general waiver. AV latest_pcm/mute_sync posedge MCLK -> left_shift/right_shift,
audio_dac/audio_lrck negedge MCLK are related half-cycle paths, not CDC.
Forwarded audio_mclk = MCLK, external DAC pins are scal_audmclk/scal_auddac/
scal_audlrck. Video outputs are SYS posedge and forwarded related clock at
scal_clk; verify scaler DDR bit ordering and physical timing. Pin clock
relationship/IO timing constraints are mandatory separately from register
inventory.

## Stop/review gates

Inspect post-MAP exact live names, logical and expanded physical counts,
connected per-bit paths (and status fan-in), clock domains/edges, actual
retention/aliasing and unconstrained clocks/paths. Validate corrected
successor SDC includes first-stage bounds and Gray skew, scoped physical
IO and recovery/removal. Do not move to FIT on candidate-only notes or
assume this helper's mock is a timing pass; no timing results in this audit.


