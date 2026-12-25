# Pac-Man - Pocket MRA recipe

An offline alternative to the BAZSET Windows ROM Builder. It is not a MiSTer launcher and the Pocket does not read it. It contains no ROM data.

```sh
mra -z /path/to/roms -O /path/to/empty/output -o Pac-Man.rom pacman.mra
```

| Game | Recipe | Local archives | Output | Bytes | SHA-256 |
|---|---|---|---|---:|---|
| Pac-Man (Midway) | [pacman.mra](pacman.mra) | pacman.zip and/or puckman.zip | Pac-Man.rom | 133,376 | 43b72d2d1451cd336645a043f96b5aa7a49fc767dd3d6bac08cd8c23ddb30cc9 |

Check the size and SHA-256 before copying the file to `Assets/pacman_bf/common/`. Do not rely on the converter's exit code. The recipe output matched the ROM Builder byte for byte, using mra-tools-c commit cbd01ba and real local archives.
