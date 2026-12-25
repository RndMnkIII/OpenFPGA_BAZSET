# Primal Rage II - offline MRA recipes (Analogue Pocket)

The Pocket does not read MRA files. These recipes let a PC converter build the
small files the core needs. The easy way is `BAZSET_PrimalRageII_ROM_Builder.exe`,
which uses the same recipes. No game data is included here.

You need your own MAME 0.289 `primrag2.zip` and `coh1000w.zip` in one folder.
Convert with [mra-tools-c](https://github.com/mist-devel/mra-tools-c), then rename
the `.rom` output to the name below and copy it to `/Assets/primalrage2/common/`.

    mra -z <rom folder> -O <empty folder> primrag2_bios.mra

| Recipe | Rename output to | Bytes | SHA-256 |
|---|---|---|---|
| primrag2_bios.mra | bios.rom | 524288 | c69b9239337b0d59b3e3a7402aa96efb1334fff863560f6ede7f4f11543efe07 |
| primrag2_board.mra | board.rom | 2560 | 4ba912585b39abbedc5fc6bd3b1ee3f4a8d6f0817e6cfab59a24f797f22800a2 |

`fastload.rom` needs `primrag2.vhd` as well as the ROM zip, so only the ROM
Builder can make it.

`primrag2.vhd` (raw hard disk, 1081737216 bytes) is not built by these recipes.
`board.rom` is marked for this disk revision only, SHA-256
791c03d81e21ad16b9cd01206c94a5efae12cc1e2b055a1c01f096de74b75fa0.

Status: both recipes (under their earlier .bin output names) were converted with mra-tools-c on real ROMs and
matched the ROM Builder output byte for byte. Gameplay is not yet verified.
