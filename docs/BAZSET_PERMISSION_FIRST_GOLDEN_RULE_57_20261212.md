# BAZSET Golden Rule 57 — permission first for every new Pocket port

Owner directive, 2026-12-12. Effective immediately.

**Do not start porting an existing FPGA core to Analogue Pocket unless the right to publicly release the resulting core is established in advance.**

1. Identify upstream repository(s), revision, authors and every incorporated HDL/IP or other component.
2. Verify explicit licence terms cover modification, public source redistribution and compiled FPGA bitstream redistribution via GitHub and the openFPGA Core Library. Preserve attribution and applicable conditions. Public GitHub visibility is not itself a redistribution licence.
3. If any relevant licence is absent, TBD, ambiguous, incompatible, or requires permission, obtain explicit permission from the relevant rights holder before beginning port development. Record the source URL, licence or permission link/date, revision, conditions and scope in the project ledger. A general author friendship or permission for another author's project does not establish rights for third-party components.
4. Until permission is resolved, mark the proposed project **Awaiting permission**. Only provenance/licensing research and permission requests are permitted; no RTL porting, simulations, Quartus builds, or public distribution of that core.
5. Existing owner-tested ports pending permission remain frozen; do not publish their HDL, bitstreams, or release ZIPs. A status-only project page and link to the request are allowed. No original game ROMs in any public release.
6. If permission is refused or cannot be established, select a different licenced upstream core or an independently developed, release-clear implementation. Never treat attribution alone as permission.

This is a mandatory pre-port gate, not just a release-stage check. It does not change host-resource, timing or verification rules.
