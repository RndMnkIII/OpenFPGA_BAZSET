# Puckman Multi MRA recipes

One offline recipe per supported set (159). Each makes the exact 147,712-byte file the core loads. All were compared byte for byte with the ROM Builder using mra-tools-c and local MAME archives.

```sh
mra -z /path/to/your/mame/roms -O /path/to/empty/folder -o NAME.rom NAME.mra
```

Copy the result to `Assets/pacman_bf/common/roms/` on the SD card. No ROM data is included.

| Game | Your archives | Output | SHA-256 |
|---|---|---|---|
| Abscam | abscam.zip puckman.zip | roms/abscam.rom | `629d366c4d418941f04bfc12672c5108db1c3e6d61fa3f67d7e46a354d58d767` |
| Ali Baba And 40 Thieves | alibaba.zip | roms/alibaba.rom | `e5250bf1f52ec68d8d5eb2d30d25c06bc98a9e796f7dbf0ae626246308b03789` |
| Atlantic City Action | acitya.zip bwcasino.zip | roms/acitya.rom | `010d63fa1bc07f9f5cc0f69797ef14e2eb6b08948c1c6c19c4c1827e8a7abc99` |
| Barracuda | baracuda.zip puckman.zip | roms/baracuda.rom | `3df16fc9983cf62a957ad2b2f3f8903dd5bd749eb31bdebe0ee02da275cb4af9` |
| Birdiy | birdiy.zip | roms/birdiy.rom | `8e541c560269095ff2f11fddbacc83ab201f83a3a6fe57433abe033aebdf1b18` |
| Boardwalk Casino | bwcasino.zip | roms/bwcasino.rom | `f9c15ebf0f54d547158ddc2299063de6f2e088168412e8914f7bc03a50b33404` |
| Cannon Ball | cannonbp.zip | roms/cannonbp.rom | `8f4cbd730551d4f8acde13490fdbf491875fa98707514b5702e4b2bf7beb55da` |
| Caterpillar Pacman Hack | ctrpllrp.zip puckman.zip | roms/ctrpllrp.rom | `31f3959fe714db447359c061276b8303b1aeadb07bb3abde2c4cafc29b3d2776` |
| Crock-Man | crockman.zip puckman.zip | roms/crockman.rom | `605c43cfd907dbbf2234ce0b4d5aef02dc1b1fd2c0eda6793cd045dc8f1265db` |
| Crush Roller | crush.zip | roms/crush.rom | `a9cab00f561de28f10ea09332e98a1d331e50591e9f7f5c9333bc04fd80f9142` |
| Dream Shopper | dremshpr.zip | roms/dremshpr.rom | `fe7f6c8ccbc1c0e0d4ac280d23084085efaa884aa992eb90e7e401c33a13381d` |
| Driving Force | drivfrcp.zip | roms/drivfrcp.rom | `e3acc4a300e161305ff23f9f211b204bd096707e90c9abf899a30b9ac5d8db79` |
| Eggor | eggor.zip | roms/eggor.rom | `6a0c5d1c7238f7b005a3b4377a8da04220666159f82e57914a3a67d53fe3b94a` |
| Eyes | eyes.zip | roms/eyes.rom | `8a709b6c0d619cfa18628f035902f2ce020e1c8eb46b5aeb8ac719a6594cb3ff` |
| Gorkans | gorkans.zip mrtnt.zip | roms/gorkans.rom | `3bc2a94a5fce73ffce4996152996bbf9eed4918609a465cd611c1ac13c4abccd` |
| Joyman | joyman.zip puckman.zip | roms/joyman.rom | `76b3c718f68da36c3797c2734f04e93982f1d3f67755427fbb0e33d0fb008225` |
| Jr. Pac-Man | jrpacman.zip | roms/jrpacman.rom | `3f32f152578a67fa5f21bb4c945f57a62e53c2ce20a022d28155b2f2e48f0220` |
| Jump Shot | jumpshot.zip | roms/jumpshot.rom | `16a064ff7308af0818c3c35bcef798e729a7917a2cdae2b5f4d53dcd0d0bbcf4` |
| Jump Shot Engineering Sample | jumpshotp.zip jumpshot.zip | roms/jumpshotp.rom | `30f952e6893c26887d2eb215b9574e590445436fcd2703574ab8c1c5f355ca94` |
| Lizard Wizard | lizwiz.zip | roms/lizwiz.rom | `0c91a61fd027df11c22dbe79f82977e11ff69041878fb7597640acf8bf7982ed` |
| Miss Packman Plus | mspackpls.zip mspacman.zip | roms/mspackpls.rom | `aa1e29acb5c9d38487d129af334c261045d7d2379a684e9956ad71a492903ded` |
| Mr. TNT | mrtnt.zip | roms/mrtnt.rom | `581d8959151dbc2158494a86bd90a598eb8702ab5196309d18097a7c6243e1f2` |
| Ms Pac Man Twin | mspactwin.zip | roms/mspactwin.rom | `4bce4e8b67e8cb0d0ef66c18ade452297d277ba748bf7aa30d00b86cb12bd139` |
| Ms. Pac Attack | mspacmat.zip mspacman.zip | roms/mspacmat.rom | `ab6f7d32486492995da770402a0780195819e05060862a899ddcecad358df530` |
| Ms. Pac-Man | mspacman.zip | roms/mspacman.rom | `c3311cd2b225412be3cc3bbff93af1f23441023440ff19c9421abe5c137b693f` |
| Ms. Pac-Man Heart Burn | msheartb.zip mspacman.zip | roms/msheartb.rom | `bb42920ed47fdb3b9473b06eae8eb550eceefd4949d7017f26554c3ef89c2ead` |
| Ms. Pac-Man Plus | mspacpls.zip mspacman.zip | roms/mspacpls.rom | `27ca4c8d87db5331c055d51383ec9a96c932487980e1a826a5c61958b4ee4487` |
| Ms. Pacman Champion Edition - Super Zola-Puc Gal | mschamps.zip mspacman.zip | roms/mschamps.rom | `837006c87eed4d2e4180b20475c9cc14e29f911e468000ce6b1d140ce961c564` |
| Ms. Pacman Champion Edition - Zola-Puc Gal | mschamp.zip mspacman.zip | roms/mschamp.rom | `e6a2e330837670bfdb7d076b4d3425b002d281950e5bf0faa43e1250bfd10c97` |
| Naughty Mouse | nmouse.zip | roms/nmouse.rom | `3660c1e216298e6a2344caa7072c537e6eec11099c4e7b54b2a8a05388809827` |
| New Puck-X | newpuckx.zip puckman.zip | roms/newpuckx.rom | `f952416bcf2720c29a80c76d414497dc216cae417cbb03caf06a21346073516c` |
| Number Crash | numcrash.zip | roms/numcrash.rom | `b8d18b855c478219d0e7d7712751939e98416742d15a864b88a5b9d354eb14b8` |
| Pac-Man Plus | pacplus.zip | roms/pacplus.rom | `1ed9a2dc1a69c8ee51c03801c864893aa476302319a14401e47f1c18b9385d8d` |
| Pacman Club - Club Lambada | clubpacm.zip | roms/clubpacm.rom | `abe4e957c6a4c59e918492b6c7ed2e3267fa500059453eae7d86b70867ac095e` |
| Pengo | pengo.zip | roms/pengo.rom | `3d33322ff8a3a4ad80ecbe881a1b2b49995f1b7a7232014eea89806f181d36ac` |
| Piranha | piranha.zip puckman.zip | roms/piranha.rom | `5f38b7f6cea29f2b418b5cba5e9f890944780d9a150db5150fcd679f999c60c6` |
| Ponpoko | ponpoko.zip | roms/ponpoko.rom | `68e44729a6e864c2296bd081712c7fac75afedb6b94aaa95ac9584a744b4f7e5` |
| Popeye-Man | popeyeman.zip puckman.zip | roms/popeyeman.rom | `410db1c2d49988ab3b0d3eb28681ac4fa5ec9e63eb0b7a4a1606441c558d30e6` |
| Porky | porky.zip | roms/porky.rom | `307cf26fc75a8b765d6501b64f62ee87d499901696b162a3f2d760313c4f750b` |
| Puck Man | puckman.zip | roms/puckman.rom | `b2345e6ba89af3b18e30782be00de1f53019cc2d16e7a2931b009064df56364a` |
| Shoot The Bull | shootbul.zip | roms/shootbul.rom | `ee30f8c868212c74e40e10c982ee68e773877371b9ffd74931f7c489d63172e7` |
| Super Chick | schick.zip | roms/schick.rom | `f9ec452a5d3d7aad29aa04cc2c423d8006b5ef48553e0790b229a4d3ad969da6` |
| Van-Van Car | vanvan.zip | roms/vanvan.rom | `2ce9909ce1cbd469a67abbde392f9bf06cd427f744699a0e649251f31496b94c` |
| Woodpecker | woodpeck.zip | roms/woodpeck.rom | `9341f8a2dbd1cfcc3e78a09dffd3f3ab6f1a0997ac37d35c82fd987eabb28b50` |
| Beastie Feastie (Pac-Man Conversion, Set 1) | beastfp.zip suprglob.zip | roms/beastfp.rom | `6db41404d40cd8fd1a282850cda562e7c6cb2e0623e17b868e076a7a9e257e76` |
| Beastie Feastie (Pac-Man Conversion, Set 2) | beastfpa.zip suprglob.zip | roms/beastfpa.rom | `14dd59fb4c939f7485d1cd3a719a65aaddda8d46aa3faa592e0d9a2f08fd25f6` |
| Buccaneer (Set 1) | bucaner.zip puckman.zip | roms/bucaner.rom | `8c3a002df8c01c8e09b848937552981232f8da659fa8f2305e899a4500fa2eb4` |
| Buccaneer (Set 2) | bucanera.zip puckman.zip | roms/bucanera.rom | `df287091942c25c399630dd1cb81898df4d61d40262af139ec87c528aa24f20a` |
| Candory (Ponpoko Bootleg With Mario) | candory.zip ponpoko.zip | roms/candory.rom | `01d0a66254a37df4aa9133fd2f775f57d1265ba0135ca0205cf80c5ad92079b5` |
| Come Come (Petaco SA Bootleg Of Puck Man) | pacmanpe.zip puckman.zip | roms/pacmanpe.rom | `6a3e54dccf8790873ad079905cc7c75467b6410c64f43194d8c8c12d21853474` |
| Come-Cocos (Ms. Pac-Man) ('Made In Greece' Herle SA Bootleg) | mspacmanbhe.zip mspacman.zip | roms/mspacmanbhe.rom | `6d079dd43c38deae3384cc0bb439d2b822eada04fb816fd371c182203be65ebc` |
| Come-Cocos (Ms. Pac-Man) ('Made In Greece' Tecnausa Bootleg) | mspacmanbcc.zip mspacman.zip | roms/mspacmanbcc.rom | `e42d7bd8e67d652f731d6e94cad1a252ac2b7eb55782ad10db02aa9acadddeac` |
| Come-Cocos (Ms. Pac-Man) ('Made In Greece' Triunvi Bootleg, Set 1) | mspacmanblt.zip mspacman.zip | roms/mspacmanblt.rom | `e33d8d4631c9536fa509e1ebd798b5eab0f2d88702bfbd94101a90597399be24` |
| Come-Cocos (Ms. Pac-Man) ('Made In Greece' Triunvi Bootleg, Set 2) | mspacmanblt2.zip mspacman.zip | roms/mspacmanblt2.rom | `ba016055a72d17a45eb201aaff9489316c84f238d13f2d689fcd915ae8a7b007` |
| Come-Cocos (Ms. Pac-Man) ('Made In Greece' Triunvi Bootleg, Set 3) | mspacmanblt3.zip mspacman.zip | roms/mspacmanblt3.rom | `6db79b44b4cfa8499b4eacc00183fe9f3780a76f4e34d1a23c1fb4e85a0ed0eb` |
| Come-Cocos (Ms. Pac-Man) (Cocamatic Bootleg) | mspacmanbco.zip mspacman.zip | roms/mspacmanbco.rom | `f2275417ea8da4c60ac427937d21936a5fb04f2da5f3e36cd661415dcaa98ba3` |
| Crock-Man (Marti Colls Bootleg Of Rene Pierre Crock-Man) | crockmnf.zip puckman.zip | roms/crockmnf.rom | `e981ca4bb1a7456631d8524fcd264a9a56dc46e4166f52fb1f6e55297a3cdf80` |
| Crush Roller (Bootleg, Set 1) | crushbl.zip crush.zip | roms/crushbl.rom | `9aec1f1187ade0621a0e5fce0788e3a4377fbf9c9c8d7d47fff692b452332679` |
| Crush Roller (Bootleg, Set 2) | crushbl2.zip crush.zip | roms/crushbl2.rom | `827d56376f00b3dd6152422872e669c5f230e91ec7d1613289c9bb38d09107fc` |
| Crush Roller (Bootleg, Set 3) | crushbl3.zip crush.zip | roms/crushbl3.rom | `1484c9ceac237bdd990b3956a91d157f9252b0c7f7b29a2f708543f483d3f1d1` |
| Crush Roller (Bootleg, Set 4) | crushs.zip crush.zip | roms/crushs.rom | `e6028d89ba0a666c00fdb0ce2fb279e388a6131604bde4b15ffc24a722b5182b` |
| Crush Roller (Famare SA PCB) | crushrlf.zip crush.zip | roms/crushrlf.rom | `1a350a8a5fa1522adc0779677c6f98b9482c076b0ba8b7bc395272c86e492e33` |
| Crush Roller (Set 2) | crush2.zip crush.zip | roms/crush2.rom | `764a764b7b9e42a1a9e2ece76f058eb2c26ad6a9f3676c271969e1c117f5fdfc` |
| Crush Roller (Set 3) | crush3.zip crush.zip | roms/crush3.rom | `f63a4e633a22a0a1d77184039409e16f799cc96e344803e09018da468806ec96` |
| Crush Roller (Set 4) | crush4.zip crush.zip | roms/crush4.rom | `4934960181886f2f76f50437bf600b5d19cb9fa2dfa366817c71a524e9db1b84` |
| Crush Roller (Set 5) | crush5.zip crush.zip | roms/crush5.rom | `1ce2a0c266698167b40d2e3b537ed82d9aa66d59dbc49a5ea46fb457ec224bf0` |
| Eeekk! (Pac-Man Conversion) | eeekkp.zip eeekk.zip | roms/eeekkp.rom | `23755373eb3eacbdf75caab6748e91eb0c397879c348be96239d47f472ca46b2` |
| Eight Ball Action (Pac-Man Conversion) | 8bpm.zip 8ballact.zip | roms/8bpm.rom | `2abd6ee4016d5ba6961a4a971da0f60d028dafd21309c9e6ad918642dd3f87fb` |
| Eyes (Bootleg, Set 1) | eyesb.zip eyes.zip | roms/eyesb.rom | `4af1545ca9c3e243e8cb59e49677df14e4f7e52f2151f95084660e80fc57533c` |
| Eyes (Bootleg, Set 2, Decrypted) | eyeszacb.zip eyes.zip | roms/eyeszacb.rom | `e834b42f1a6e99541aa0ad5be2fd5f3f8193ecc54a243f03890c92565ee208b7` |
| Eyes (Italy) | eyeszac.zip eyes.zip | roms/eyeszac.rom | `fc0aed94a0ff446fb0dd448744dd9ba6ada38e9b91d98520f216a88eb5209447` |
| Eyes (US, Set 2) | eyes2.zip eyes.zip | roms/eyes2.rom | `156d7f54edb68db0ee5c7f61d4c707b33f802494fa151f1da06d8d43cc7b3315` |
| Hangly-Man (Set 1) | hangly.zip puckman.zip | roms/hangly.rom | `4e8042d0d89a260f5358ad54f6dc8cfc72fec493a8a0b3937c616fa9e756b420` |
| Hangly-Man (Set 2) | hangly2.zip puckman.zip | roms/hangly2.rom | `869918c87247e290c921d5599f8b3fb8218802028d4080d688d24662a78411b1` |
| Hangly-Man (Set 3) | hangly3.zip puckman.zip | roms/hangly3.rom | `4c697fbb1090df79272ec2f7cab0053d749f1c832322d7319cb69b72f5a00aa9` |
| Jr. Pac-Man (Pengo Hardware, Bootleg) | jrpacmbl.zip jrpacman.zip | roms/jrpacmbl.rom | `3b2520c4562064d8f0af3a691c82667ec34004ab9bb2ce918dd1b9c93cce0ec8` |
| Jr. Pac-Man (Speedup Hack) | jrpacmanf.zip jrpacman.zip | roms/jrpacmanf.rom | `aeb0b4d5f97913dd51818c112920492f2738760ebb0fe308993125e9640952c2` |
| Korosuke Roller (Japan) | korosuke.zip crush.zip | roms/korosuke.rom | `84527621e4ea55cf02fce1120acb2d86825d08b764f61755c0059f23bca73acb` |
| Magic Brush (Bootleg Of Crush Roller) | mbrush.zip crush.zip | roms/mbrush.rom | `ccaf82db861440ba119c2c1df7c938053d21bb6ee1fe375ebf1671c37543b83e` |
| Make Trax (US Set 1) | maketrax.zip crush.zip | roms/maketrax.rom | `01e8e3dd732b92038d62a46e02f8ac104b6c8e33484ce0605c4b76e431df77af` |
| Make Trax (US Set 2) | maketrxb.zip crush.zip | roms/maketrxb.rom | `9fb1073751c316052ce1bf825209e7328269579e74100fdb48c825967ff7800c` |
| Miss Pukman ('Made In Greece' Datamat Bootleg) | mspacmanbgd.zip mspacman.zip | roms/mspacmanbgd.rom | `e2886b452035dd171d97889331b06df81dfa7536ce0473387d16463a961c58c4` |
| Mr Pac-Turbo ('Made In Greece' Fermin Bootleg) | mspacmanbgf.zip mspacman.zip | roms/mspacmanbgf.rom | `b2951c11f66448a6b919b711f74a13612622beba42397d460c80207db1421915` |
| Ms Pac Man Twin (Argentina, Set 2) | mspactwina.zip mspactwin.zip | roms/mspactwina.rom | `7b20a74d7e03e0d0bdc546c5f93d2ece7e1acaff502693ae32fb6426eab51b8f` |
| Ms. Pac-Man ('Made In Greece' Bootleg, Set 1) | mspacmanbg.zip mspacman.zip | roms/mspacmanbg.rom | `91c6fee5183015f1f91c4f8f563c0250ed1a960fcecb14295f8e4846d4e861d0` |
| Ms. Pac-Man ('Made In Greece' Bootleg, Set 2) | mspacmanbg2.zip mspacman.zip | roms/mspacmanbg2.rom | `ec12f4c65c90a9e62f526318733c0a61ec87eb339862dcc8b720ce027564c922` |
| Ms. Pac-Man ('Made In Greece' Enavi Bootleg) | mspacmanbgc.zip mspacman.zip | roms/mspacmanbgc.rom | `bf5a4052b1f7a40f865ff8582a31ccb9b3250608273b06f95215b74e0e35148c` |
| Ms. Pac-Man ('Made In Greece' Triunvi Bootleg) | mspacmanblt4.zip mspacman.zip | roms/mspacmanblt4.rom | `171cc395fd9f081308622be82cbcdddca4a7eb72b5d5b18b658cf18937d18c9d` |
| Ms. Pac-Man (Bootleg On Crush Roller Hardware) | mspacmancr.zip mspacman.zip | roms/mspacmancr.rom | `8062e78499eb21367d7570076577968359bfb89893a2a19341ea37b567fbec30` |
| Ms. Pac-Man (Bootleg, Encrypted) | mspacmbe.zip mspacman.zip | roms/mspacmbe.rom | `f8165a803df27accd2b005fea395b1aa4a90417c218a7260357083534385efd5` |
| Ms. Pac-Man (Bootleg, Set 1) | mspacmab.zip mspacman.zip | roms/mspacmab.rom | `1071a6c7dfb0e1f7934bd22758856f35105bb66a891533cffa4f29193df6bd48` |
| Ms. Pac-Man (Bootleg, Set 2) | mspacmab2.zip mspacman.zip | roms/mspacmab2.rom | `20d39e58f361d602c319baef7fcf3784020c2ed9945bf634562d66d084d27cfb` |
| Ms. Pac-Man (Bootleg, Set 3) | mspacmab3.zip puckman.zip | roms/mspacmab3.rom | `19405fa727dd61efdf9788409c4faf7f93f1d5c2344e87f7b8fc81d7b889d7a9` |
| Ms. Pac-Man (Bootleg, Set 4) | mspacmab4.zip mspacman.zip | roms/mspacmab4.rom | `4ed2ce7a589d3cd205d21a4dbf395aa80a10550e337da15c564be0d2761361c8` |
| Ms. Pac-Man (Bootleg, Set 5) | mspacmab5.zip puckman.zip | roms/mspacmab5.rom | `4e5879e47f6c1b08be0cff565380681b4f2ed369d96d6d4a6f064983bd4b4e13` |
| Ms. Pac-Man (Bootleg, Set 6) | mspacmab6.zip mspacman.zip | roms/mspacmab6.rom | `14969e8296e11ba0719f03ab3c115686a9fe91cf22513489cca6a6ca0af64ded` |
| Ms. Pac-Man (Elmac Bootleg, Earlier) | mspacmane.zip mspacman.zip | roms/mspacmane.rom | `831c2d91738ec40c3cb539a517d2d49bcd97b04915f4f6ea1e36a30a331d4bf3` |
| Ms. Pac-Man (Elmac Bootleg, Later) | mspacmane2.zip mspacman.zip | roms/mspacmane2.rom | `40f455855888b87961299fe28a77e0a12d8f6d9f13db64cd04d301cb97788d33` |
| Ms. Pac-Man (Impeuropex Bootleg) | mspacmanbi.zip mspacman.zip | roms/mspacmanbi.rom | `df6bd29278c53aa5ad2d23d3d271a3dcd0c5a2145f8ded21e9050dd89c23954f` |
| Ms. Pac-Man (Leisure And Allied Bootleg) | mspacmanlai.zip mspacman.zip | roms/mspacmanlai.rom | `8a3f60e769c5f438c80904bd962275ef0165d658689e2ff29f39bf0e651a243f` |
| Ms. Pac-Man (Marti Colls Bootleg) | mspacmbmc.zip mspacman.zip | roms/mspacmbmc.rom | `1ec9b9f672a38504087601a4c4ca6a4c8a46d8e142703c08e6b85941712d5422` |
| Ms. Pac-Man (Novatronic Bootleg) | mspacmbn.zip mspacman.zip | roms/mspacmbn.rom | `a662c3c66b77792239c46e6bfcd1f8b9c6aeb82ba15b16b8fb6fc2138a37aa4a` |
| Ms. Pac-Man (Playmark Bootleg) | mspacmanbpl.zip mspacman.zip | roms/mspacmanbpl.rom | `3c440298dd477e6d6c1c9cfd911e6e1aabdaf8cb111ecaf09d6fa91fbcc666d3` |
| Ms. Pac-Man (Speedup Hack) | mspacmnf.zip mspacman.zip | roms/mspacmnf.rom | `7e9606ec3f4e758082b13659b37dd69b185dfb1dbd8e71ffcd7d8544bf0920f1` |
| Ms. Pac-Man II (Orca Bootleg, Set 1) | mspacii.zip mspacman.zip | roms/mspacii.rom | `ee55be95ed51c2c68b91e7a25b1450ec6721c1fcdf7a614643d64df722df0898` |
| Ms. Pac-Man II (Orca Bootleg, Set 2) | mspacii2.zip mspacman.zip | roms/mspacii2.rom | `90bab6b649ab3636fe8712f3dd0480daa39bc4e3865d6f0a7dc56313ad01b112` |
| Mustafa And 40 Thieves (Bootleg) | alibabab.zip alibaba.zip | roms/alibabab.rom | `8f3488b4a7ed317b6db383c93cb15017282ac54ef0700abf723c12cab6c43a4d` |
| Naughty Mouse (Set 2) | nmouseb.zip nmouse.zip | roms/nmouseb.rom | `99a50725c5da43276121d4ce6b607af381ab2b4df3dd8e679b50db5dd5ed32b5` |
| Newpuc2 (Set 1) | newpuc2.zip puckman.zip | roms/newpuc2.rom | `18b8c47d87d46205fbd8f35e3e24a3f296bfc96a55ca6c64dfc6b22ca74ef46c` |
| Newpuc2 (Set 2) | newpuc2b.zip puckman.zip | roms/newpuc2b.rom | `d7479fcb0925ef59efd7b1d2e98ee1efd3fb0668b023b4ef14d01385fd16cc5c` |
| Pac Man (FAMARE S.A. Bootleg Of Puck Man) | pacmanfm.zip puckman.zip | roms/pacmanfm.rom | `b55ee5ee000274303810c06cdc909ee6363fbf3077e5f0a392fda64400375c9a` |
| Pac Man (U.Games Bootleg Of Puck Man) | pacmanug.zip puckman.zip | roms/pacmanug.rom | `07ff05eb7ead7e74ec20f469295c294fdd052ee33ab8b7d695427f5738a5898d` |
| Pac-Gal (Set 1) | pacgal.zip mspacman.zip | roms/pacgal.rom | `356a27adb5bd781dd991418177da50f97c6adf70d34692055c6694f18db1cc4b` |
| Pac-Gal (Set 2) | pacgal2.zip mspacman.zip | roms/pacgal2.rom | `1b1012c1158f255a20d0c497ad60a1b89cd5e929ce023422e022c75d73139716` |
| Pac-Man (Hearts) | pacheart.zip puckman.zip | roms/pacheart.rom | `cd7496af3ef6f064294cda07d70b3008694456b7d9e3006ef7343d5369977716` |
| Pac-Man (JPM Bootleg) | pacmanjpm.zip puckman.zip | roms/pacmanjpm.rom | `05599f7a295698a906751d1fc7a5afaa4e714f4c23b6fbc36d9925b31f83f121` |
| Pac-Man (Midway) | pacman.zip puckman.zip | roms/pacman.rom | `cd3129efae961a6c183765c1134bff17930a30cbd117c255fedaa810f92a03ce` |
| Pac-Man (Midway, Harder) | pacmod.zip puckman.zip | roms/pacmod.rom | `ddd81ae3b619a9ae103cd742e979ca31d8e9875dd3001b3e3ce1cbc5f0e88fa8` |
| Pac-Man (Midway, Speedup Hack) | pacmanf.zip puckman.zip | roms/pacmanf.rom | `d647245e02bdcb7e9a5bdbdedc88d8ca75be23beccc57d9c80ae3d7cb2b54b84` |
| Pac-Man (Model Racing Bootleg) | pacmanmr.zip puckman.zip | roms/pacmanmr.rom | `0648172f3066352ac60faf69b55996d790930d628a9d7169d66931787011e8a6` |
| Pac-Man (SegaSA - Sonic) | pacmanso.zip puckman.zip | roms/pacmanso.rom | `41662d90bb2d187cc372e5afb75b3e3d158a03f9219849ae20d1cb34f6ac1f3f` |
| Pac-Man (Video Game SA Bootleg) | pacmanvg.zip puckman.zip | roms/pacmanvg.rom | `1d6b76df22de6c249c2ccc4adc92bb2cbfb6b686acc33b7b0aa9685df58b851b` |
| Pacman Club (Argentina) | clubpacma.zip clubpacm.zip | roms/clubpacma.rom | `9c584b613c0b062d8c01c44d13ae8b80d16fce8158a0b08a77cedda4e3fb5e95` |
| Pacu-Man (Spanish Bootleg Of Puck Man) | pacuman.zip puckman.zip | roms/pacuman.rom | `3f2808ec9d34481ae17fafca922bfff5bd834eb8b1d2fb54445c2e3f78b66206` |
| Paint Roller (Bootleg Of Crush Roller) | paintrlr.zip crush.zip | roms/paintrlr.rom | `c61881d5fccb4784752b13783a93b8d9290515ba70c40ff2ef791f94474b7c93` |
| Painter (Hack Of Crush Roller) | painter.zip crush.zip | roms/painter.rom | `f9079b210d3b5defa66dc92f14d5d41944f5b8aacd016ebf9e655ca6fbfb0d41` |
| Pengo (Bootleg On Pac-Man Hardware, Set 1) | pengojpm.zip pengo.zip | roms/pengojpm.rom | `41197abe3f036ce39e6ac666c340f3d10d8b6dbd7a62daabb04ce3f8b0b19a4f` |
| Pengo (Bootleg On Pac-Man Hardware, Set 2) | pengopac.zip pengo.zip | roms/pengopac.rom | `629e567da6ef8684cd3ec88768bb8ec1a5b5cf933ac5e80ec6b739f16915cf3e` |
| Pengo (Japan, 315-5007 Type, Rev A) | pengojb.zip pengo.zip | roms/pengojb.rom | `b4087acee9295dbca1e5bbaf0a9bf7873f0630ace944897299d4025a1e7dd378` |
| Pengo (Japan, 315-5010 Type, Rev C) | pengoja.zip pengo.zip | roms/pengoja.rom | `12e7d0da5f4f96cec3d513a7c3a944537ee92d8d5e6ed25d0a33d89367be13f1` |
| Pengo (Japan, Bootleg) | pengojbl.zip pengo.zip | roms/pengojbl.rom | `3037ccee41f0a5aefa065a66dd1aedf12fe20d72bd30976d196f6886c59a011e` |
| Pengo (Japan, Not Encrypted) | pengoj.zip pengo.zip | roms/pengoj.rom | `efc849b1d169f150ed40cc53df1e01dad34f36157f404bfa2bebe9b1d2b41130` |
| Pengo (Marti Colls Bootleg On Pac-Man Hardware, Set 1) | pengomc1.zip pengo.zip | roms/pengomc1.rom | `ce9cff1ec7ec998d8e964b8d497648e57a86aea95e47dd1e725a79ac956cde44` |
| Pengo (Marti Colls Bootleg On Pac-Man Hardware, Set 2) | pengomc2.zip pengo.zip | roms/pengomc2.rom | `41197abe3f036ce39e6ac666c340f3d10d8b6dbd7a62daabb04ce3f8b0b19a4f` |
| Pengo (World, 315-5010 Type, Set 1) | pengoa.zip pengo.zip | roms/pengoa.rom | `dfecdd7bec2fd827f3050be492fb14225d12c4f9a92c27e6a9b82bc119f5176d` |
| Pengo (World, 315-5010 Type, Set 2) | pengob.zip pengo.zip | roms/pengob.rom | `0d772faa8a565ce9d95688dee0fdc21975facca4a8893a83ccbc509f356ed5c3` |
| Pengo (World, 315-5010 Type, Set 3) | pengoc.zip pengo.zip | roms/pengoc.rom | `3da1ca9c696d973a5cd37aadce9fb1cb7c8651b40009861e593f736361e19663` |
| Penta (Bootleg) | penta.zip pengo.zip | roms/penta.rom | `a8bef90882080a1c85d9b319fc4c6a6de4cb893bcd866e18a07b08a0a60595f1` |
| Pinguinos (Spanish Bootleg On Pac-Man Hardware) | pinguinos.zip pengo.zip | roms/pinguinos.rom | `c93a712eee1e5242ba5c48d03a1299395cb77d3e0042640d6c7e9d82198c0a25` |
| Piranha (Hack) | piranhah.zip puckman.zip | roms/piranhah.rom | `5e6bbd6257c0efcf5fc80c997680043d9d44760953e2841d6200930fb7a66a11` |
| Piranha (Older) | piranhao.zip puckman.zip | roms/piranhao.rom | `ab0eb8f5f3938da6703b4a0fcc78cc365e157c2422ce3bd85bfaf5777cc61e11` |
| Ponpoko (Venture Line) | ponpokov.zip ponpoko.zip | roms/ponpokov.rom | `eeb42e832ccfac05da7bb17ed5146f67ccbf44540e9ebebe93fac659cbac2fa7` |
| Puck Man (Alca Bootleg) | puckmana.zip puckman.zip | roms/puckmana.rom | `2e8776c93e6b8a593fa0db30e701e711481fc61f1afc95c2d09646d543596cda` |
| Puck Man (Bootleg, Set 1) | puckmanb.zip puckman.zip | roms/puckmanb.rom | `b91393bf1c88c48ff14a8590cc452d46b7b60472d2b9498872036d20f869d591` |
| Puck Man (Bootleg, Set 2) | puckmanh.zip puckman.zip | roms/puckmanh.rom | `01fc9249db84fc053cea0d1a0f1a26fe5a14f7dded22cd1f05ef392b2e3bd50b` |
| Puck Man (Bootleg, Set 3) | puckmanb3.zip puckman.zip | roms/puckmanb3.rom | `5975eba420dfa6fa6abc2b0906e125d81a8f4083b83ecc54b9ffe099831b6cd5` |
| Puck Man (Japan, Set 2) | puckmod.zip puckman.zip | roms/puckmod.rom | `a83d485d33ba930165ffadc13bd5962a6fbe8d5a96aade57354708f529a51f6d` |
| Puck Man (Spanish, 'Made In Greece' Bootleg) | pacmansp.zip puckman.zip | roms/pacmansp.rom | `f8a900cf274af063e3595cf880a50a707a292a7e17ce74c29acc2ee801b76d58` |
| Puck Man (Speedup Hack) | puckmanf.zip puckman.zip | roms/puckmanf.rom | `49cda08f08ffba802e2b8506f44690c3637b47d299e9e8bb8e7df1af26210ff2` |
| Super Glob (Pac-Man Hardware) | sprglobp.zip suprglob.zip | roms/sprglobp.rom | `9463f9e6ed201917bf968c475de7f2a7941353aabc27aa0cd77f600403f4f53d` |
| Super Glob (Pac-Man Hardware, German Bootleg) | sprglbpg.zip suprglob.zip | roms/sprglbpg.rom | `fa716259697492961de8bb5dd5da30936d15b63090985664214a18e657f26f18` |
| Super Ms. Pac-Man (Turbo Hack, NVC284 - NVC285 Hardware) | mspacmanhnc.zip mspacman.zip | roms/mspacmanhnc.rom | `e20c0f4f016341183f13e81273baf36149a0e07974a45a3ec06ffeb2be7e503f` |
| The Glob (Pac-Man Hardware, Magic Electronics) | theglobme.zip suprglob.zip | roms/theglobme.rom | `a36f146ecb501af4c90599fd25b52d895e9511ca96fd891c6e7aa03d430c9524` |
| The Glob (Pac-Man Hardware, Set 1) | theglobp.zip suprglob.zip | roms/theglobp.rom | `a266c1203f0718e4253f7b65f5e86cbcf5ef7048a761f1bacb93be85cf5d992c` |
| The Glob (Pac-Man Hardware, Set 2) | theglobpa.zip suprglob.zip | roms/theglobpa.rom | `a9dba8fd96a889a138378ce78f4df27c9c4e649dc184f188b8a8d24ba682b6fc` |
| Titan (Hack Of Pac-Man) | titanpac.zip puckman.zip | roms/titanpac.rom | `abb599ba610349d3222e0046bf6b83f5d906cfe4dbacadd9a842a596a2709f96` |
| Van-Van Car (Karateco, Set 1) | vanvank.zip vanvan.zip | roms/vanvank.rom | `4637e8ce594a30324df54bae97bd2a6700a848b96eed2643915a07af0e117acc` |
| Van-Van Car (Karateco, Set 2) | vanvanb.zip vanvan.zip | roms/vanvanb.rom | `fc961a78408070745c0ae94e83b0ce9d7b8dfe45e5d03ab1e9f28c9cb73c2222` |
| Woodpecker (Set 2) | woodpeca.zip woodpeck.zip | roms/woodpeca.rom | `7f34503438cca302fb702cf51941cae0daa86afca18c2413e8bc9776d7f0f75f` |
