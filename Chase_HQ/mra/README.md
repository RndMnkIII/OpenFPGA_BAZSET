# Chase H.Q. - Pocket MRA recipe

An offline alternative to the BAZSET Windows ROM Builder. It is not a MiSTer launcher and the Pocket does not read it. It contains no ROM data.

```sh
mra -z /path/to/roms -O /path/to/empty/output -o chasehq.rom chasehq.mra
```

| Game | Recipe | Local archives | Output | Bytes | SHA-256 |
|---|---|---|---|---:|---|
| Chase H.Q. (World) | [chasehq.mra](chasehq.mra) | chasehq.zip | chasehq.rom | 8,650,752 | 7a288b26d1ff3c6f4bcac2bf9cd696880aa6de59f542764dbded561b4716ed41 |

Check the size and SHA-256 before copying the file to `Assets/chasehq/common/`. Do not rely on the converter's exit code. The recipe output matched the ROM Builder byte for byte, using mra-tools-c commit cbd01ba and a real local archive.
