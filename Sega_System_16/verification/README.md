# Verification

- Owner tested the T03 build on Analogue Pocket (2026-12-25). The released bitstreams are byte-identical to it.
- SDRAM controller simulation: 0 data errors.
- ROM Builder: 174 of 174 outputs match the tested pack.
- Pocket MRAs: 174 of 174 match with mra-tools-c.
- DIP defaults read back from the pack: free play off, 1 coin 1 credit on every set.
- [Timing](timing_summary.txt)
- Not run: the formal Golden Rule 63 boot-regression evidence gate.
