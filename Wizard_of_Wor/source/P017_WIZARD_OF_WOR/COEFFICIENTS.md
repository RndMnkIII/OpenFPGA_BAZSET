# SC-01 coefficient generator qualification
Date: 2026-12-11. Separate B02 development evidence; not a release.
## Inputs
No game ROM, Votrax ROM, samples or data dumps are used by gen_filter_coeff.py. Its generic switched-capacitor filter equations and constants are mathematically adapted from the BSD-3-Clause MAME source, copyright Olivier Galibert, `src/devices/sound/votrax.cpp`. The generator retains the BSD licence.
## Reproduce
```powershell
python gen_filter_coeff.py --master-hz 756000 --out generated_filter_coeffs_756000
```
The 756 kHz device clock was selected by examining local MAME 0.289b machine metadata, corresponding to 42 kHz output and 21 kHz chip state update. Earlier 720 kHz and 738280 Hz study output is stored separately; those are not the qualification target.
## Output
Both expanded and reduced banks, each row 7 signed Q3.20 coefficients, ordered b0,b1,b2,b3,a1,a2,a3; feedback already negated. Text `{expanded|reduced}_{bank}.hex` contains a 6-digit coefficient per line. `{expanded|reduced}_{bank}_bundle.hex` contains a 42-digit 168-bit bundle per line, b0 occupying bits 23:0; a3 bits 167:144. All output is generic calculated filter coefficients, not voice recordings or phoneme parameters.
Bank lengths: F1=16, F2v=512, F2n=512, F3=16, F4=1, FX=1, FN=1. F2 index = 16*F2 + F2Q. JSON includes the tables, format and metrics.
## Results at 756000 Hz
- Python test exited 0 on barry_rog.
- All 1,059 coefficient settings; both expanded and reduced variants tested against signed 24-bit fixed-point recurrence, 512 samples of static unit impulse, no clipping.
- Largest effective pole radius 0.9995279312 (<1).
- Max signed coefficient magnitude 2,086,830, within 24 bits.
- Max reduced-coefficient quantization error <4.77e-7.
- Fixed-point recurrence worst unit impulse deviation: expanded 0.0004823, reduced 0.0009843.
- Bundle files verified for length and line width; log coefficient_test_756000.log.
## Numerical design notes
Standard-filter third-order response contains a paired pole and zero at z=-1. The expanded bank preserves the cancellation exactly in integer coefficients; nevertheless truncated recurrence arithmetic may excite the marginal mode. Reduced banks cancel that common factor; dynamic coefficient transitions and rounding must be checked against MAME before selecting final implementation.
Noise-shaper source formula has a pole almost exactly at +1, quantizing to +1 in Q3.20. Removing this nearly cancelling DC pole/zero avoids a fixed-point integrator. Direct floating response checked at 20,100,500,1000,4000,8000,16000 Hz, matches within 1e-8 relative or 1e-12 absolute before quantization.
## Open limitations
This is only coefficient and isolated recurrence qualification, not proof of dynamic waveform parity, phoneme decoding, speech intelligibility or game audio integration. Full RTL and reference waveform testing, level scaling, long-silence residual and fit/STA remain mandatory. Do not claim speech restored from this test alone.

## Synchronous ROM alternative
`speech_coeff_rom_sync.sv` preserves all seven bank outputs and formats; only adds the clock input. Addressing is sampled on a rising edge, outputs valid after that edge and held through subsequent address changes until the next rising edge. There is intentionally no reset; the consumer must allow the first edge before use. Indexed banks use an M10K RAM-style hint; physical allocation remains unmeasured until actual synthesis. The combinational prototype is preserved.
```powershell
& 'C:\iverilog\bin\iverilog.exe' -g2012 -s tb_speech_coeff_rom_sync -o coeff_rom_sync.vvp speech_coeff_rom_sync.sv tb_speech_coeff_rom_sync.sv
& 'C:\iverilog\bin\vvp.exe' coeff_rom_sync.vvp
```
Exit 0. Verified all 1,059 unique rows against independent flat coefficient-file reads, every 24-bit bundle field, no X after startup edge, and outputs remain stable between clock edges and across falling edges. Evidence: coefficient test `coeff_rom_sync_test.log`.
