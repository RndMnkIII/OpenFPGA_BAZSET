# Taito L System — Pocket MRA recipes

Alternative to the existing BAZSET Windows ROM Builder. Use only your own matching MAME ZIPs. These XML recipes are for **offline Pocket ROM generation**, not MiSTer launcher files. No actual arcade ROM bytes are included.

Assembly source: checked-in tools/rom_builder/manifest.json. Exact payload size: 3,803,184 bytes. The Pocket SD-card destination is Assets/taitol/bazset.TaitoLSystem/roms/.

Use [mra-tools-c](https://github.com/mist-devel/mra-tools-c) with a writable staging directory, not directly on your card. Generate one game at a time using the required MAME ZIPs in the same input directory:

    mra -z "/path/to/mame/roms" -o "/path/to/staging/EXACT_OUTPUT.rom" setname.mra

Replace setname.mra and EXACT_OUTPUT.rom using the table. Verify the output byte count and SHA-256 before placing that file in the SD-card destination. Linux/macOS: shasum -a 256 file.rom; Windows PowerShell: Get-FileHash file.rom -Algorithm SHA256. **Do not copy an unverified output.** The tool may return success after a missing part or fall back to matching file names. Preserve the existing ROM file if it differs.

Validation: generated recipes passed the standalone mra-tools-c against deterministic synthetic chip fixtures at the exact MAME chip lengths (and split archive layout where applicable) with byte-for-byte comparison against the released builder algorithm. Owner-local real-ROM qualification (2026-12-15): 35/35 generated ROMs matched the existing published builder SHA-256 baselines and exact output sizes using the standalone Windows mra-tools-c. Actual hardware retest was not performed; no bitstream changes. No ROM bytes were transferred.

| MRA | Exact Pocket output | ZIP archives (game / optional parent) | SHA-256 |
|---|---|---|---|
| champwrj.mra | champwrj.rom | champwrj.zip, champwr.zip | 0a74db8db8764bd67ed81d3252aadfb3abd81c54f809948261bd1082b9b08a67 |
| champwru.mra | champwru.rom | champwru.zip, champwr.zip | c23ce7109e6f304310cd6e28265efbf67e9122c33d75b0ead54e5dcd9764b7e3 |
| fhawkj.mra | fhawkj.rom | fhawkj.zip, fhawk.zip | 075ddb7e5177a6221b243028eb6adffe385c2bdc15a274ca64df2dec3dc3a2be |
| kurikintj.mra | kurikintj.rom | kurikintj.zip, kurikint.zip | 2dc2f7817373f274ac20015fc703f220f36b5b6299a5185cf341203734e34f73 |
| kurikintu.mra | kurikintu.rom | kurikintu.zip, kurikint.zip | d0afc5582e5026b30955e65911caeb5938710c5d1d233877991180acebd22cda |
| kurikintw.mra | kurikintw.rom | kurikintw.zip, kurikint.zip | c97c3eb4bf159d2d8574184795d04352e379990ead18f53832e07811c0291251 |
| kurikinta.mra | kurikinta.rom | kurikinta.zip, kurikint.zip | d6f6be6a804b94fbd8eafd9978153edd60656b7587992e0b4ffbc48a0afde82e |
| palamedj.mra | palamedj.rom | palamedj.zip, palamed.zip | 747d1ef675aa723a3cbe037a085156f2e9c0cf19f734121f58f7db76e99e5d0b |
| lagirl.mra | lagirl.rom | lagirl.zip, plgirls.zip | ef64624c8ac1e4175a386a3b107e0468ebd46e64312832eeed9eac4bf47182bf |
| plgirls2j.mra | plgirls2j.rom | plgirls2j.zip, plgirls2.zip | 60b3178c2a64cdee553f7ed6bd7e094cdcc21d856ab456a37e613249a135ea61 |
| flipull.mra | flipull.rom | flipull.zip, plotting.zip | 0253d11880ce76cc36f4f4bcb6f593653740f9ae2bcf73314845a2167e17b702 |
| plottingu.mra | plottingu.rom | plottingu.zip, plotting.zip | 4ea59a39c3c0b84d144c69a7564f967ca51d1dc99856e72210ea4cf1b9aefd81 |
| plottinga.mra | plottinga.rom | plottinga.zip, plotting.zip | 84ad4a13e52ab2148014fc1415f890ee8adf8ff9affab82ca53b798b14aa84d6 |
| plottingb.mra | plottingb.rom | plottingb.zip, plotting.zip | 66c9f567215c4e18a65381f3ff6b9ca18b94709b8360a89f7b383b4f4752fa15 |
| puzznicb.mra | puzznicb.rom | puzznicb.zip, puzznic.zip | fe344eec579dbdc5d666e1cfed7b2e69299e4de5d75a71a0633a301c232a8e06 |
| puzznicba.mra | puzznicba.rom | puzznicba.zip, puzznic.zip | 42a4ef55604d94cf3596232e940b15d4d11e02f2ca6a17c5efdabc62c297cc62 |
| puzznici.mra | puzznici.rom | puzznici.zip, puzznic.zip | e1ed7556f4b3b63cb19005dfe80ad60b8b33fb901b40431ebae66a42ba01cf65 |
| puzznicj.mra | puzznicj.rom | puzznicj.zip, puzznic.zip | d84358c4df62ce5b0b5186f30ae470b09d6a2512c6adc664658f65a2c325a1d2 |
| puzznicu.mra | puzznicu.rom | puzznicu.zip, puzznic.zip | 6446a004fd3a7e871a113d325f28b9cb2f3a1810d64fd6a4b065cd0d4c6691e2 |
| raimaisjo.mra | raimaisjo.rom | raimaisjo.zip, raimais.zip | a6065ec931dbd819d1c003c5954977bf091616a9e9a474445cb61b749e6f835c |
| raimaisj.mra | raimaisj.rom | raimaisj.zip, raimais.zip | a085f6656e064a64fdd156cafecc52659e7e07ec7ce210e07330d4aad8bcabc5 |
| cachat.mra | cachat.rom | cachat.zip | 01e4de7ebdb939bea8ef95cfa5859145ed80144f471b9e389e249ff2d1936cf5 |
| horshoes.mra | horshoes.rom | horshoes.zip | f31cf35edea7489b6bc209c5a8ac6903ead05c9c459e6fcfcba6d7724acf0a79 |
| champwr.mra | champwr.rom | champwr.zip | eae13cf19715eb1cc59fb3dbb61531366b70d6b60d99e9219f53a634564d17bb |
| cubybop.mra | cubybop.rom | cubybop.zip | c59612516bb476735d68c8101067a4605fd54cbbc6d701d760be897ef07c668e |
| evilston.mra | evilston.rom | evilston.zip | 0b42dce36b51b3edce62662e4f59a2ef8b5049e1aed06f0d44edb5e6af113e98 |
| fhawk.mra | fhawk.rom | fhawk.zip | 6eb1e57f955da0462e2b1b84b59c177a11c730e3890960aa3a87b5b0c458970e |
| kurikint.mra | kurikint.rom | kurikint.zip | 8241f09251954abe7268ca8f9174d84a297391ccfa8831b2ee9f18a2526feba0 |
| palamed.mra | palamed.rom | palamed.zip | 8eeb6a65c40d8318dd6307f9b4be06d2ef06f6afc15470d973995a68560e3dcf |
| plgirls2.mra | plgirls2.rom | plgirls2.zip | 39fc90aabe82a93334900d01d39d97a57b7d8af5ae2da9f595726f0e9c85b21d |
| plgirls.mra | plgirls.rom | plgirls.zip | 4dad492f918f0f759cedfca3afeacb0d9a38472f85adebba036e85e4735c1bd9 |
| plotting.mra | plotting.rom | plotting.zip | 30ae4b6dac7b2459baeef3f68f806dd23a58d17487e78badf841c4ff2d362a2a |
| puzznic.mra | puzznic.rom | puzznic.zip | 2e355e338e520052b4a2073e02f0591ae9a57a4e267c3ed41c57c7c9e417f618 |
| raimais.mra | raimais.rom | raimais.zip | cab57275cce13729f6def7b16b4b211c3405cc11554520481b8535affec5ecda |
| tubeit.mra | tubeit.rom | tubeit.zip, cachat.zip | 920bde890fbb0dd9cdffd86e5cb19037307104fe0e2cb6c0bdb9687873ebe866 |
