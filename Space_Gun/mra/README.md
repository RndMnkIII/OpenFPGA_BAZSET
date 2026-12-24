# Space Gun - Pocket MRA recipe

An offline alternative to the BAZSET Windows ROM Builder. It is not a MiSTer launcher and the Pocket does not read it. It contains no ROM data.

```sh
mra -z /path/to/roms -O /path/to/empty/output -o spacegun.rom spacegun.mra
```

| Game | Recipe | Local archives | Output | Bytes | SHA-256 |
|---|---|---|---|---:|---|
| Space Gun (World) | [spacegun.mra](spacegun.mra) | spacegun.zip | spacegun.rom | 7,077,888 | afdddceba7cebb52a8b795544c8ab4735d0aaef5ee466df61bfb8ab296a31db4 |

Check the size and SHA-256 before copying the file to `Assets/spacegun/common/`. Do not rely on the converter's exit code. The recipe output matched the ROM Builder byte for byte, using mra-tools-c commit cbd01ba and a real local archive.
