# The Outfoxies - Pocket MRA recipe

An offline alternative to the BAZSET Windows ROM Builder. It is not a MiSTer launcher and the Pocket does not read it. It contains no ROM data.

```sh
mra -z /path/to/roms -O /path/to/empty/output -o outfoxies.rom outfxies.mra
```

| Game | Recipe | Local archives | Output | Bytes | SHA-256 |
|---|---|---|---|---:|---|
| The Outfoxies (World) | [outfxies.mra](outfxies.mra) | outfxies.zip and namcoc75.zip | outfoxies.rom | 38,289,408 | 9f55ad51ecd9dfb454b1dffea82d2b0cc59cde12e41a11d315df13df864142fa |

Check the size and SHA-256 before copying the file to `Assets/outfoxies/common/`. Do not rely on the converter's exit code. The recipe output matched the ROM Builder byte for byte, using mra-tools-c commit cbd01ba and real local archives.
