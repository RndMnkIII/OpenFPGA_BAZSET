# P005 B01 release-candidate qualification (2026-12-12)

P004 is immutable and owner-tested. P005 changes only Pocket integration: initial incomplete frame withheld until native VS, audio startup guard and gain ramp, named mappable pause, Sega System 1/2-style game selector / clean FPGA reload, per-game Input and Interact presets. Board RTL unchanged.

## Evidence
- verification/P005_baseline_boot_reload.log: P004 emitted 46080 active pixels before first VS; owner intermittent Castle corruption is plausible but not proven caused by this protocol error.
- verification/P005_audio_profile.log: 478 full-scale output samples each for Castle and Unicorns; last clip frame 20, last nonzero frame 25. P005 suppresses startup transient without reducing steady-state gain.
- P005_video_receipt.txt, P005_pause_audio_receipt.txt: exact complete raster and signed unity amplitude; pause latch edge cases.
- P005_real_boot_reload.log: five loads, 180 complete native raster frames; no premature active video, no Castle-family startup audio in tested interval.
- P005_protocol_*.exit: nine titles, 27 full native frames, legal APF control words.
- P005_bridge_reload.log: four full real-asset asynchronous transfers; 1,183,744 payload bytes verified, four profile commits.
- P005_builder/receipt.txt: all nine ROM conversions and native GUI pass.
- P005_metadata_gate.log: complete package schema/checksum and immutable source gates pass.
- Quartus fitter/STA/assembly still require recorded successful completion and timing gates.

## Owner hardware acceptance before release
1. Back up P004 and install P005 private package to SD; use fresh defaults.
2. Cold-load Castle 10 times (including power cycle); repeat Unicorns 10 times. Confirm no corrupted first screen and no loud loading transient. Compare normal music, effects and volume.
3. From Core Settings > Arcade Game switch Castle -> Unicorns -> Do! Run Run -> Castle; then cycle through all nine named titles without manually leaving the core. Full reconfiguration is expected.
4. For every title test coin/start, each named action, orientation, and pause/resume. Test remapping Pause from R to a spare button and menu pause interaction. Soccer second stick: A/B/X/Y.
5. Play representative gameplay and test Pocket and Dock where possible. Record exact title and predecessor, cold/warm state, and video/log if an issue occurs.
6. Release gate: no hardware regressions, BAZSET confirmed upstream redistribution permission on 2026-12-12 and ROM-free archive. Distribution not authorized by a missing upstream license. Do not post private ROM-inclusive pack.

## Final build results
- Fit: 6369/18480 ALMs, 302/308 RAM, 8 DSP, 2 PLLs.
- STA: 76 positive slacks, minimum +0.123 ns; zero unconstrained clocks; four input and 23 output ports lack external I/O delays (standard APF limitation). No physical timing claim.
- Assembler: 0 errors, 0 warnings; compressed 1874644 bytes, reversibly bit-reversed.
- Packaging: P005_package.exit = 0; both archives passed ZIP CRC and all extracted SHA256 checks.
- Status: owner reported P005 working and confirmed upstream permission on 2026-12-12. P004 preserved.
ZIP C:\Users\bazba\Desktop\BAZSET_MrDosCastle_Family_Pocket_P005_PRIVATE_TEST_WITH_ROMS.zip bytes 1136670 SHA256 e4115ff32b4e32e329e143ad58852b2dd96febef5deb43e575ca9c5216105f4c
ZIP C:\Users\bazba\Desktop\BAZSET_MrDosCastle_Family_Pocket_B01_RC_P005_ROM_FREE.zip bytes 640769 SHA256 83e14efc7bb31623325f8f73cf47d63c54d2818d65b2cf80d1f5d9bb59f52d15
