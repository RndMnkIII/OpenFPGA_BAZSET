# Verification

- Owner tested the T03 build on Analogue Pocket (2026-12-25). The released bitstreams are byte-identical to it.
- SDRAM controller simulation: 26,000 reads, 0 data errors, 0 rule errors.
- ROM Builder: 49 of 49 outputs match the ROMs in the tested pack.
- Pocket MRAs: 49 of 49 match with mra-tools-c.
- [Timing](timing_summary.txt)
- Not run: the formal Golden Rule 63 boot-regression evidence gate.
