# P007 minimum configuration dependency audit
Date: 2026-12-10
Pinned source c56e5bd3b592ddcaf8283b3d7443f66f900881cc.

Reviewed upstream component references only, not integrating or redistributing unclear files.

| Component | Evidence | Minimum test configuration decision |
| --- | --- | --- |
| SC-01 speech wrapper, RC filter, coefficient and phoneme data | bally.vhd invokes VotraxSound at line 748, RC filter at 767; O_SAMP_BUSY driven by Votrax status at 719. Arcade-Astrocade.sv feeds Votrax_Status into Gorf input status at 434. | Optional speech audio can be muted in a future authorized test, but handshake behavior is CPU-visible and cannot be arbitrarily removed or fixed to a constant without verification. Not proven bootable. |
| Cabinet lamp output | bally.vhd instantiates BALLY_LAMPS at 643; top-level cabinet build has external rank-light ports. | Pocket has no physical cabinet lights; exclude that optional presentation function if the retained hardware signal dependencies are checked. |
| Space Zap freeplay | Top-level comment explicitly identifies Space Zap freeplay at 511. | Not a Gorf release requirement. |
| BALLY_PATTERN | bally.vhd instantiates it at 579. | Treat as essential original hardware behavior; do not stub or omit in a purported playable build. Licence confirmation remains required. |
| BALLY_SPARKLE and BALLY_STARPOS | bally.vhd instantiates sparkle at 609. bally_sparkle.vhd includes star position logic at 205. Top-level enables sparkle for Gorf at 385. | Authentic visual hardware; do not assume missing graphics are harmless or release-ready. Separate permissions/data provenance remain open. |
| BRAM | bally_rams.vhd uses dpram at 146/164; top-level uses dpram/spram. | Generic Pocket-native memory infrastructure is a viable independent porting priority; equivalence tests needed for any authorized integration. |

Decision: prioritize a minimal test configuration with optional speech/cabinet features only after essential hardware source is cleared. No unverified 'mute speech' substitute for CPU handshake is approved, no playable RBF compiled, and no existing compilation interrupted. This is a dependency assessment rather than an implemented game core.

## P007 generic memory implementation and simulation
Added original `verification/pocket_byte_ram.sv` as a platform-neutral memory building block, with `tb_pocket_byte_ram.sv` synthetic tests. One read/write port, one read-only port; separately clocked; individually enabled byte lanes; synchronous read-first on A; bounds/valid gating; no initial data and no bulk array reset. A and B may access distinct addresses concurrently. Cross-port simultaneous access to an address being written is explicitly unspecified, and must be prevented by the eventual caller. Valid does not indicate initialized content. This is not a replacement for arbitrary donor dpram/spram drop-in use and not an integrated arcade memory bus.

Four parameter/clock configurations passed: 13 words × 4 bytes with 3/11 and 11/3 clock half-periods; 16 words × 2 bytes with 5/5; 1 word × 1 byte with 5/7. Tested byte preservation, same-port read-first, independent reads, non-power-of-two address rejection, distinct-address concurrent access, reset without erase and read valid. Complete Icarus/Python runner includes 138 Python tests, 26 HDL simulations and 53/53 compile/test checks (P007_PLATFORM_REGRESSION.json, local). Actual APF host-handler tests still passed both endiannesses. M10K RAM-style hint is present; only fitter/synthesis evidence will prove actual block selection, resource use, and timing. No Quartus jobs started or interrupted.

Both upstream permission enquiries remain unanswered. No game RTL/assets integrated or playable RBF built.
