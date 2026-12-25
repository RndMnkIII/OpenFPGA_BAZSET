# Diver Boy - Pocket MRA recipe

An offline alternative to the BAZSET Windows ROM Builder. It is not a MiSTer launcher and the Pocket does not read it. It contains no ROM data.

```sh
mra -z /path/to/roms -O /path/to/empty/output -o diverboy.rom diverboy.mra
```

| Game | Recipe | Local archives | Output | Bytes | SHA-256 |
|---|---|---|---|---:|---|
| Diver Boy | [diverboy.mra](diverboy.mra) | diverboy.zip | diverboy.rom | 2,523,136 | 37699fe1ef3f38d7aad08e1ed8aeebbcd870fd0081d4d0ba7176c929116ee0d4 |

Check the size and SHA-256 before copying the file to `Assets/diverboy/common/`. Do not rely on the converter's exit code. The recipe output matched the ROM Builder byte for byte, using mra-tools-c commit cbd01ba and real local archives.
