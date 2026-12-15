# Gorf B02 release qualification and known issues

Date: 2026-12-11. Owner confirmed the private P016 speech-enabled test package working on Analogue Pocket. Public B02/1.1.0 uses identical FPGA image, with only packaging/metadata and public ROM builder changes.

| Item | Evidence/status |
| --- | --- |
| Speech implementation | Independent SC-01 RTL, MAME BSD mathematical reference; separate upstream VHDL excluded |
| Speech sample equivalence | 12,268 samples bit-identical versus previous qualified pipeline |
| CPU speech activity | 500 ms local surrogate fixture: 30 strobe pulses, 6 commits, 11 ready edges |
| Audio transport | 20,951 replay PCM samples; expected silence for this fixture, no overruns |
| FPGA fit and timing | 6,461 ALMs, 99 RAM blocks, 34 DSPs; 76 timing checks nonnegative; minimum slack +0.097 ns |
| Hardware | Owner-confirmed World revision with speech |
| ROM builder | Public CLI reconstructed the exact tested 33,280-byte private asset; GUI syntax checked |
| Package validation | openfpga-validator 0.7.0 exit 0; missing Assets directory warning expected for ROM-free distribution |
| B01 upgrade | Rebuild asset using user-owned gorf.zip and votrsc01.zip; B01 asset incompatible |
| Program 1 | Builder verified, actual hardware not independently tested |
| Dock/multiplayer | Not independently qualified |
| ROM/speech data | Excluded from ZIP and source; seven generic equation-derived filter banks are not chip data |

Test sources are archived in verification/P016_SC01_TIMING. Private local fixtures and raw game-derived traces are not distributed. See BUILD.md, NOTICE.txt and RELEASE_SHA256.json.
