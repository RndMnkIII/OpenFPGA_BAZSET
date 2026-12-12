# P008 verification and owner confirmation
Owner tested P008 on a physical Analogue Pocket and reported "works perfect" on December 12, 2026. Previous P003 and P007 baselines remain intact locally. The release preserves the exact P008 bitstream.
- P007: all five titles booted; Start/Credit reversed, HeliFire silent, Space Launcher controls questionable.
- P008: corrected APF bit 14 Select/Credit and bit 15 Start. 90 individual control/profile tests passed, Space Launcher actual 1,400 gameplay frames; A thrust / Up alias and independent left/right confirmed.
- HeliFire 8035 external program bus corrected to select real sound ROM during fetch and board pins during MOVX read. 2,338 sampled DAC changes, 2,586 PCM transitions, six stereo I2S words validated.
- All five 90-frame boot tests: 45 matching frame/RAM hashes; 30 sampled independent MAME RGB matches inherited from qualified P004/P006, six native hotload sessions, pause and CRC rejection/recovery passed.
- Quartus 17.0.2: 3,901 / 18,480 ALMs (21%), 56 RAM blocks, 4 DSP; all 76 timing checks positive (minimum +0.118 ns), compressed 1,068,352 bytes.
- Full external PCB audiovisual parity, Dock and multiplayer not independently qualified. No copyrighted game ROMs distributed.
