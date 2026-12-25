# Qix — Pocket MRA recipes

These offline assembly recipes are an alternative to the tested BAZSET Windows ROM Builder. They are not MiSTer launch descriptors or files the Pocket directly reads. No original ROM bytes are included. The recipe preserves the exact zero padding, chip ordering and lengths from the owner-tested P015 ROM builder.

Use a new empty local output folder and legally obtained MAME archives:

```sh
mra -z /path/to/roms -O /path/to/empty/output -o exact-output.rom setname.mra
```

Verify exact size and SHA-256 **before** installing into Assets/qix/common/. Never trust a converter's exit code alone. Keep the exact generated filename.

| Game | Recipe | Local archive(s) | Output name | Bytes | SHA-256 |
|---|---|---|---|---:|---|
| Qix | [qix.mra](qix.mra) | qix.zip | qix.rom | 61,440 | 12d6524972556777834a8ff2690afc4073394f96d3675ade52807ea94524703f |

All 1 recipes passed actual local ROM conversion, synthetic fixture conversion, and the original native EXE's independent hash/size/path and overwrite-guard verification. See [validation receipt](VALIDATION_SHA256.json). The owner-tested FPGA bitstream is unchanged. Original board and recipe attribution: [RodimusFVC](https://github.com/MiSTer-devel/Arcade-Kyugo_MiSTer/issues/4); Pocket integration by BAZSET.
