# P016 SC-01 timing-equivalence verification

P016 refactors arithmetic scheduling, not the sound model. P015 reference modules here retain the original arithmetic with renamed module identifiers solely to permit concurrent simulation. No ROM or proprietary chip data is included. The owner-local private table is required only for the full speech-chip fixture, and must remain private.

## Reproduction
Run from the P016 project folder. Compile with Icarus Verilog -g2012 and top matching the test module, then vvp. Analog/IIR tests link core/sc01_analog_pipeline.sv and core/speech_iir3.sv with the corresponding reference modules. The gain test only needs sc01_analog_pipeline.sv (top tb_gain_exact). The full speech test also links core/sc01_prototype.sv, speech_param_store.sv, speech_ce.sv, sc01_timing.sv, sc01_digital_state.sv and speech_coeff_rom_sync.sv plus the three reference modules. It expects the privately built table at verification_private/private_sc01_params.hex; never commit or publish that file. No prerecorded speech is used.

| Test | Result |
|---|---|
| Analog directed Q14 | PASS (silence, polarity, split, closure, saturation, snapshots, overlap rejection) |
| Analog dual DUT | 1024 exact outputs; 264-cycle maximum latency; no overrun |
| Signed gain | 2144 inputs each for /15, /7, /10, exact |
| IIR dual DUT | 2070 exact outputs, 22 reset ages, 23 cycles |
| Full SC-01 dual DUT | 12268 exact outputs, no loss, AR identical, no overrun |

These are chip-model and arithmetic tests, not proof of real Pocket audio or gameplay. P016 uses 14.318 MHz and 756 kHz chip timing, with minimum 340 system clocks per sample. 264-cycle latency gives 76 clocks of margin. STA is a separate physical timing gate. P015 actual game CPU startup test is inherited only because all non-speech source hashes match; its surrogate AR does not validate the real mixed-language audio path.
