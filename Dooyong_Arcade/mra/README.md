# Dooyong Arcade — Pocket MRA recipes

Alternative to the existing BAZSET Windows ROM Builder. Use only your own matching MAME ZIPs. These XML recipes are for **offline Pocket ROM generation**, not MiSTer launcher files. No actual arcade ROM bytes are included.

Assembly source: checked-in tools/manifest.json. Exact payload size: 7,602,180 bytes. The Pocket SD-card destination is Assets/dooyong/bazset.Dooyong/roms/.

Use [mra-tools-c](https://github.com/mist-devel/mra-tools-c) with a writable staging directory, not directly on your card. Generate one game at a time using the required MAME ZIPs in the same input directory:

    mra -z "/path/to/mame/roms" -o "/path/to/staging/EXACT_OUTPUT.rom" setname.mra

Replace setname.mra and EXACT_OUTPUT.rom using the table. Verify the output byte count and SHA-256 before placing that file in the SD-card destination. Linux/macOS: shasum -a 256 file.rom; Windows PowerShell: Get-FileHash file.rom -Algorithm SHA256. **Do not copy an unverified output.** The tool may return success after a missing part or fall back to matching file names. Preserve the existing ROM file if it differs.

Validation: generated recipes passed the standalone mra-tools-c against deterministic synthetic chip fixtures at the exact MAME chip lengths (and split archive layout where applicable) with byte-for-byte comparison against the released builder algorithm. Owner-local real-ROM qualification (2026-12-15): 25/25 generated ROMs matched the existing published builder SHA-256 baselines and exact output sizes using the standalone Windows mra-tools-c. Actual hardware retest was not performed; no bitstream changes. No ROM bytes were transferred.

| MRA | Exact Pocket output | ZIP archives (game / optional parent) | SHA-256 |
|---|---|---|---|
| lastday.mra | lastday.rom | lastday.zip | 8e29d6a62d7242256fc63759d78f0f61416f8d9cf4a439f1757e2d40b09c0206 |
| lastdaya.mra | lastdaya.rom | lastdaya.zip, lastday.zip | 1464da547ba33d15661c7646e140003da8c36f16b3e132d403dc2c85e776ba57 |
| ddaydoo.mra | ddaydoo.rom | ddaydoo.zip, lastday.zip | d78e8e107b823b4073d977392059ba6d407364d9015ff7074c6e99637718bc6d |
| gulfstrm.mra | gulfstrm.rom | gulfstrm.zip | 448b57dc713af367c063f2fa764c84b73b226425faccb59018c8b9c0efbff8f4 |
| gulfstrma.mra | gulfstrma.rom | gulfstrma.zip, gulfstrm.zip | 73268707b107c72621db41d8126330f6fadd432c2be89135677eadba86d00bcb |
| gulfstrmb.mra | gulfstrmb.rom | gulfstrmb.zip, gulfstrm.zip | 39781b7010e824685b42389ab44a2de34797d8a4461f9ed29d8b3897b704498f |
| gulfstrmm.mra | gulfstrmm.rom | gulfstrmm.zip, gulfstrm.zip | 3083b424e0a94d4497a413d5e850c5f534399a46bec960c37998cf0b26728807 |
| gulfstrmk.mra | gulfstrmk.rom | gulfstrmk.zip, gulfstrm.zip | 222a5f552ec466b855179883470e5f46cd3c65b7665278a5b9fe32370c9ae45f |
| pollux.mra | pollux.rom | pollux.zip | 83ebc8ca13808fa40bb9ba5f97798a3c7cbac1d1c3a93fd21519ee3a5801cf29 |
| polluxa.mra | polluxa.rom | polluxa.zip, pollux.zip | 583ad270db7fbc3ab5f8222cf957f40febac7b096608b2ea78ee90ceddb6c284 |
| polluxa2.mra | polluxa2.rom | polluxa2.zip, pollux.zip | 35910297c40b5d386b0a35d27bc2294cf6a4db77711b89ec6f19201a96a820a4 |
| polluxn.mra | polluxn.rom | polluxn.zip, pollux.zip | 1c117345182228fef34ead3051de400284062051a0a11f66f201d0cd80dc34cc |
| bluehawk.mra | bluehawk.rom | bluehawk.zip | a5574350e3d36bf5984b97154c2e18ed481c11367cff48cca51f3a0647b59c51 |
| bluehawkn.mra | bluehawkn.rom | bluehawkn.zip, bluehawk.zip | b826e2887e56183e28c02994c2d97ba4608b06adda8f86fe96e3fcff72f81371 |
| bluehawkna.mra | bluehawkna.rom | bluehawkna.zip, bluehawk.zip | 6e8aab07c80798a8ca15c0c370f5e799b42c803eed17f1f1c3084a476517e22e |
| flytiger.mra | flytiger.rom | flytiger.zip | 3c1e68e7d1f86dd7ae9490abe23462b54865d66603f5f0a72e44f765fdef0a01 |
| flytigera.mra | flytigera.rom | flytigera.zip, flytiger.zip | e5215e4460b399c592f3da094a76b2b7a7698cf4db1d15d57c0ffae60c609308 |
| sadari.mra | sadari.rom | sadari.zip | 3c6c68d1fd1f018bc6158d4adbdb0aa62a04224733800fd83bcfbd5adc270fad |
| gundl94.mra | gundl94.rom | gundl94.zip | 01aad475aa695766cad259aaf6bb88b36ae8f83a63111d2887096cacadf9dbf9 |
| primella.mra | primella.rom | primella.zip, gundl94.zip | 259c334675a3df195b1a8e15cc157809f13e8c4e281f62aa35ff75fd097f0f23 |
| superx.mra | superx.rom | superx.zip | 22538ffc3d48f3fcdba67cc0816fd417ac12700e660d835c8b7905a7d5ae10b6 |
| superxm.mra | superxm.rom | superxm.zip, superx.zip | 6b4f18ed381fbe0a1c04278447fc22c7bd7b25241656f3becd575b68b337507a |
| rshark.mra | rshark.rom | rshark.zip | 046e414e377e36080a822af27d9cb28f223595a61523cb1a99ab83dcb9104384 |
| rsharka.mra | rsharka.rom | rsharka.zip, rshark.zip | 5463e70810e18a69ebefe60da7f738ef35026307a6791f02b23b931cd2978f64 |
| popbingo.mra | popbingo.rom | popbingo.zip | 2d18a98a94b1af44dee863a8c5eb99ed458b3bd3a27b678589fbee20fdb4c160 |
