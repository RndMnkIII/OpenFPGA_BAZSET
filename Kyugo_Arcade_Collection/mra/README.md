# Kyugo Arcade Collection — Pocket MRA recipes

These offline assembly recipes are an alternative to the tested BAZSET Windows ROM Builder. They are not MiSTer launch descriptors or files the Pocket directly reads. No original ROM bytes are included. The Kyugo recipes include the fixed four-byte board configuration and the four-byte CRC32 trailer of each exact verified input set. These are generated metadata, not ROM payloads. A changed or missing chip will not produce the expected SHA-256; never use an image unless the hash matches.

Use a new empty local output folder and legally obtained MAME archives:

```sh
mra -z /path/to/roms -O /path/to/empty/output -o exact-output.rom setname.mra
```

Verify exact size and SHA-256 **before** installing into Assets/kyugo/common/. Never trust a converter's exit code alone. Keep the exact generated filename.

| Game | Recipe | Local archive(s) | Output name | Bytes | SHA-256 |
|---|---|---|---|---:|---|
| Airwolf | [airwolf.mra](airwolf.mra) | airwolf.zip | airwolf.rom | 217,928 | fc6fe9a6771d47398cbd782d9635c9df39bcc604ce286b48ffd944171c5da101 |
| Flashgal | [flashgal.mra](flashgal.mra) | flashgal.zip | flashgal.rom | 217,928 | 479318639993dc6bb7e3f3ed5b4518388e702937182ce8b468fa9272fd77c7ab |
| Gyrodine | [gyrodine.mra](gyrodine.mra) | gyrodine.zip | gyrodine.rom | 217,928 | b34bf85980e2a6fbde3df93880ac00ff91c7d080ffb3f07e4a5a5dd079cc3538 |
| Legend | [legend.mra](legend.mra) | legend.zip | legend.rom | 217,928 | 51fd24606287c514009898b0cc88210589fa447b336ebe030bebc45ac6f85c58 |
| Repulse | [repulse.mra](repulse.mra) | repulse.zip | repulse.rom | 217,928 | 8d567dca739b912ca337a4283e64186d53f2739511a603c595e00a4da6ab9140 |
| S.R.D. Mission | [srdmissn.mra](srdmissn.mra) | srdmissn.zip | srdmissn.rom | 217,928 | c679980a9ff1692335e6ccd1b714d4ef8d3cb0891aefa8b205ef8bd52e88327f |

All 6 recipes passed actual local ROM conversion, synthetic fixture conversion, and the original native EXE's independent hash/size/path and overwrite-guard verification. See [validation receipt](VALIDATION_SHA256.json). The owner-tested FPGA bitstream is unchanged. Original board and recipe attribution: [RodimusFVC](https://github.com/MiSTer-devel/Arcade-Kyugo_MiSTer/issues/4); Pocket integration by BAZSET.
