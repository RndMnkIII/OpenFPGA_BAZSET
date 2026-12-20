# EXPRO-02 Pocket MRA / EXP2 recipes

**Offline MRA-plus-adapter workflow; not a Pocket-native MRA loader.** The Pocket data slot expects a custom EXP2 asset with a 16-byte header followed by exactly 0xB00000 bytes. The standard MRA converter emits the raw index-0 payload; exp2_wrap.py reads the board selector from MRA index 1, adds the EXP2 header, then checks exact output length and SHA-256.

## Qualification

- Native Windows ROM Builder parity: **33/34** variants.
- Independent mra-tools-c + EXP2 adapter real-MAME-archive parity: **33/34** variants. Total output hashes verified: **34/34**, including one reference-derived fixture for missw02 (not real-ROM parity).
- All passing results compare byte-for-byte with the owner-local P037 asset and the manifest SHA-256. No game payloads are included in this package.
- The local MAME archive set still lacks the exact missw02 u81/u80 chips, so an ordinary MAME-archive build remains pending. However, the MRA recipe and EXP2 adapter are now verified byte-identically using a temporary reference-derived chip fixture; see the qualification section below. The fixture was removed and is not distributed.

## Pinned independent converter

- Tool: mra-tools-c
- Commit: 5008f2187eca05f49581574a72004965da3c7e9a
- Windows binary SHA-256: bae6d64ee3d2a37922514647af584732a7037823a0f762a754d99c5d6bb2097d
- The converter binary is not bundled. Obtain/build this exact revision from https://github.com/sebdel/mra-tools-c. The adapter is the BAZSET-authored exp2_wrap.py in this folder.
- The tested converter prints an unsupported-attribute warning for some interleave groups; despite the warning, the 33 passing outputs were compared byte-for-byte after the EXP2 wrapper. Always trust the final byte comparison, not the exit code or warning text.

## Convert one set

1. Keep the exact local MAME ZIPs you own in one folder; the table below lists each required archive and parent fallback.
2. Run the converter from a new empty output folder:

~~~powershell
mra.exe -z C:\MyMameRoms -O C:\Temp\EXPRO02 -o fantasiaa.rom mra\fantasiaa.mra
~~~

3. Run the EXP2 adapter. The manifest and selector are read from the MRA; output is refused if size/hash is wrong or an existing different file would be overwritten:

~~~powershell
python mra\exp2_wrap.py --mra mra\fantasiaa.mra --raw C:\Temp\EXPRO02\fantasiaa.rom --output Assets\expro02\common\Fantasia (940307 PCB).bin
~~~

Use the exact output filename below, not the illustrative line above. The default manifest is mra/manifest.json. The native Windows GUI builder remains the simplest supported workflow and is mandatory in the package.

## Pocket output contract

- Exact output size: 11,534,352 bytes (0xB00010).
- Exact destination: Assets/expro02/common/.
- The MRA index-1 selector becomes EXP2 header byte 4; the index-0 payload is the 0xB00000-byte body.
- Root mra/ recipes are duplicated into Assets/expro02/common/ because this is a single-slot core with no per-game instance JSON files (Golden Rule 68).
- The ZIP contains no ROMs, MAME ZIPs, extracted chips, or generated EXP2 game assets.

## Per-set archive, output and validation table

| Set / MRA | Required user-owned ZIPs | Pocket output | Bytes | Expected SHA-256 | MRA + adapter validation |
|---|---|---|---:|---|---|
| [fantasiaa.mra](fantasiaa.mra) | fantasiaa.zip, fantasia.zip | Assets/expro02/common/Fantasia (940307 PCB).bin | 11,534,352 | ec6254569b332ce0ea777ce20fe05310ea4ab4055885b54f40d82f2ce4a6e1a3 | PASS ? byte-identical |
| [fantasia.mra](fantasia.mra) | fantasia.zip | Assets/expro02/common/Fantasia (940429 PCB, set 1).bin | 11,534,352 | 6e1a21c2a05205d2abd5c20b64ee1aa0128d8f5c33a25b2e70fa447e1b000ef2 | PASS ? byte-identical |
| [fantasiab.mra](fantasiab.mra) | fantasiab.zip, fantasia.zip | Assets/expro02/common/Fantasia (940429 PCB, set 2).bin | 11,534,352 | deabaf83acf799a5795ff7451c485b763eab6d5c8d78b30e8278d7b8c95f1128 | PASS ? byte-identical |
| [fantasian.mra](fantasian.mra) | fantasian.zip, fantasia.zip | Assets/expro02/common/Fantasia (940803 PCB).bin | 11,534,352 | ddce03d1d505d977eaf7f90404553167113bca1c9eeafae9122b27451078f5f5 | PASS ? byte-identical |
| [fantsia2n.mra](fantsia2n.mra) | fantsia2n.zip, fantsia2.zip | Assets/expro02/common/Fantasia II (1998).bin | 11,534,352 | a5fc223e5146eee6d00ccc85038a2ee14990dd6a704c87a163ac1324e10e2d7a | PASS ? byte-identical |
| [fantsia2.mra](fantsia2.mra) | fantsia2.zip | Assets/expro02/common/Fantasia II (Explicit).bin | 11,534,352 | 2f8a36f51b3018119349ec1d0e0ae7261b5e1fd78739c5fbd54ed53d9b91013d | PASS ? byte-identical |
| [fantsia2a.mra](fantsia2a.mra) | fantsia2a.zip, fantsia2.zip | Assets/expro02/common/Fantasia II (Less Explicit).bin | 11,534,352 | e492fa422ba21acdb0ef1827bf40dd981e287286914d756dfed95cc0d41f511f | PASS ? byte-identical |
| [fantsy95.mra](fantsy95.mra) | fantsy95.zip, newfant.zip | Assets/expro02/common/Fantasy '95.bin | 11,534,352 | 0a4db13c0109b25be4ecfea61c3030565b815f5471457b223c385fde7b9af679 | PASS ? byte-identical |
| [galhustl.mra](galhustl.mra) | galhustl.zip, pgalvip.zip | Assets/expro02/common/Gals Hustler (set 1).bin | 11,534,352 | 9a03dff77a1bc03bb6f0676478490b34d492cc30f841fe8286932242b4a166a3 | PASS ? byte-identical |
| [galhustla.mra](galhustla.mra) | galhustla.zip, pgalvip.zip, galhustl.zip | Assets/expro02/common/Gals Hustler (set 2).bin | 11,534,352 | 41eaa19a1323982cd52d1f5322b562c3cc38a6f3be7b2dc522bede93897e6006 | PASS ? byte-identical |
| [galsnew.mra](galsnew.mra) | galsnew.zip, galpanic.zip | Assets/expro02/common/Gals Panic (Export, EXPRO-02 PCB).bin | 11,534,352 | 456ce559612faf591b52f9a1567cd83690c2b80fde29c42fe736c2481e8c11f6 | PASS ? byte-identical |
| [galsnewj.mra](galsnewj.mra) | galsnewj.zip, galsnew.zip, galpanic.zip | Assets/expro02/common/Gals Panic (Japan, EXPRO-02 PCB).bin | 11,534,352 | 0ac994ca938735d25d38299e05da181f33a0c5d6fe5e5eb5e7ecb89894662cd1 | PASS ? byte-identical |
| [galsnewk.mra](galsnewk.mra) | galsnewk.zip, galsnew.zip, galpanic.zip | Assets/expro02/common/Gals Panic (Korea, EXPRO-02 PCB).bin | 11,534,352 | ad47f0fe5f785b17c5f1e1205066bd5b89014cacc2f234a0e4d1dd310e764e00 | PASS ? byte-identical |
| [galsnewt.mra](galsnewt.mra) | galsnewt.zip, galsnew.zip, galpanic.zip | Assets/expro02/common/Gals Panic (Taiwan, EXPRO-02 PCB).bin | 11,534,352 | 1f28f1c14b92ff84c3e58715f236fba0222d9c4fc792e025d198691637b20ace | PASS ? byte-identical |
| [galsnewu.mra](galsnewu.mra) | galsnewu.zip, galsnew.zip, galpanic.zip | Assets/expro02/common/Gals Panic (US, EXPRO-02 PCB).bin | 11,534,352 | 74e7b939300bc77a05c31f6f9cac5d7ccaa8ac68b0fef32cbae808005cba0554 | PASS ? byte-identical |
| [hotnight.mra](hotnight.mra) | hotnight.zip, newfant.zip, fantsy95.zip | Assets/expro02/common/Hot Night.bin | 11,534,352 | aa48c9d353837c635591467d7f566dd8d3df5cfefab91837dc377e3febb1f98c | PASS ? byte-identical |
| [missmw96.mra](missmw96.mra) | missmw96.zip, missw96.zip | Assets/expro02/common/Miss Mister World '96 (Nude).bin | 11,534,352 | b87282e708d4984ea03fb284e4a9d8846b4fcf28d6662c218edab1e4911fa84d | PASS ? byte-identical |
| [missw96.mra](missw96.mra) | missw96.zip | Assets/expro02/common/Miss World '96 (Nude) (C-3000A PCB, set 1).bin | 11,534,352 | e43a017a0755e06a38ca98a305530948527b9b476ce6be698ecd4ef41a7ee069 | PASS ? byte-identical |
| [missw96a.mra](missw96a.mra) | missw96a.zip, missw96.zip | Assets/expro02/common/Miss World '96 (Nude) (C-3000A PCB, set 2).bin | 11,534,352 | 4ac64a8cee3f4ef12f4f1890ac15946b0dbd816633dac9f5f096fa431a8a20a0 | PASS ? byte-identical |
| [missw96b.mra](missw96b.mra) | missw96b.zip, missw96.zip | Assets/expro02/common/Miss World '96 (Nude) (C-3000A PCB, set 3).bin | 11,534,352 | 351958a9fa5eeac948226d57adb3afbb13f26100a0fc98beb566ea35ca067e95 | PASS ? byte-identical |
| [missw96c.mra](missw96c.mra) | missw96c.zip, missw96.zip | Assets/expro02/common/Miss World '96 (Nude) (C-3000B PCB).bin | 11,534,352 | 6b88abe471d9edc885aa707c27768ca9f5332c5aacaf10e9856097dc18ac944f | PASS ? byte-identical |
| [missw02d.mra](missw02d.mra) | missw02d.zip, missw02.zip, fantsia2.zip | Assets/expro02/common/Miss World 2002 (Daigom license).bin | 11,534,352 | 937da21988879867aa1ab97ef8886d93a10fa31e6cbd1c90a5d6c32407c3c71b | PASS ? byte-identical |
| [missw02.mra](missw02.mra) | missw02.zip, fantsia2.zip, missw02d.zip, wownfant.zip, wownfanta.zip | Assets/expro02/common/Miss World 2002.bin | 11,534,352 | 22526d767791b5cb9df7e580e413f8f3f2a1b9b432c5a001bda9cb74c222e2e3 | Reference fixture PASS; real-ROM parity pending |
| [newfanta.mra](newfanta.mra) | newfanta.zip, newfant.zip, fantsy95.zip | Assets/expro02/common/New Fantasia (1994 copyright).bin | 11,534,352 | cd2593a4e6ff05924e82001f0b106410939d7fe6f4bd31140b416c8fbc5feca4 | PASS ? byte-identical |
| [newfant.mra](newfant.mra) | newfant.zip | Assets/expro02/common/New Fantasia (1995 copyright).bin | 11,534,352 | 6951b9db32e6bf113c7c5bcaf0b94726aaa17824e9c35e0ae02c16adf790c87b | PASS ? byte-identical |
| [pgalvip.mra](pgalvip.mra) | pgalvip.zip, galhustl.zip | Assets/expro02/common/Pocket Gals V.I.P (set 1).bin | 11,534,352 | 9197f466cf082d1f14787da4db2ed260834b81e095195d49207e5a8fd3738afb | PASS ? byte-identical |
| [pgalvipa.mra](pgalvipa.mra) | pgalvipa.zip, pgalvip.zip, galhustl.zip | Assets/expro02/common/Pocket Gals V.I.P (set 2).bin | 11,534,352 | 9a0317928881af8284ffb3984f548fc3525bfa3b7df28dfcaf354fbc0175e28a | PASS ? byte-identical |
| [smissw.mra](smissw.mra) | smissw.zip, missw96.zip | Assets/expro02/common/Super Miss World.bin | 11,534,352 | a06c6f125717e2ad9fe41044d6283cf770712f9a8cc21f0c7478514f9be80abb | PASS ? byte-identical |
| [supmodl2.mra](supmodl2.mra) | supmodl2.zip, fantsia2.zip | Assets/expro02/common/Super Model II.bin | 11,534,352 | 5fdf2c897f51b91a8d1f7adbc0b249e92725baf133b71c80f864708ddc0c7775 | PASS ? byte-identical |
| [supmodel.mra](supmodel.mra) | supmodel.zip, fantsy95.zip | Assets/expro02/common/Super Model.bin | 11,534,352 | f6b75b87b2960de3a7475fdcccceae910559b153a0925c9056c6fbec42d4cee6 | PASS ? byte-identical |
| [wownfant.mra](wownfant.mra) | wownfant.zip, fantsia2.zip, missw02.zip | Assets/expro02/common/WOW New Fantasia (Explicit).bin | 11,534,352 | 24e4d5373c3a49c7fa42310c8cc873615e4ddc9179b5e08742605b247eea48a6 | PASS ? byte-identical |
| [wownfanta.mra](wownfanta.mra) | wownfanta.zip, wownfant.zip, fantsia2.zip, missw02.zip | Assets/expro02/common/WOW New Fantasia.bin | 11,534,352 | 3f2c9efb71587e602e60be115b3f4576f711dd9eaac460ff3af4ce5300ab89f7 | PASS ? byte-identical |
| [zipzap.mra](zipzap.mra) | zipzap.zip | Assets/expro02/common/Zip & Zap (Explicit).bin | 11,534,352 | 4d4baec0dca3ac7f98cf7609af707ca5741002b3c5204422a2c4e5afef2b4349 | PASS ? byte-identical |
| [zipzapa.mra](zipzapa.mra) | zipzapa.zip, zipzap.zip | Assets/expro02/common/Zip & Zap (Less Explicit).bin | 11,534,352 | 4e43a52c6b82490d2692d512164a7e6a4063935079d6682254fc3e0b737b201b | PASS ? byte-identical |

## Synthetic and upstream converter tests

- The EXP2 wrapper's ROM-free synthetic suite passes 5/5 cases: exact header/payload/hash/readback, wrong selector, truncated payload, incorrect expected SHA, and conflicting existing output.
- The pinned Windows mra-tools-c binary generated 12 upstream synthetic binary ROM fixtures byte-identically to their checked-in expected outputs. The complete upstream shell suite is not clean under Windows because ARC text metadata and sorted filename-list artifacts differ from the upstream baselines; this is recorded rather than called a full-suite pass.

## Evidence

QUALIFICATION.json records each source-MRA hash, packaged MRA hash, exact archive dependencies, output hash/size, native-builder result, independent converter result, and pinned converter/adapter hashes. The MRA recipes and adapter are ROM-free. Independent converter tests were run only on the owner's local machine against locally held archives; no game data was uploaded.

See the top-level README, ROM_BUILDER_GUIDE.md, and RELEASE_PROVENANCE.md.


## Miss World 2002 reference-fixture qualification

The available local MAME archives do not contain the exact u81/u80 chips required by missw02. The recipe's five archive alternatives contain other required parts, but their u81/u80 revisions have different CRCs. The actual local MAME conversion therefore remains 1 MiB short and the wrapper rejects that partial input.

To separate recipe/adapter correctness from local archive availability, a temporary test ZIP was created from the u81 and u80 chip lanes extracted from the existing owner-local P037 reference asset. The extracted chips matched the recipe CRCs (u81 86ca4d5f; u80 96d40592). The pinned mra-tools-c converter then produced the full 0xB00000 raw payload, and exp2_wrap.py produced a 0xB00010 EXP2 asset byte-identical to the P037 reference SHA-256 22526d767791b5cb9df7e580e413f8f3f2a1b9b432c5a001bda9cb74c222e2e3.

The temporary fixture ZIP and generated payloads were removed after verification and are not included in the package. This proves recipe ordering and EXP2 adapter output only; it is NOT a substitute for Golden Rule 67 real-ROM parity. The original missw02 MAME ZIP is unavailable locally, so real-ROM parity remains pending and this candidate must not enter a Library archive yet.
