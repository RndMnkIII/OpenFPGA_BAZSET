# EXPRO-02 Pocket MRA compatibility

**Status: direct MRA conversion is not qualified for this core.**

The original B96 MRA files are ROM-assembly source recipes. The Pocket core does not load a conventional MRA. Its APF slot 0 requires a custom EXP2 asset: a 16-byte header (including the MRA index-1 board selector) followed by exactly 0xB00000 bytes of index-0 payload. A generic MRA converter produces only the ROM payload and does not, by itself, produce the required Pocket container. No direct-converter byte-for-byte parity has been established for this release, so this folder intentionally contains no misleading installable MRA recipes.

Use the included BAZSET_EXPRO02_ROM_Builder.exe instead. It reads only the user-selected local MAME ZIPs, checks each chip CRC, assembles the source recipe, writes the EXP2 header, validates the exact known-good SHA-256, and creates the .bin asset. It never downloads ROMs.

## Output contract

- Required file: <exact game title>.bin
- Exact size: 11,534,352 bytes (0xB00010)
- Destination: Assets/expro02/common/ on the Pocket SD card
- APF data slot: ID 0, extension .bin, exact size 11,534,352
- Independent MRA converter command: not applicable / not qualified for this custom EXP2 container. Use the BAZSET GUI builder.

## Per-set recipes and verification references

Native Windows builder parity was verified against the owner-local reference assets for 33 of 34 variants. The Miss World 2002 (missw02) variant remains unverified on this workstation because the required missw02.zip source archive is not present in any searched local MAME archive folder. Its expected output hash is recorded below, but this is not a claim that the native builder reproduced it. Do not treat that one variant as release-qualified until the exact archive is supplied and parity passes.

| Game / revision | MAME ZIPs required (local) | Output file | Expected bytes | Expected SHA-256 | MRA status |
|---|---|---|---:|---|---|
| Fantasia (940307 PCB) (fantasiaa) | fantasiaa.zip, fantasia.zip | Fantasia (940307 PCB).bin | 11534352 | ec6254569b332ce0ea777ce20fe05310ea4ab4055885b54f40d82f2ce4a6e1a3 | Native builder parity pass; direct MRA unqualified |
| Fantasia (940429 PCB, set 1) (fantasia) | fantasia.zip | Fantasia (940429 PCB, set 1).bin | 11534352 | 6e1a21c2a05205d2abd5c20b64ee1aa0128d8f5c33a25b2e70fa447e1b000ef2 | Native builder parity pass; direct MRA unqualified |
| Fantasia (940429 PCB, set 2) (fantasiab) | fantasiab.zip, fantasia.zip | Fantasia (940429 PCB, set 2).bin | 11534352 | deabaf83acf799a5795ff7451c485b763eab6d5c8d78b30e8278d7b8c95f1128 | Native builder parity pass; direct MRA unqualified |
| Fantasia (940803 PCB) (fantasian) | fantasian.zip, fantasia.zip | Fantasia (940803 PCB).bin | 11534352 | ddce03d1d505d977eaf7f90404553167113bca1c9eeafae9122b27451078f5f5 | Native builder parity pass; direct MRA unqualified |
| Fantasia II (1998) (fantsia2n) | fantsia2n.zip, fantsia2.zip | Fantasia II (1998).bin | 11534352 | a5fc223e5146eee6d00ccc85038a2ee14990dd6a704c87a163ac1324e10e2d7a | Native builder parity pass; direct MRA unqualified |
| Fantasia II (Explicit) (fantsia2) | fantsia2.zip | Fantasia II (Explicit).bin | 11534352 | 2f8a36f51b3018119349ec1d0e0ae7261b5e1fd78739c5fbd54ed53d9b91013d | Native builder parity pass; direct MRA unqualified |
| Fantasia II (Less Explicit) (fantsia2a) | fantsia2a.zip, fantsia2.zip | Fantasia II (Less Explicit).bin | 11534352 | e492fa422ba21acdb0ef1827bf40dd981e287286914d756dfed95cc0d41f511f | Native builder parity pass; direct MRA unqualified |
| Fantasy '95 (fantsy95) | fantsy95.zip, newfant.zip | Fantasy '95.bin | 11534352 | 0a4db13c0109b25be4ecfea61c3030565b815f5471457b223c385fde7b9af679 | Native builder parity pass; direct MRA unqualified |
| Gals Hustler (set 1) (galhustl) | galhustl.zip, pgalvip.zip | Gals Hustler (set 1).bin | 11534352 | 9a03dff77a1bc03bb6f0676478490b34d492cc30f841fe8286932242b4a166a3 | Native builder parity pass; direct MRA unqualified |
| Gals Hustler (set 2) (galhustla) | galhustla.zip, pgalvip.zip, galhustl.zip | Gals Hustler (set 2).bin | 11534352 | 41eaa19a1323982cd52d1f5322b562c3cc38a6f3be7b2dc522bede93897e6006 | Native builder parity pass; direct MRA unqualified |
| Gals Panic (Export, EXPRO-02 PCB) (galsnew) | galsnew.zip, galpanic.zip | Gals Panic (Export, EXPRO-02 PCB).bin | 11534352 | 456ce559612faf591b52f9a1567cd83690c2b80fde29c42fe736c2481e8c11f6 | Native builder parity pass; direct MRA unqualified |
| Gals Panic (Japan, EXPRO-02 PCB) (galsnewj) | galsnewj.zip, galsnew.zip, galpanic.zip | Gals Panic (Japan, EXPRO-02 PCB).bin | 11534352 | 0ac994ca938735d25d38299e05da181f33a0c5d6fe5e5eb5e7ecb89894662cd1 | Native builder parity pass; direct MRA unqualified |
| Gals Panic (Korea, EXPRO-02 PCB) (galsnewk) | galsnewk.zip, galsnew.zip, galpanic.zip | Gals Panic (Korea, EXPRO-02 PCB).bin | 11534352 | ad47f0fe5f785b17c5f1e1205066bd5b89014cacc2f234a0e4d1dd310e764e00 | Native builder parity pass; direct MRA unqualified |
| Gals Panic (Taiwan, EXPRO-02 PCB) (galsnewt) | galsnewt.zip, galsnew.zip, galpanic.zip | Gals Panic (Taiwan, EXPRO-02 PCB).bin | 11534352 | 1f28f1c14b92ff84c3e58715f236fba0222d9c4fc792e025d198691637b20ace | Native builder parity pass; direct MRA unqualified |
| Gals Panic (US, EXPRO-02 PCB) (galsnewu) | galsnewu.zip, galsnew.zip, galpanic.zip | Gals Panic (US, EXPRO-02 PCB).bin | 11534352 | 74e7b939300bc77a05c31f6f9cac5d7ccaa8ac68b0fef32cbae808005cba0554 | Native builder parity pass; direct MRA unqualified |
| Hot Night (hotnight) | hotnight.zip, newfant.zip, fantsy95.zip | Hot Night.bin | 11534352 | aa48c9d353837c635591467d7f566dd8d3df5cfefab91837dc377e3febb1f98c | Native builder parity pass; direct MRA unqualified |
| Miss Mister World '96 (Nude) (missmw96) | missmw96.zip, missw96.zip | Miss Mister World '96 (Nude).bin | 11534352 | b87282e708d4984ea03fb284e4a9d8846b4fcf28d6662c218edab1e4911fa84d | Native builder parity pass; direct MRA unqualified |
| Miss World '96 (Nude) (C-3000A PCB, set 1) (missw96) | missw96.zip | Miss World '96 (Nude) (C-3000A PCB, set 1).bin | 11534352 | e43a017a0755e06a38ca98a305530948527b9b476ce6be698ecd4ef41a7ee069 | Native builder parity pass; direct MRA unqualified |
| Miss World '96 (Nude) (C-3000A PCB, set 2) (missw96a) | missw96a.zip, missw96.zip | Miss World '96 (Nude) (C-3000A PCB, set 2).bin | 11534352 | 4ac64a8cee3f4ef12f4f1890ac15946b0dbd816633dac9f5f096fa431a8a20a0 | Native builder parity pass; direct MRA unqualified |
| Miss World '96 (Nude) (C-3000A PCB, set 3) (missw96b) | missw96b.zip, missw96.zip | Miss World '96 (Nude) (C-3000A PCB, set 3).bin | 11534352 | 351958a9fa5eeac948226d57adb3afbb13f26100a0fc98beb566ea35ca067e95 | Native builder parity pass; direct MRA unqualified |
| Miss World '96 (Nude) (C-3000B PCB) (missw96c) | missw96c.zip, missw96.zip | Miss World '96 (Nude) (C-3000B PCB).bin | 11534352 | 6b88abe471d9edc885aa707c27768ca9f5332c5aacaf10e9856097dc18ac944f | Native builder parity pass; direct MRA unqualified |
| Miss World 2002 (Daigom license) (missw02d) | missw02d.zip, missw02.zip, fantsia2.zip | Miss World 2002 (Daigom license).bin | 11534352 | 937da21988879867aa1ab97ef8886d93a10fa31e6cbd1c90a5d6c32407c3c71b | Native builder parity pass; direct MRA unqualified |
| Miss World 2002 (missw02) | missw02.zip, fantsia2.zip | Miss World 2002.bin | 11534352 | 22526d767791b5cb9df7e580e413f8f3f2a1b9b432c5a001bda9cb74c222e2e3 | Builder parity pending: missw02.zip unavailable; direct MRA unqualified |
| New Fantasia (1994 copyright) (newfanta) | newfanta.zip, newfant.zip, fantsy95.zip | New Fantasia (1994 copyright).bin | 11534352 | cd2593a4e6ff05924e82001f0b106410939d7fe6f4bd31140b416c8fbc5feca4 | Native builder parity pass; direct MRA unqualified |
| New Fantasia (1995 copyright) (newfant) | newfant.zip | New Fantasia (1995 copyright).bin | 11534352 | 6951b9db32e6bf113c7c5bcaf0b94726aaa17824e9c35e0ae02c16adf790c87b | Native builder parity pass; direct MRA unqualified |
| Pocket Gals V.I.P (set 1) (pgalvip) | pgalvip.zip, galhustl.zip | Pocket Gals V.I.P (set 1).bin | 11534352 | 9197f466cf082d1f14787da4db2ed260834b81e095195d49207e5a8fd3738afb | Native builder parity pass; direct MRA unqualified |
| Pocket Gals V.I.P (set 2) (pgalvipa) | pgalvipa.zip, pgalvip.zip, galhustl.zip | Pocket Gals V.I.P (set 2).bin | 11534352 | 9a0317928881af8284ffb3984f548fc3525bfa3b7df28dfcaf354fbc0175e28a | Native builder parity pass; direct MRA unqualified |
| Super Miss World (smissw) | smissw.zip, missw96.zip | Super Miss World.bin | 11534352 | a06c6f125717e2ad9fe41044d6283cf770712f9a8cc21f0c7478514f9be80abb | Native builder parity pass; direct MRA unqualified |
| Super Model II (supmodl2) | supmodl2.zip, fantsia2.zip | Super Model II.bin | 11534352 | 5fdf2c897f51b91a8d1f7adbc0b249e92725baf133b71c80f864708ddc0c7775 | Native builder parity pass; direct MRA unqualified |
| Super Model (supmodel) | supmodel.zip, fantsy95.zip | Super Model.bin | 11534352 | f6b75b87b2960de3a7475fdcccceae910559b153a0925c9056c6fbec42d4cee6 | Native builder parity pass; direct MRA unqualified |
| WOW New Fantasia (Explicit) (wownfant) | wownfant.zip, fantsia2.zip, missw02.zip | WOW New Fantasia (Explicit).bin | 11534352 | 24e4d5373c3a49c7fa42310c8cc873615e4ddc9179b5e08742605b247eea48a6 | Native builder parity pass; direct MRA unqualified |
| WOW New Fantasia (wownfanta) | wownfanta.zip, wownfant.zip, fantsia2.zip, missw02.zip | WOW New Fantasia.bin | 11534352 | 3f2c9efb71587e602e60be115b3f4576f711dd9eaac460ff3af4ce5300ab89f7 | Native builder parity pass; direct MRA unqualified |
| Zip & Zap (Explicit) (zipzap) | zipzap.zip | Zip & Zap (Explicit).bin | 11534352 | 4d4baec0dca3ac7f98cf7609af707ca5741002b3c5204422a2c4e5afef2b4349 | Native builder parity pass; direct MRA unqualified |
| Zip & Zap (Less Explicit) (zipzapa) | zipzapa.zip, zipzap.zip | Zip & Zap (Less Explicit).bin | 11534352 | 4e43a52c6b82490d2692d512164a7e6a4063935079d6682254fc3e0b737b201b | Native builder parity pass; direct MRA unqualified |

The expected hashes above are reference hashes from the owner-local P037 asset set. They are metadata only; no game payload is included in this package or repository.

## Why no .mra recipes are shipped as ready-to-use Pocket files

The MRA index-1 selector is consumed as EXP2 header byte 4, and the index-0 data is wrapped in a fixed-length EXP2 container. The release builder also enforces the custom B96 part ordering, byte-lane maps, fill lengths, parent ZIP dependencies, exact payload length and final complete-container hash. A standard converter output without the EXP2 post-processing is not a valid Pocket asset. Until an independent converter plus audited EXP2 adapter is proven byte-identical for each set, the safe and supported workflow is the native BAZSET GUI builder.

No ROMs, MAME ZIPs, generated .bin files or extracted chip data are distributed.
