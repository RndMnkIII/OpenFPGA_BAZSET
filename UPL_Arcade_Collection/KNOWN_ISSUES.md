# Known issues and testing limits

- P010 is owner-tested on real Pocket hardware. All 16 set images passed simulation ROM loading; not every revision has a complete physical playthrough.
- Dock, alternate-player behavior, and complete original-board audio waveform parity are not independently verified.
- Original arcade slowdown may remain. Measured CPU memory waits in the 1,350-frame Robo-Kid simulation were reduced by 87.5%; not a promise of zero slowdown.
- Atomic Robo-Kid setup is bypassed with R (P2 Start).
- Quartus timing passes, minimum slack +0.086 ns. RAM blocks 303/308.
