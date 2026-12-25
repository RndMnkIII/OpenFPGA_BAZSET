# Verification

- Owner tested the T02 build on Analogue Pocket (2026-12-25). The released bitstreams are byte-identical to it.
- SDRAM controller simulation: 600 reads at each core clock, 0 data errors, 0 timing-rule errors.
- ROM Builder: 74 of 74 outputs match the ROMs in the tested pack.
- Pocket MRAs: 74 of 74 match with mra-tools-c.
- [Timing](timing_summary.txt)
- Not run: the formal Golden Rule 63 boot-regression evidence gate.
