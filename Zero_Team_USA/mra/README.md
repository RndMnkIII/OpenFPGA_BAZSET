# Zero Team USA Pocket ROM recipe (private release review)

This offline MRA assembles the same single required Pocket game ROM as the exact native BAZSET Windows ROM Builder. It is not firmware metadata or a MiSTer release. Upstream ROM layout: Meathax / meatsauce, source lock 00383ea96e0ba72af8039b32b895a952eec2d832. This is a review candidate only; no public release is authorized.

- MAME 0.289 set: zeroteam; required user-owned archive: zeroteam.zip (no parent/BIOS).
- Output: zeroteamusa.rom, 14,680,064 bytes, SHA-256 `97e23be4e1effc74ceb66d9ae9d4dbd4f6c3300cb28eb78f5850cd506ab917ee`.
- SD location: `Assets/zeroteamusa/common/zeroteamusa.rom`.
- Independent tool: mra-tools-c Windows binary, tracked repository commit `cbd01ba45bd9fd6b30efe867bc3a7e8c50819a9a`; reported version MRA Tool (bbc6a1994f52c352eb0bc83957632d092392e522) (Aug 10 2026), executable SHA-256 `b6d46fa285daad4b8354748d83c4371022319d6df1c3dbf4744a8ad32d8cbe8b`. Self-reported build hash differs from local repository checkout; precise tracked binary hash is authoritative for the test. 
- From an empty output folder, use: `mra -z <owned-ROM-folder> -O <empty-output-folder> -o zeroteamusa.rom zeroteam.mra`. Check both exact size and full SHA-256 before copying; the independent converter can fall back by filename on wrong CRC. Reject any mismatch or unexpected output.
- Tested using deterministic structural fixtures, including missing and bad-CRC cases under the exact output verifier, and independently converted the owner's local archive. Exact hash matches fresh native builder verification; generated converter payload byte-identical to verified startup ROM. Actual native builder verification self-deletes output after verifying saved/readback bytes. No game data is included.
- Native GUI remains mandatory for the public release. Do not copy upstream MiSTer index 3 / NVRAM into the Pocket ROM. Only production builder's index 0 recipe is used. Physical FPGA and Pocket test qualification remain separate.

Additional exact native comparison: invoked the unchanged original EXE embedded Manifest and Engine.Assemble in memory, compared all 14,680,064 bytes directly with independent converter output, and found zero differences. The paired exact_native_engine_byte_comparison.json receipt supersedes the earlier CLI auto-deletion limitation. No native output was written; temporary converter output removed.
