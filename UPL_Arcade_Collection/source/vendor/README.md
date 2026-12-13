# Licensed vendor dependencies
Pinned source: MiSTer-devel/Arcade-UPLFramebuffer_MiSTer c6685b3330e3d0676d65fc798a8c194f135d73eb.
Only two explicitly licensed reusable chip directories have been imported, unchanged from the pinned checkout (not board or dispatcher RTL):
- vendor/t80sv: original T80 authors and Rodimus translation; BSD-style grant specifically covers source and synthesized forms. Retain LICENSE and source headers; include notice in binary distributions.
- vendor/mc8123: Rodimus implementation of the BSD-3-Clause MAME chip model (Nicola Salmoria and David Widel). Retain LICENSE and headers. Staged only, no P002 integration test yet.
Exact file hashes: verification/vendor_sha256.txt.
The Z80 has passed a synthetic program execution test through the independent profile-2 control registers. This is not a game boot or actual game software.

- vendor/jt12 and vendor/jt49: Jose Tejada Gomez and contributors, GPLv3 or later, copied as explicitly licensed reusable chip modules from the pinned checkout, source list per jt03.yaml/jt49.yaml. Keep license files and complete corresponding source in any combined distribution.
