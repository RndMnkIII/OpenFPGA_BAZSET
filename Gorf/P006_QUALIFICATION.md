# P006 synthetic platform qualification
Date: 2026-12-10

## Summary
The existing original generic Pocket adapter and offline tooling were hardened while upstream licensing clarification is pending. All tests use synthetic data. No game or chip ROM, unclear-provenance HDL, donor files, bitstream, or installable package is included.

| Qualification | P004 | P006 |
| --- | ---: | ---: |
| Python regressions | 67 | 138 |
| HDL simulations | 14 | 22 |
| Overall compile/test checks | 29 | 45 |
All P006 checks passed in Icarus/Python on the development computer with the locally installed compatible APF host-command handler (both endian cases). The full receipt, including fixture and donor SHA-256 hashes, is retained locally in P006_PLATFORM_REGRESSION.json.

## Workstream outcomes
1. Generic reset/CDC adapter: reproduced a rapid reset-entry/reset-exit loss with the pre-P006 adapter (active timeout, exit 1). The deferred-restart correction retains a loaded store's restart through busy CDC acknowledgement; it does not allow a premature boot without assets, and cancels a pending restart when reset is reasserted. Four clock ratios passed.
2. Generic video trace: 16 new tests cover frame timing, sync, blanking, RGB ranges, malformed trace data and rotation metadata.
3. Generic audio trace: 12 tests cover framing, signed channels, jitter, rate boundaries and truncation.
4. Offline builder: eight additional tests verify clean handling of malformed local input, size limits and safe output publication; exception handling normalized.
5. Generic ZIP checker: 14 new tests cover strict JSON, rotation, slot names/filenames and instance slot metadata; fixes reject malformed declarations without implying actual firmware validation.
6. Generic controller oracle: seven new tests, including 1,024 device transitions, simultaneous edges and reset/hot-plug coherence.
7. Generic video trace CSV: six tests and compatibility fix for zero-padded decimal values without removing prefixed integer formats.
8. Generic audio checker: eight tests enforce integer binary/PCM values and stereo frame arity; roundoff handling distinguishes timestamp numerical precision from physical tolerance.
9. Two-slot reset/reload: four clock ratios passed including reverse and interleaved asset admission, invalid requests, inactive read gating, reset during transfers and recovery.
10. Branding preview: exact three files verified; 2592-byte icon (matches approved Chack'n Pop donor), 171930-byte platform image, 111-byte About text. Not installable.

Runner now records actual Python count, input source digests and a stable check denominator on compile failures. A deliberately unattainable minimum count (139) was correctly rejected (exit 1).

## Remaining gates
- Hardware module licences: [Arcade HDL #32](https://github.com/MiSTer-devel/Arcade-Astrocade_MiSTer/issues/32), [Votrax #4](https://github.com/shufps/votrax-sc01a-vhdl/issues/4). No replies as of this checkpoint.
- No actual arcade hardware integration, original game or speech behavior, final user-supplied data manifest, resource utilization, timing closure, actual Pocket orientation, physical CDC, or gameplay tested.
- Generic interface assertions and digital simulations do not replace hardware timing analysis or firmware/package validation.
- No Quartus jobs started or interrupted.

## Independent final review
Ten distinct agents contributed in concurrency-limited waves across the ten workstreams and three independent reviews. The reviews found no severe regressions; local retests of asset/package and video/audio/PAD suites passed. Outstanding production checks: actual APF handler rapid reset sequences with both slots, synchronized reset release in each clock domain, host status during CDC transitions and residual read-valid gating, actual video orientation, audio capture timestamp precision, physical controller CDC/debounce, official package and bitstream validation. POSIX direct output on filesystems without hard-link support may fail cleanly; use a supported host filesystem. All are explicitly separate from the synthetic qualification result.
