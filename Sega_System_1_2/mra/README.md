# Sega System 1/2 — Pocket ROM assembly recipes

These recipes target the exact Pocket release format. **Do not use the archived MiSTer input profiles directly**: the Pocket builder prefixes an `S1` header, four mode bytes and two DIP-default bytes, pads the payload to 524,288 bytes, and applies certain per-set corrections.

The verified subset below can express that contract using plain MRA. The recipes are derived from the profiles included in `SegaSystem12_Pocket.zip`; expected MD5s come directly from its actual instance JSON files. Chip sizes used to compute padding are from [upstream MAME source](https://github.com/mamedev/mame/blob/master/src/mame/sega/system1.cpp) (blob `87f77b79840d10e6aa7cf3571144ab8a9fea8996`). Nontrivial hardware encryption lookup tables are emitted only when matched byte-for-byte to open-source MAME constants, with [license and provenance notice](NOTICE-MAME-BSD-3-Clause.txt). Validated geometry and lookup-table replacements are compiled directly into the respective MRA byte layouts.

## Build locally

Use the [standalone MRA tool](https://github.com/sebdel/mra-tools-c) and your own lawful matching MAME ZIPs (including parents where noted). Run `mra -z "/path/to/mame/zips" -o "/path/to/temporary/output.rom" "/path/to/recipe.mra"` in an empty temporary folder, substituting the exact names listed below. The result must be exactly **524,296 bytes** and have the listed MD5. Verify with `md5sum` on Linux, `md5` on macOS, or `Get-FileHash -Algorithm MD5` in PowerShell before copying. Some converter versions fall back to filenames even on CRC errors, or return success with truncated output. Do not trust a successful exit status alone.

Copy only matching output to `Assets/segasys12/common/` on Pocket SD and keep its exact name. No actual arcade ROMs are provided or uploaded. Each emitted recipe was tested with synthetic fixture chips of the exact expected lengths against the existing builder assembly function and standalone converter, then independently converted using lawful owner-local MAME archives on the owner’s PC: **59/59 outputs matched exact size and the shipped Pocket instance MD5; all 59 were also byte-for-byte identical to direct execution of the released Python batch-builder and its guarded lookup/geometry postprocessors (matching SHA-256)**. See [validation receipt](VALIDATION.json). Temporary generated ROMs were removed locally. This is format qualification, not a new hardware-playtest claim.

| Recipe | Input ZIPs (split/merged fallback where needed) | Output | Expected MD5 | SHA-256 (direct reference) |
|---|---|---|---|---|
| `4dwarrio.mra` | `4dwarrio.zip` | `4dwarrio.rom` | `a0fb73159c2fd10f00e51ea778257d6a` | `a5c808d3867215f683a1620f5d3d8581a9c1dd9174133b120a903b8afe085e40` |
| `brain.mra` | `brain.zip` | `brain.rom` | `b4dfd7a3b2d1532faae1cede9b759caf` | `49c2a34b8d9c20d00fd0e08e02a19db7b0bee6eb4273c899df3911600308b65f` |
| `bullfgt.mra` | `bullfgt.zip` | `bullfgt.rom` | `fa9365a68dd327bb2cc8e583b7d7f660` | `005b738d9905ba5cb8c13a1a447fd64e5d776ac45740b8fd66e468ee62ce19b1` |
| `chopliftu.mra` | `choplift.zip`, `chopliftu.zip` | `chopliftu.rom` | `85ed8a337fa7e8b6ddf22996a6388a2b` | `d00f8b74bf67208064e5eb7b08f61062b62cddfa85b68fd0e3ead63b108bdc09` |
| `dakkochn.mra` | `dakkochn.zip` | `dakkochn.rom` | `ddeca396f56ef0dee5c92f5fa5b187c7` | `67bb32c98e8f188c29f93bfee78a3d4fee025a4094561b61c4a4b9f3cbe5550d` |
| `flicky.mra` | `flicky.zip` | `flicky.rom` | `32ae14bfe1261da04c4848ad68e4717c` | `c49a553e71cdfc3b083a0d5889b42af6e9b9d77180e76a3da20f4c3ffb245f6e` |
| `gardia.mra` | `gardia.zip` | `gardia.rom` | `94b0b302c00913215d135e02fcdcf517` | `e2ac127e1f3f003cee1dd444fc31f93acb6c36ae1557e1768e74f193ea17b080` |
| `hvymetal.mra` | `hvymetal.zip` | `hvymetal.rom` | `131d99ece995b43c41a786700b637b1c` | `cd445fed27ef104834811675652943a8c25de340884ac8dca5d02fd0821092db` |
| `imsorry.mra` | `imsorry.zip` | `imsorry.rom` | `a59f10718c7c574a336028fb91c07fed` | `f616da980a6fd6fec2186c74a8ec6c61d1b8011973cd0aa0f1b8b2a616954b2e` |
| `mrviking.mra` | `mrviking.zip` | `mrviking.rom` | `74caf384b7a4ae2746fa5b96c93ec05b` | `f95beb5ff6a7bbba262d3486ccc2f53819087ac2e4634d4bcc01d39208a9aabb` |
| `myhero.mra` | `myhero.zip` | `myhero.rom` | `1a4c35af3af6310942bd9a211cbe1964` | `d45c05b0d51a82498a06aa378b67887b38578a74d753a7a670d65f639f4db553` |
| `Ninja Princess (Japan).mra` | `nprinceso.zip`, `seganinj.zip` | `Ninja Princess (Japan).rom` | `8c4029db8c10dfbc4c01ed011bc54966` | `47b5426366b7dea3f87a00b08d0a99ced74a3672f2c7c98ade3ad0ea0e5f0fbc` |
| `nobb.mra` | `nob.zip`, `nobb.zip` | `nobb.rom` | `b97c1ac335ae9ade5edcae5abd8a26e5` | `2be260a888be7ef51160bbe258cb54689f3fda4fc69be9390165ed4eccd92683` |
| `pitfall2.mra` | `pitfall2.zip` | `pitfall2.rom` | `cc20b77d4b80427a142f63be2d919cf1` | `198a41541d74be009318dc5567ffdfc823c984d57d3d01d7feb87b4b19cedb94` |
| `raflesia.mra` | `raflesia.zip` | `raflesia.rom` | `250759af9488fca0926595384838fefb` | `fd1feaf0cec95db6b9d8a0d9f824e465df58f9ed63b795070ff2798e04621b7d` |
| `regulus.mra` | `regulus.zip` | `regulus.rom` | `0d5e0fe0d0eb1b2d675223be3983b147` | `b3672f2f485e6822ca36510a136678dcf473a13615b6e5761816107fbc31c811` |
| `seganinj.mra` | `seganinj.zip` | `seganinj.rom` | `6f71fe47f15fc50a1055fc64d463dbdc` | `3c4306f1ad67d94ceb4523cdc0ecf1ab57deba5fbb45f8fe423a7be71ac1cbac` |
| `Seishun Scandal (Japan).mra` | `myhero.zip`, `sscandal.zip` | `Seishun Scandal (Japan).rom` | `eaba90cb425ad31216b8a7fcdb468c63` | `3bb192bf47e80d51b16f1bb336259e30f314b16cd23e161d18905e6503d9a3c8` |
| `spatter.mra` | `spatter.zip` | `spatter.rom` | `20b14196f54f401bba51bf66c232af32` | `28ebfc4423eefbf61b76bd2cdfcc5cddc892c144df9528548ac746025a75f1d9` |
| `starjacks.mra` | `starjack.zip`, `starjacks.zip` | `starjacks.rom` | `6214ebd46302b3605d9e9e24e57be20d` | `ac39a7c5ee9eecd8656cac9d4da4e936856b323a322a89693782f3f92dceb9ad` |
| `starjack.mra` | `starjack.zip` | `starjack.rom` | `7308d83ac1b13f2bcbf9b42880d3d7e0` | `ec5ebfaa216ed5f3383ae32c66ab2eedab20955c305c923cfd5ae122ac9e321b` |
| `swat.mra` | `swat.zip` | `swat.rom` | `d78b28ee7053541bf4c9aeae52b6352a` | `62ccfe1cf349de70db8582256c8c02317dea8482d7deed896875a7514f1de97d` |
| `teddybb.mra` | `teddybb.zip` | `teddybb.rom` | `251ea633860b01d1f6ec4e4f2c1fe373` | `4ce20c3b0bdf7956975f4799007c331d99e078b41e5b06ccd7ed33db82d2e9ab` |
| `tokisens.mra` | `tokisens.zip` | `tokisens.rom` | `c09557765265faa9cc8aa72cef9be041` | `bffd90f5b801dfc5f38ab06d9ecf705486e470f91f99f95014d60921fb39a036` |
| `ufosensi.mra` | `ufosensi.zip` | `ufosensi.rom` | `71f18341b6493c3daa93104eaffc7653` | `4b92ae8fb596111c387c7828ebe988636cec8313aa60b67361caa2a400a1f1a1` |
| `upndown.mra` | `upndown.zip` | `upndown.rom` | `c9b73250fca918ebcc64421ddab1317c` | `7496638284a500b48ebd46db08b7a3382a4593d34dc7a8302c4abd9336e58320` |
| `wmatch.mra` | `wmatch.zip` | `wmatch.rom` | `02d976b800412efde5a15828071b9167` | `8ecbc3c041590e30ae4799a968ec43f8ddc35d3604cd1a62f9ae295801e84169` |
| `wboy.mra` | `wboy.zip` | `wboy.rom` | `dbd5bcfed206c132af80fb7de8c9f976` | `c1d1e6092c2436b58780d8f0536d6c8ec2eedde8bfaef570ab7feb291ba3d2b0` |
| `wbmlvcd.mra` | `wbml.zip`, `wbmlvcd.zip` | `wbmlvcd.rom` | `db7ddff43448345b387271ae341b14f4` | `b604f569a6ccd7f5810a1fcc24164d82b7e5c84d9972c250c27de37f29117a71` |
| `wbml.mra` | `wbml.zip` | `wbml.rom` | `656f8f86ba7405289e86b77f4162eb7b` | `1085432340a9970e5388a7232592ab928b2f92965f01a6bc7a89fda64643090a` |
| `flickya.mra` | `flicky.zip`, `flickya.zip` | `flickya.rom` | `32ae14bfe1261da04c4848ad68e4717c` | `c49a553e71cdfc3b083a0d5889b42af6e9b9d77180e76a3da20f4c3ffb245f6e` |
| `flickyo.mra` | `flicky.zip`, `flickyo.zip` | `flickyo.rom` | `6ea692d6f411edf3d317f04bdda70c62` | `9f1ed8d1770a29f759d46ca7b4dd5ec805d3f2bb2b11132be7a25a746b07f5b6` |
| `flickys1.mra` | `flicky.zip`, `flickys1.zip` | `flickys1.rom` | `d9740ee2a706596a351a3bc42473e668` | `a9a264f5305fc8f32a1715c11f89ae669bebde79938e354d622bc93377c93e5e` |
| `flickys2.mra` | `flicky.zip`, `flickys2.zip` | `flickys2.rom` | `401a582a56b4c999e6148be909a313cf` | `738769418c259ba4fbc2747087b25562a682fbebc100fdb6957482c4e673fbda` |
| `flickyup.mra` | `flicky.zip`, `flickyup.zip` | `flickyup.rom` | `53c7b0d85d8585f2adb800b9440a54a3` | `b36fce997a857fc9e16d4c5abd1345b7ca6603f836251e82291bdc23871ed2b2` |
| `gardiab.mra` | `gardia.zip`, `gardiab.zip` | `gardiab.rom` | `72404e44d3bfdaa4882c78e42cd31b18` | `e4dd4d2a674425d7c622f0dbd5a6f740a24c2aa5130a30eba69698a9b64303f5` |
| `imsorryj.mra` | `imsorry.zip`, `imsorryj.zip` | `imsorryj.rom` | `b2f673e5e7720e34da301088d8540350` | `0f0ac69787d1cf1327d8862da68ce751835b4b764b0cf1efeb30d863cf1d4ac2` |
| `mrvikingj.mra` | `mrviking.zip`, `mrvikingj.zip` | `mrvikingj.rom` | `6ec2881d23cec6e0c08971d8d2ed3a20` | `3bec67a40499e1de69b0c9ee865b43b9915e3d6b6a0f35dd72e44f9b54945fad` |
| `myherobl.mra` | `myhero.zip`, `myherobl.zip` | `myherobl.rom` | `6cdcc3549620bc68ecb3a0e9690bf6fe` | `ac6927b5999c541baefbe2381331b7ab7977604beb793912824360da99569ea8` |
| `ninja.mra` | `ninja.zip`, `seganinj.zip` | `ninja.rom` | `8ed9e742acb5b1c126eea1776c82ee8d` | `27249b60281fe70469e13fa11b4e8ed150020b19383e971283d7a58d2b3ca7db` |
| `pitfall2a.mra` | `pitfall2.zip`, `pitfall2a.zip` | `pitfall2a.rom` | `9b7cbd39239cb4eff67f102d199a8436` | `39eb9e94a237302c34ee2663069606f4392392278d0112c5ac886d012f4e90be` |
| `pitfall2u.mra` | `pitfall2.zip`, `pitfall2u.zip` | `pitfall2u.rom` | `fd3c4564189aacd47ae25b7702dce1b0` | `8937a091df163cf756591a0341c48e2b27293305009bf94d6bd099f7e569a1da` |
| `raflesiau.mra` | `raflesia.zip`, `raflesiau.zip` | `raflesiau.rom` | `447704e61cdc75aa0e2eeb6421765088` | `7a1f0d2883c53bfef6e27c7b96c0808c092e3393941b9b4b0a9a184c2c9eed5e` |
| `reguluso.mra` | `regulus.zip`, `reguluso.zip` | `reguluso.rom` | `b5ed71833cbe9a39e43e261dd3af6808` | `e593bf760d111902d74c0ba9a62ce6e0f361681ab0b6c5232e7858d34ed85807` |
| `regulusu.mra` | `regulus.zip`, `regulusu.zip` | `regulusu.rom` | `d3c9c7b80d9cd30f1ff937fdcc6c2222` | `6af48f6d4b49bfb0e0a82215ebd4644840e35981e9f78e55bdc398dc49345493` |
| `spattera.mra` | `spatter.zip`, `spattera.zip` | `spattera.rom` | `f8b8a69843e25d71033ea8ef1cb3f558` | `2619a82b000970b883bdec24e953e19e822ebd30f8e75b7aa07278ab3b377732` |
| `ssanchan.mra` | `spatter.zip`, `ssanchan.zip` | `ssanchan.rom` | `c08ae7d47e45ecc470a676a71ddfcf52` | `f119547f5e6538508806c57816ca9703454c6acd0a58f6e9e95440065026bf99` |
| `teddybbo.mra` | `teddybb.zip`, `teddybbo.zip` | `teddybbo.rom` | `6c348a8c5619ce44d5ac19c924bebdc7` | `82d7abb6840ac1cd2557310d22278c8355b61d0b42510ae470858ae9476015ec` |
| `thetogyu.mra` | `bullfgt.zip`, `thetogyu.zip` | `thetogyu.rom` | `c06e1a8d98321fafd09a805e262d977c` | `2649644b14011e29f1f260e82c7b98ad5246cebc879c665f893f112cdc19d05a` |
| `tokisensa.mra` | `tokisens.zip`, `tokisensa.zip` | `tokisensa.rom` | `ab01e2ecaaeed9faeea39ff868fa3f4b` | `2e7698e7af5fde1d2d226dcc4af6e20e1e5583bd837e4f6e5eff4ebcd3a5b7be` |
| `upndownu.mra` | `upndown.zip`, `upndownu.zip` | `upndownu.rom` | `4dff35282306d3c50b872bfebc7ec322` | `1fb3295bb77d477f4c198ca0c1a2600a732ff8bfbde2674d5bb1c0b5e550b9f8` |
| `wbdeluxe.mra` | `wbdeluxe.zip`, `wboy.zip` | `wbdeluxe.rom` | `8fd639e579e5e41c6173822d06f4f2cf` | `9b4d06025581af2b9c7b5ca5b077a6c2799717ec6e833882803e528dbadc5fc5` |
| `wbmljo.mra` | `wbml.zip`, `wbmljo.zip` | `wbmljo.rom` | `d21be545999baaefe179e84938ec942d` | `1a6d26956667178e9913886520a519a6882456124232af4632aedf9cde137662` |
| `wbmlvc.mra` | `wbml.zip`, `wbmlvc.zip` | `wbmlvc.rom` | `6db71113ffd56c7423556b21382daad7` | `e17779f402dc2a8ac8fd7e6f233c3cf304908a4b4d3098daff24c727ac713968` |
| `wboy2.mra` | `wboy.zip`, `wboy2.zip` | `wboy2.rom` | `083e17a4fc762dee7db61ad7c9d65d4b` | `e92d80d1cd2fe28f97f4848734632ee16a57d8db46680df55623913f0ec8c38d` |
| `wboy3.mra` | `wboy.zip`, `wboy3.zip` | `wboy3.rom` | `ff8f703eb643236e12542dbca57c3a97` | `8b3bbc795ee468b8b34245321ea3328faee869a2cc758f7420f6f72fe145277e` |
| `wboy4.mra` | `wboy.zip`, `wboy4.zip` | `wboy4.rom` | `01b952e55380e41dddf2aa2b5d1292e9` | `0267956769755aa28e40a13fcde93d228c11a7526c66ad1472281d7965779b6f` |
| `wboyo.mra` | `wboy.zip`, `wboyo.zip` | `wboyo.rom` | `e5a3d20652a96e26f27a4ccccedebf77` | `c2f3dce75f97b6e6f06507e430dda6260d73ea7dbdc59ec103bd2085d0a16ae8` |
| `wboyu.mra` | `wboy.zip`, `wboyu.zip` | `wboyu.rom` | `5464d0512e5b956ccf56491eaadfa314` | `cab2dd589ec16c15aa43b13f4696d64c4d2a05d11ff50f90575745d0f1664913` |


Original arcade games and trademarks belong to their respective rights holders. Preserve the parent project notices and licenses.
