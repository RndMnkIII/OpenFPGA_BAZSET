# Taito F2 — Pocket ROM assembly recipes

These MRA files describe the exact checked-in BAZSET ROM Builder manifest (`source/rom_builder/manifest.json`), using its named and CRC-matched chip references and Pocket byte layout. No copyrighted game ROMs are provided. They are for generating files for the **Analogue Pocket**, not launching a game directly on MiSTer.

## Build locally

1. Obtain the [standalone MRA tool](https://github.com/sebdel/mra-tools-c) for your platform, and place your own lawfully sourced, matching MAME ZIPs in a local directory. Use the required archives listed below; split sets may need the parent ZIP.
2. Run `mra -z "/path/to/mame/zips" -o "/path/to/temporary/output.rom" "/path/to/recipe.mra"` using the actual output filename and recipe from the table. Use a new empty temporary output directory, not the SD card. The explicit output name is needed because some converter versions truncate automatically generated names.
3. **Verify the exact size and SHA-256 below before copying** (e.g. `sha256sum` on Linux, `shasum -a 256` on macOS, or `Get-FileHash -Algorithm SHA256` in PowerShell). Some MRA converters fall back to matching by filename when a CRC does not match or emit truncated output without a nonzero status; do not trust an exit code alone.
4. Copy the verified `.rom` to `Assets/taitof2/common/roms/` on the Pocket SD card, using the exact output filename from the table. Do not overwrite an existing file unless verified.

The original Windows GUI ROM Builder remains supported. The standalone MRA converter was exercised against a synthetic fixture for each recipe here and compared byte-for-byte to the checked-in C# assembly algorithm. Each recipe was then converted independently using lawful owner-local MAME archives on the owner’s PC: **42/42 outputs matched the exact published BAZSET ROM Builder size and SHA-256**. See [validation receipt](VALIDATION.json). Temporary generated ROMs were removed locally; no game ROM data was transferred or uploaded. This is not a new Pocket hardware playtest.

| Recipe | Input ZIPs | Output filename | Bytes | Expected SHA-256 |
|---|---|---|---:|---|
| `koshien.mra` | `koshien.zip` | `koshien.rom` | 5308442 | `54e0f9b02dfb81e9e36d189e6f157e5f47bb0f21026fea9a05393de9c5581f74` |
| `cameltry.mra` | `cameltry.zip` | `cameltry.rom` | 1245206 | `3060163f0ab23fe135383af4a9afadf3dc1173d80a8d568f7d992d227f5dadb7` |
| `qcrayon2.mra` | `qcrayon2.zip` | `qcrayon2.rom` | 5308442 | `a1e6f3d8c3f00b946ca6bd1d34b7248c334c3d685e7d3e76c6fd391f8acd0777` |
| `deadconx.mra` | `deadconx.zip` | `deadconx.rom` | 5308438 | `d696bb996ce758e183a6854edd1c98dfa72a5b656548ab036c961a5129df4ff3` |
| `dinorex.mra` | `dinorex.zip` | `dinorex.rom` | 12124186 | `d2746471175f3e45ddd88d08a99d671b3b85ac6e8f391229e38fd979f09c4242` |
| `dondokod.mra` | `dondokod.zip` | `dondokod.rom` | 2687002 | `df7a4a05387b6e2f7688ba86f7b757e01c30776b55bc346b6eb5e557fbd10559` |
| `driftout.mra` | `driftout.zip` | `driftout.rom` | 2686998 | `bad55fae97fa079e1edcdceea683b4e0692d22d7a8f18ffbf7c3548bf89fcbfd` |
| `euroch92.mra` | `euroch92.zip` | `euroch92.rom` | 4784150 | `26bd6d3938f5a9def581415d4c2e875a7076ff08fc22797c27525137b6b8bb0b` |
| `finalb.mra` | `finalb.zip` | `finalb.rom` | 3735578 | `146bc02cd9b3258b931d75c97e2ec5602ef633a05bcc6b4ec6c6fde43de42192` |
| `footchmp.mra` | `footchmp.zip` | `footchmp.rom` | 4784150 | `fa4419d7aca102ee5d696d0002095bebb783c8d55316ef04a4531cff55bf54c4` |
| `growl.mra` | `growl.zip` | `growl.rom` | 5832730 | `8611d07386a2460539132e060758b56479b125bae086738a69e52f7d1e5c22df` |
| `gunfront.mra` | `gunfront.zip` | `gunfront.rom` | 3997718 | `2ab23ba9ed6f972b2e5bf225524463d10b79bec0099884cbb9f603d12b3418e8` |
| `liquidk.mra` | `liquidk.zip` | `liquidk.rom` | 2686998 | `86bcd7bc20e75334dacf4359ade15ceecd50ace4d2b75f09d0b9a233984f21b6` |
| `megablst.mra` | `megablst.zip` | `megablst.rom` | 3211290 | `1d85826a2c36d852051ddd9ba498bbfacf5d924a42faef308156e4a02958b265` |
| `metalb.mra` | `metalb.zip` | `metalb.rom` | 4587546 | `fb03f93c7f5887a67c80911cf50b9be90d53a6351141f4973856c85a78c17787` |
| `pulirula.mra` | `pulirula.zip` | `pulirula.rom` | 5636122 | `5b8c3373898fe9d3db095e134ba3068ee318740fc2759ace0dad579a2bc2bb1a` |
| `qzchikyu.mra` | `qzchikyu.zip` | `qzchikyu.rom` | 4259862 | `86a6019387a28bf6609091811e3f353d76bfd7f1cecf2d86db33ab10cb7ea044` |
| `qcrayon.mra` | `qcrayon.zip` | `qcrayon.rom` | 5832730 | `28d7430af624bcca2da4fe8707dba2c18091c1bd4f0be061647c5a5b32c059ff` |
| `quizhq.mra` | `quizhq.zip` | `quizhq.rom` | 1507346 | `4ab7f533082c3a485efc98ded987aef74f57be7a9015dc0b35d44e28efd42467` |
| `qjinsei.mra` | `qjinsei.zip` | `qjinsei.rom` | 5832726 | `d52b9a2130f742d2f5e66e6727c78d675e5aaa1a68287b3230bd2036c3b4d8e4` |
| `qzquest.mra` | `qzquest.zip` | `qzquest.rom` | 4259862 | `809d6fc7cb785de40b4ea46dbfe18e2ec6aab359b00551f87760618f67239242` |
| `qtorimon.mra` | `qtorimon.zip` | `qtorimon.rom` | 983058 | `85ba6a9a1d5c253e85202f2a56b3e212b526891a46f183caa5fd2b6c2dab24dc` |
| `solfigtr.mra` | `solfigtr.zip` | `solfigtr.rom` | 4259862 | `11ed7877013c30da6db9542b79409b090f0f54ba7cd157f850db5aec65ec227e` |
| `ssi.mra` | `ssi.zip` | `ssi.rom` | 1769490 | `448102d21cd9086b92d419ee3ac099e832af343248dfb4324e741e20fb099dcb` |
| `ninjak.mra` | `ninjak.zip` | `ninjak.rom` | 4259866 | `5f205173f2c7ae7e373262292a42835975a54df47129dae2a619db946b039a15` |
| `thundfox.mra` | `thundfox.zip` | `thundfox.rom` | 3735582 | `e712bb3b96a8cff5244a9b7eb1eae1ada78b70ebf7aa573382f5f87578eb54aa` |
| `Cameltry (Japan).mra` | `cameltryj.zip`, `cameltry.zip` | `Cameltry (Japan).rom` | 1245206 | `eb494c59901def50e5029e10275f7a02a33f341c12372efaa7b66af93aad8415` |
| `Dino Rex (Japan).mra` | `dinorexj.zip`, `dinorex.zip` | `Dino Rex (Japan).rom` | 12124186 | `eb4541e2ea1d1d8af6e761eb5e7cb98f3701d6307f096aa5aadcb0064fed0d66` |
| `Don Doko Don (Japan).mra` | `dondokodj.zip`, `dondokod.zip` | `Don Doko Don (Japan).rom` | 2687002 | `f08b00a808262845f4e30a018a76a7d4d86620edbd313f57568938adcb745031` |
| `Drift Out (Japan).mra` | `driftoutj.zip`, `driftout.zip` | `Drift Out (Japan).rom` | 2686998 | `4b86547d006010c34fc40ade713dcef79e8517e532ead76f0752bdd4843e766a` |
| `Euro Champ '92 (Japan).mra` | `euroch92j.zip`, `euroch92.zip` | `Euro Champ '92 (Japan).rom` | 4784150 | `e9e58e3ad4d7c85d98b142f0615e8807d39ad8aca2c547d04c37b72f862e16fa` |
| `Final Blow (Japan).mra` | `finalbj.zip`, `finalb.zip` | `Final Blow (Japan).rom` | 3735578 | `8919cf0aa34bf7f8d093242996385df0e15debe5e7bd20d39a895be45d9ca55c` |
| `Hat Trick Hero (USA).mra` | `htherou.zip`, `footchmp.zip` | `Hat Trick Hero (USA).rom` | 4784150 | `6286d768b1844937563c40f5f40fe2ca754214d013967af0485343e4ccdcb418` |
| `Runark (Japan).mra` | `runark.zip`, `growl.zip` | `Runark (Japan).rom` | 5832730 | `e8e5ec7bcbed40b2eefda99d60319a1414b6afd6913b97a50235c27c20b2c8a1` |
| `Gun & Frontier (Japan).mra` | `gunfrontj.zip`, `gunfront.zip` | `Gun & Frontier (Japan).rom` | 3997718 | `ec17460d8e159d155ee5adaf20d0ba3821d9a311ebc79371d083afc3adbfb944` |
| `Mizubaku Daibouken (Japan).mra` | `mizubaku.zip`, `liquidk.zip` | `Mizubaku Daibouken (Japan).rom` | 2686998 | `92fe8cfcd71d0a4d1dd8044c417ccc8a1535d5c88a07f52a1e972f9da9f77f94` |
| `Mega Blast (Japan).mra` | `megablstj.zip`, `megablst.zip` | `Mega Blast (Japan).rom` | 3211290 | `b5ef61c70a3f3efc99055954f9bf59000dd86a8cabeea0091c095cd6db8d76f0` |
| `Metal Black (Japan).mra` | `metalbj.zip`, `metalb.zip` | `Metal Black (Japan).rom` | 4587546 | `c39925ae17aa0773fdf452de5a716506d314edfbe1a06b09738148bc32498a62` |
| `PuLiRuLa (Japan).mra` | `pulirulaj.zip`, `pulirula.zip` | `PuLiRuLa (Japan).rom` | 5636122 | `cb7c312b5a340fbf4c52dea475b9960ec28f44be1691fab43cea837ce5467246` |
| `Majestic Twelve (Japan).mra` | `majest12j.zip`, `ssi.zip` | `Majestic Twelve (Japan).rom` | 1769490 | `242a4ca41de6c68da8459ec1c12159fbb0f5ef006837a2d01f254a5cfbe051ab` |
| `The Ninja Kids (Japan).mra` | `ninjakj.zip`, `ninjak.zip` | `The Ninja Kids (Japan).rom` | 4259866 | `df53c4676ce5d3db8a20c2059fa87121fc8c9bd6926199bc96bae443ddbf2029` |
| `Thunder Fox (Japan).mra` | `thundfoxj.zip`, `thundfox.zip` | `Thunder Fox (Japan).rom` | 3735582 | `a27d24c893b4aa39235111bdd740ff711a415a89b1c298a0d26f4ec38fa43327` |

Original arcade games remain the property of their respective rights holders. Preserve all upstream license notices in the parent project.
