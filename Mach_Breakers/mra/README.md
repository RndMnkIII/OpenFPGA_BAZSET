# Mach Breakers - Pocket MRA recipe

An offline alternative to the BAZSET Windows ROM Builder. It is not a MiSTer launcher and the Pocket does not read it. It contains no ROM data.

```sh
mra -z /path/to/roms -O /path/to/empty/output -o machbreakers.rom machbrkr.mra
```

| Game | Recipe | Local archives | Output | Bytes | SHA-256 |
|---|---|---|---|---:|---|
| Mach Breakers (World) | [machbrkr.mra](machbrkr.mra) | machbrkr.zip and namcoc75.zip | machbreakers.rom | 39,337,984 | ceba8219d5024620ca804c03407c4e28ee0a3474fa9d70f5dd398de12a618a97 |

Check the size and SHA-256 before copying the file to `Assets/machbreakers/common/`. Do not rely on the converter's exit code. The recipe output matched the ROM Builder byte for byte, using mra-tools-c commit cbd01ba and real local archives.
