# EXPRO02 Pocket P002: metadata and resource preflight
Status: DRAFT / NOT INSTALLABLE. No Quartus invocation by this workstream.

## Staging and contracts
The generated internal staging tree is metadata/release_candidate/SD_ROOT. Its sibling ROM_BUILDER_SOURCE preserves builder-relative tools, docs, exact MRA metadata and licenses. No ROM binary or archive is copied, no .rbf/.rbf_r or signature placeholder is generated, and no artwork is assumed. PACKAGE_MANIFEST.json hashes the staged payload but does not claim a hardware qualification. Gate before handing to owner: real bitstream must be generated and linked to exact P002 source/fit/STA evidence; validate bit reversal and compression, accepted target firmware, physical boot, each board mode, orientation, palette, audio, controls/DIP, asset-load error recovery and at least a multi-game reload cycle. The actual date/version are to be replaced on release. Owner hardware-test approval and public distribution approval remain separate.

* Cores/bazset.EXPRO02, platform expro02, read-only common Assets/expro02/common slot ID 0.
* Exactly 0xB00010 (11,534,352) bytes, extension .bin. Omitted filename intentionally lets APF choose an asset. Parameters bit 3 only; no user-reloadable bit until the hardware loader is qualified.
* No nonvolatile slots, sleep unsupported, no link/cart power, and analog output unsupported. Dock enabled per current manifest schema, not tested.
* Firmware 2.3 is a conservative provisional declaration, not proof of minimal compatibility; update after real device tests.
* APF variant array empty on purpose: 9 actual board modes encoded in EXP2, while APF variant list is limited to 8.
* 34 exact title mappings from all nine modes; 68 per-asset input/interact presets matching the builder filenames. Validated all MRA SHA-256, selector and size with target catalog; 16 portrait and 18 landscape.
* Platform year 1990 from locked Gals Panic MRA; label Kaneko / Comad represents the family, not exclusive authorship for every title.
* Core metadata date is development metadata only; never publish 0.2.0-p002-dev as a stable release.

Verified against official current APF definitions, links recorded in manifest, and local Qix P036 structure (reference only). Local structural and consistency validation is not an APF firmware simulation/validation.

## M10K estimate (no synthesis claim)
Input evidence: P001 ledger records B96 seed17 exact fitted 532 blocks partitioned 256 bitmap + 128 CPU WRAM + 81 rest of arcade hardware + 67 MiSTer platform wrapper. P001_CHECKPOINT.json records 209 remaining gameplay block estimate (128+81), target 308. B96_BUILD_EVIDENCE.json links source/placement and timing; raw B96 fitter resource report not included in release ZIP. Treat counts as inherited measured B96 evidence, not a new independent Pocket fit. Cyclone V E member A4 has 308 M10Ks (Intel Cyclone V Device Handbook, Volume 1, embedded memory capacity table 2-1: https://cdrdv2-public.intel.com/666995/cv_5v2-683375-666995.pdf); project APF QSF device is 5CEBA4F23C8.

| Bucket | Physical or evidence | Nominal M10K | Planning allowance | Risk |
| --- | --- | ---: | ---: | --- |
| Retained gameplay incl. CPU WRAM | B96 fitted partition retained | 209 | 209 | Pocket mapping may differ |
| Bitmap backing memory | PSRAM0, 256 KiB | 0 | 0 | Deadline/physical proof required |
| Sprite history backing memory | PSRAM1, external | 0 | 0 | Deadline/physical proof required |
| ROM / scratch | SDRAM external | 0 | 0 | Physical timing proof required |
| Coherent bitmap pair line cache | 2 x 256 x 32-bit; 16,384 logical bits | 2 | 8 | If per-byte lanes need independent inference, up to 4 lanes per cache; additional replication not bounded |
| APF async FIFO | FIFO_AW=8, 256 x 32 = 8,192 logical bits | 1 | 2 | Mixed clocks; inference may use logic or extra RAM |
| Mailbox table | 64 x 32 = 2,048 logical bits, small response/parameter registers | 0 | 1 | Reset/read semantics likely logic; check actual MAP |
| APF shell | APF top/bridge/pads; no mf_datatable instance in reference top | 0 | 1 | Reference QIP compiles mf_datatable 256 x 32, currently no live instance; verify synthesis |
| Other new adapters | PHY/session/scaler/I2S/controls chiefly registers, small arrays | 0 | 1 | Unmeasured; do not assume no logic growth |
| Planning total | Nominal candidate only; not a hard bound | 212 | 222 | 96/86 blocks headroom at estimate only |

No 308-block fit guarantee. The cache byte enables and explicit read forwarding may prevent ideal M10K mapping; asynchronous FIFO should infer block RAM rather than 8,192 logic bits. Check resource-by-entity after MAP for cache, stream FIFO and CPU WRAM; inspect any unexpectedly replicated blocks. If mapping misses, first split cache into byte lanes with a single canonical write port/read-port forwarding and prove exact coherent read/write semantics; only then consider relocating more CPU RAM. The B96 arcade core and proven baseline should remain untouched unless simulation evidence justifies changes. ALM/LAB, PLL and IO placement/timing not predicted by this memory-only estimate; Quartus must measure. No new resource process launched.

## Provenance/publication blockers
B96 source and APF source locks must be rechecked before final packaging; no editing donor source in place. Original BAZSET modifications GPLv3 per owner. fx68k (Jorge Cwik) GPLv3 notices retained. APF reference/vendor-generated IP license and applicable terms must accompany any redistribution; do not infer unrestricted APF rights from a local owner test. MRA files are layout metadata and not included game payloads; retained-source attribution/license audit still required. Exclude MiSTer platform/unused overlay and missing font generation files from Pocket compile. Staged ROM builder Python/Tk source is functional in tests; not an interactive/standalone Windows EXE verification. No third-party contacts, public issues/PRs, release, artifact upload, or real ROM-data package created. No trademarked artwork has been fabricated; authorized authentic art remains a release task.

Known issues remain explicitly unqualified: faint portrait seam on MiSTer B96 not claimed fixed by native Pocket orientation, high-score persistence disabled, real Pocket load/boot and all hardware checks pending. Keep B96 and P001 intact; verify source hashes before any hardware test package.

Staged builder CLI launched from ROM_BUILDER_SOURCE using python -B tools/rom_builder.py --list; exit 0, 34 exact variants (verification/package_preflight_staged_builder_list.log). No assets built or ROM data written.
