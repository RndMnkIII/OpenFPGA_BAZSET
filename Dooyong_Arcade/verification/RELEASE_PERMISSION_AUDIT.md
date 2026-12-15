# Dooyong Arcade Pocket — release permission audit
Date: 2026-12-12
Scope: source and ROM-free public distribution; not a hardware or timing acceptance certificate.

## Permission conclusion
Upstream license grants permission for a modified port and redistribution, subject to GPL compliance. No additional personal permission request to shmupfan is required by the stated GPL license for this distribution. This is a licensing assessment, not legal advice or a claim of clearance for third-party game assets.
- Upstream https://github.com/shmupfan/Arcade-Dooyong_MiSTer
- Pinned revision 8f261968bd4dba40a359580fce1e913276a0f171.
- Local LICENSE is GPLv3; README and CREDITS.md expressly specify GPL-3.0-or-later for the combined work.
- GPLv3 sections 5/6: preserve notices, prominently mark modifications and date, distribute corresponding source under GPL (including exact RTL/configs/scripts required to rebuild), and offer source alongside binary at no extra charge. https://www.gnu.org/licenses/gpl-3.0.html
- T80: BSD-style VHDL file headers, provenance in rtl/vendor/t80/PROVENANCE.md; retain all original files, headers and notices including generated Verilog provenance. fx68k: GPL-3.0, retain LICENSE and PROVENANCE. jt51, jt6295, jt03/jt12 and jt49: GPL-3.0-or-later per upstream credits; retain exact LICENSE/provenance and copyrights. MAME behavioral references BSD-3-Clause; retain notices if included.
- APF top/common/bridge/controller files contain Analogue SDK license for Pocket development, explicitly preserving MIT/GPL precedence when required. Analogue's published release notes confirm clarification: https://www.analogue.co/support/pocket/firmware/1.1-beta-2 . Preserve original APF/Intel vendor notices; do not relicense proprietary vendor portions beyond their terms. Full original linked EULA could not be opened in current web lookup; do not claim independent legal clearance beyond inspected text.
- BAZSET port modifications, all necessary source and build scripts, exact release commit, source attribution, CREDITS and LICENSE must accompany the published binary. Do not publish upstream private ROM material, compiled simulation images, ROM staging or copyrighted game data. Include builder source and recipes with applicable notices; builder uses user-supplied ROMs, not bundled ROM data.
- Artwork is separate: no verified rights-cleared manufacturer asset obtained yet. Use rights-cleared art or a genuinely original system marquee instead; no assumption that GPL covers game art or brand assets.
- Public release gate: timing and hardware acceptance remain pending. P004 fit 16,481/18,480 ALMs, reported 85C system/video setup negative slack. Existing shared assembly gate rejects correct Pocket device; no controller modification or assembler run authorized as of this audit.
Decision: PASS upstream GPL permission (conditional on compliance). Public release is NOT READY; remaining source/package audit, artwork and engineering gate must be completed. No request to upstream author necessary merely to exercise GPL rights, although courtesy credit/contact is optional.

## Release decision superseding initial engineering hold
Owner tested P004 and explicitly authorized the public release with approved original marquee. Exact tested bitstream, corresponding source, no ROMs, native builder and GPL notices were audited. Timing remains failed (-10.791 ns); package and Library validators passed. See P004_PUBLIC_RELEASE_RECEIPT.txt. No claim of formal timing qualification.
