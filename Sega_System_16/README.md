<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#sega_system_16"><img src="../docs/assets/arcade/sega_system_16/marquee-color.jpg" alt="Sega System 16 marquee" width="800"></a>

# Sega System 16

**Sega System 16A and 16B · ANALOGUE POCKET · Arcade Multi**

![PLATFORM](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![STATUS](https://img.shields.io/badge/STATUS-RELEASED-16a34a?style=for-the-badge) ![CORE](https://img.shields.io/badge/CORE-1.0.0-555?style=for-the-badge)

[![Download core](https://img.shields.io/badge/DOWNLOAD-CORE_ZIP-238636?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Sega_System_16/SegaSystem16_Pocket.zip) [![ROM Builder EXE](https://img.shields.io/badge/DOWNLOAD-Windows_ROM_Builder-238636?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Sega_System_16/BAZSET_SegaSystem16_ROM_Builder.exe)

[ROM Builder guide](../docs/ROM_BUILDER_GUIDE.md) · [MRA recipes](mra/README.md) · [Source](source/) · [All BAZSET cores](../)

</div>

---

## Welcome

Golden Axe, Altered Beast, Shinobi, Tetris and more of Sega System 16A and 16B in one Arcade Multi core. Owner-tested on Analogue Pocket. 174 selectable sets. Pick another game from the core settings menu with **Arcade Game**. Games start on arcade default settings.

<a name="play-controls"></a>

## Pocket controls

| Pocket | Game action |
|---|---|
| D-pad | Move |
| A / B / X / Y | Buttons 1 / 2 / 3 / 4 |
| Select | Coin |
| Start | Player 1 start |
| L | Player 2 start |
| R | Pause |

<a name="pocket-setup"></a>

## Installation

1. Download the [ROM-free ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Sega_System_16/SegaSystem16_Pocket.zip) and extract it to the root of your Pocket SD card.
2. Run `BAZSET_SegaSystem16_ROM_Builder.exe`, choose a game version and your own MAME ZIP or folder.
3. Choose the SD card root and build. Files go to `Assets/segas16/common/`.
4. Open openFPGA > Arcade Multi > Sega System 16 Multicore.

No game ROMs are included.

## Testing and known limits

Owner-tested; timing passes (+0.366 ns worst setup slack); not every set individually verified; high scores are not saved; no DIP switch menu; Dock and player 2 not verified. See the [verification notes](verification/README.md).

<a name="arcade-board"></a>

## Supported games and ROMs

Split sets also need their parent archive.

| Game | MAME archives | Pocket output |
|---|---|---|
| Golden Axe | goldnaxe.zip | goldnaxe.rom |
| Action Fighter | afighter.zip | afighter.rom |
| Action Fighter (FD1089B 317-Unknown) | afighterc.zip, afighter.zip | afighterc.rom |
| Action Fighter (FD1089B 317-Unknown, Analog Controls) | afighterd.zip, afighter.zip | afighterd.rom |
| Action Fighter (System 16B, FD1089A 317-0018) | afighterh.zip, afighter.zip | afighterh.rom |
| Action Fighter (System 16B, FD1089B 317-Unknown) | afighterg.zip, afighter.zip | afighterg.rom |
| Action Fighter (System 16B, FD1089B 317-Unknown, Analog Controls) | afighterf.zip, afighter.zip | afighterf.rom |
| Action Fighter (System 16B, Unprotected, Analog Controls) | afightere.zip, afighter.zip | afightere.rom |
| Action Fighter (Unprotected) | afightera.zip, afighter.zip | afightera.rom |
| Action Fighter (Unprotected, Analog Controls) | afighterb.zip, afighter.zip | afighterb.rom |
| Alex Kidd- The Lost Stars | alexkidd.zip | alexkidd.rom |
| Alex Kidd- The Lost Stars (Set 1, FD1089A 317-0021) | alexkidd1.zip, alexkidd.zip | alexkidd1.rom |
| Alien Syndrome | aliensyn.zip | aliensyn.rom |
| Alien Syndrome (Set 1, Japan, Old, System 16A, FD1089A 317-0033) | aliensynjo.zip, aliensyn.zip | aliensynjo.rom |
| Alien Syndrome (Set 2, System 16A, FD1089A 317-0033) | aliensyn2.zip, aliensyn.zip | aliensyn2.rom |
| Alien Syndrome (Set 3, System 16B, FD1089A 317-0033) | aliensyn3.zip, aliensyn.zip | aliensyn3.rom |
| Alien Syndrome (Set 5, System 16A, FD1089B 317-0037) | aliensyn5.zip, aliensyn.zip | aliensyn5.rom |
| Alien Syndrome (Set 6, Japan, New, System 16B, FD1089A 317-0033) | aliensynj.zip, aliensyn.zip | aliensynj.rom |
| Alien Syndrome (Set 7, System 16B, MC-8123B 317-00xx) | aliensyn7.zip, aliensyn.zip | aliensyn7.rom |
| Altered Beast | altbeast.zip | altbeast.rom |
| Altered Beast (Set 2) (MC-8123B 317-0066) | altbeast2.zip, altbeast.zip | altbeast2.rom |
| Altered Beast (Set 4) (MC-8123B 317-0066) | altbeast4.zip, altbeast.zip | altbeast4.rom |
| Altered Beast (Set 5) (Bootleg Of FD1094 317-0069 Set) | altbeast5d.zip, altbeast.zip | altbeast5d.rom |
| Altered Beast (Set 5) (FD1094 317-0069) | altbeast5.zip, altbeast.zip | altbeast5.rom |
| Altered Beast (Set 6) (8751 317-0076) | altbeast6.zip, altbeast.zip | altbeast6.rom |
| Atomic Point | atomicp.zip | atomicp.rom |
| Aurail | aurail.zip | aurail.rom |
| Aurail (Set 1, Japan) (Bootleg Of FD1089A 317-0167 Set) | aurailjd.zip, aurail.zip | aurailjd.rom |
| Aurail (Set 1, Japan) (FD1089A 317-0167) | aurailj.zip, aurail.zip | aurailj.rom |
| Aurail (Set 2, World) (Bootleg Of FD1089B 317-0168 Set) | aurail1d.zip, aurail.zip | aurail1d.rom |
| Aurail (Set 2, World) (FD1089B 317-0168) | aurail1.zip, aurail.zip | aurail1.rom |
| Bay Route | bayroute.zip | bayroute.rom |
| Bay Route (Set 1, US) (Unprotected) | bayroute1.zip, bayroute.zip | bayroute1.rom |
| Bay Route (Set 2, Japan) (Bootleg Of FD1094 317-0115 Set) | bayroutejd.zip, bayroute.zip | bayroutejd.rom |
| Bay Route (Set 2, Japan) (FD1094 317-0115) | bayroutej.zip, bayroute.zip | bayroutej.rom |
| Bay Route (Set 3, World) (Bootleg Of FD1094 317-0116 Set) | bayrouted.zip, bayroute.zip | bayrouted.rom |
| Body Slam | bodyslam.zip | bodyslam.rom |
| Bullet | bullet.zip | bullet.rom |
| Bullet (Bootleg Of FD1094 317-0041 Set) | bulletd.zip, bullet.zip | bulletd.rom |
| Center Court (World, 4 Players, Prototype) (MC-8123B) | cencourt.zip, passsht.zip | cencourt.rom |
| Cotton | cotton.zip | cotton.rom |
| Cotton (Set 1, Japan, Rev A) (Bootleg Of FD1094 317-0179a Set) | cottonjad.zip, cotton.zip | cottonjad.rom |
| Cotton (Set 1, Japan, Rev A) (FD1094 317-0179a) | cottonja.zip, cotton.zip | cottonja.rom |
| Cotton (Set 2, Japan, Rev B) (Bootleg Of FD1094 317-0179b Set) | cottonjd.zip, cotton.zip | cottonjd.rom |
| Cotton (Set 2, Japan, Rev B) (FD1094 317-0179b) | cottonj.zip, cotton.zip | cottonj.rom |
| Cotton (Set 3, US) (Bootleg Of FD1094 317-0180 Set) | cottonud.zip, cotton.zip | cottonud.rom |
| Cotton (Set 3, US) (FD1094 317-0180) | cottonu.zip, cotton.zip | cottonu.rom |
| Cotton (Set 4, World) (Bootleg Of FD1094 317-0181a Set) | cottond.zip, cotton.zip | cottond.rom |
| Cyber Police ESWAT | eswat.zip | eswat.rom |
| Cyber Police ESWAT (Set 1, Japan) (Bootleg Of FD1094 317-0131 Set) | eswatj1d.zip, eswat.zip | eswatj1d.rom |
| Cyber Police ESWAT (Set 1, Japan) (FD1094 317-0131) | eswatj1.zip, eswat.zip | eswatj1.rom |
| Cyber Police ESWAT (Set 2, Japan) (Bootleg Of FD1094 317-0128 Set) | eswatjd.zip, eswat.zip | eswatjd.rom |
| Cyber Police ESWAT (Set 2, Japan) (FD1094 317-0128) | eswatj.zip, eswat.zip | eswatj.rom |
| Cyber Police ESWAT (Set 3, US) (Bootleg Of FD1094 317-0129 Set) | eswatud.zip, eswat.zip | eswatud.rom |
| Cyber Police ESWAT (Set 3, US) (FD1094 317-0129) | eswatu.zip, eswat.zip | eswatu.rom |
| Cyber Police ESWAT (Set 4, World) (Bootleg Of FD1094 317-0130 Set) | eswatd.zip, eswat.zip | eswatd.rom |
| Defense (System 16B, FD1089A 317-0028) | defense.zip, sdi.zip | defense.rom |
| Dunk Shot | dunkshot.zip | dunkshot.rom |
| Dunk Shot (FD1089A 317-0022) | dunkshoto.zip, dunkshot.zip | dunkshoto.rom |
| Dunk Shot (Rev A, FD1089A 317-0022) | dunkshota.zip, dunkshot.zip | dunkshota.rom |
| Dynamite Dux | ddux.zip | ddux.rom |
| Dynamite Dux (Set 1, World) (8751 317-0095) | ddux1.zip, ddux.zip | ddux1.rom |
| Dynamite Dux (Set 2, Japan) (Bootleg Of FD1094 317-0094 Set) | dduxjd.zip, ddux.zip | dduxjd.rom |
| Dynamite Dux (Set 2, Japan) (FD1094 317-0094) | dduxj.zip, ddux.zip | dduxj.rom |
| Dynamite Dux (Set 3, World) (Bootleg Of FD1094 317-0096 Set) | dduxd.zip, ddux.zip | dduxd.rom |
| Fantasy Zone | fantzone.zip | fantzone.rom |
| Fantasy Zone (317-5000) | fantzonep.zip, fantzone.zip | fantzonep.rom |
| Fantasy Zone (FD1089B 317-0016) | fantzonee.zip, fantzone.zip | fantzonee.rom |
| Fantasy Zone (Time Attack, Bootleg) | fantzoneta.zip, fantzone.zip | fantzoneta.rom |
| Fantasy Zone (Unprotected) | fantzone1.zip, fantzone.zip | fantzone1.rom |
| Fantasy Zone II - The Tears Of Opa-Opa | fantzn2x.zip | fantzn2x.rom |
| Fantasy Zone II - The Tears Of Opa-Opa (System 16C Version, Prototype) | fantzn2xp.zip, fantzn2x.zip | fantzn2xp.rom |
| Flash Point | fpoint.zip | fpoint.rom |
| Flash Point (Japan, Bootleg Set 1) | fpointbj.zip, fpoint.zip | fpointbj.rom |
| Flash Point (Set 1, Japan) (Bootleg Of FD1094 317-0127A Set) | fpoint1d.zip, fpoint.zip | fpoint1d.rom |
| Flash Point (Set 1, Japan) (FD1094 317-0127A) | fpoint1.zip, fpoint.zip | fpoint1.rom |
| Flash Point (Set 2, Japan) (Bootleg Of FD1094 317-0127A Set) | fpointd.zip, fpoint.zip | fpointd.rom |
| Flash Point (World, Bootleg) | fpointbl.zip, fpoint.zip | fpointbl.rom |
| Golden Axe (Set 1, World) (Bootleg Of FD1094 317-0110 Set) | goldnaxe1d.zip, goldnaxe.zip | goldnaxe1d.rom |
| Golden Axe (Set 1, World) (FD1094 317-0110) | goldnaxe1.zip, goldnaxe.zip | goldnaxe1.rom |
| Golden Axe (Set 2, US) (8751 317-0112) | goldnaxe2.zip, goldnaxe.zip | goldnaxe2.rom |
| Golden Axe (Set 3, World) (Bootleg Of FD1094 317-0120 Set) | goldnaxe3d.zip, goldnaxe.zip | goldnaxe3d.rom |
| Golden Axe (Set 3, World) (FD1094 317-0120) | goldnaxe3.zip, goldnaxe.zip | goldnaxe3.rom |
| Golden Axe (Set 4, Japan) (Bootleg Of FD1094 317-0121 Set) | goldnaxejd.zip, goldnaxe.zip | goldnaxejd.rom |
| Golden Axe (Set 4, Japan) (FD1094 317-0121) | goldnaxej.zip, goldnaxe.zip | goldnaxej.rom |
| Golden Axe (Set 5, US) (Bootleg Of FD1094 317-0122 Set) | goldnaxeud.zip, goldnaxe.zip | goldnaxeud.rom |
| Golden Axe (Set 5, US) (FD1094 317-0122) | goldnaxeu.zip, goldnaxe.zip | goldnaxeu.rom |
| Heavyweight Champ | hwchamp.zip | hwchamp.rom |
| Heavyweight Champ (Japan) (Bootleg Of FD1094 317-0046 Set) | hwchampjd.zip, hwchamp.zip | hwchampjd.rom |
| Heavyweight Champ (Japan) (FD1094 317-0046) | hwchampj.zip, hwchamp.zip | hwchampj.rom |
| Heavyweight Champ (Set 2) | hwchampa.zip, hwchamp.zip | hwchampa.rom |
| Juuouki (Set 1, Japan) (FD1094 317-0065) | altbeastj1.zip, altbeast.zip | altbeastj1.rom |
| Juuouki (Set 3, Japan) (Bootleg Of FD1094 317-0068 Set) | altbeastj3d.zip, altbeast.zip | altbeastj3d.rom |
| Juuouki (Set 3, Japan) (FD1094 317-0068) | altbeastj3.zip, altbeast.zip | altbeastj3.rom |
| Juuouki (Set 7, Japan) (8751 317-0077) | altbeastj.zip, altbeast.zip | altbeastj.rom |
| Lock On | lockonph.zip | lockonph.rom |
| MVP | mvp.zip | mvp.rom |
| MVP (Set 1, Japan) (Bootleg Of FD1094 317-0142 Set) | mvpjd.zip, mvp.zip | mvpjd.rom |
| MVP (Set 1, Japan) (FD1094 317-0142) | mvpj.zip, mvp.zip | mvpj.rom |
| MVP (Set 2, US) (Bootleg Of FD1094 317-0143 Set) | mvpd.zip, mvp.zip | mvpd.rom |
| Major League | mjleague.zip | mjleague.rom |
| Passing Shot | passsht.zip | passsht.rom |
| Passing Shot (Japan, 4 Players) (Bootleg Of FD1094 317-0070 Set) | passshtjd.zip, passsht.zip | passshtjd.rom |
| Passing Shot (Japan, 4 Players) (FD1094 317-0070) | passshtj.zip, passsht.zip | passshtj.rom |
| Passing Shot (Japan, 4 Players, System 16A) (FD1094 317-0071) | passsht16a.zip, passsht.zip | passsht16a.rom |
| Passing Shot (World, 2 Players) (Bootleg Of FD1094 317-0080 Set) | passshtd.zip, passsht.zip | passshtd.rom |
| Passing Shot (World, 4 Players) (Bootleg Of FD1094 317-0074 Set) | passshtad.zip, passsht.zip | passshtad.rom |
| Passing Shot (World, 4 Players) (FD1094 317-0074) | passshta.zip, passsht.zip | passshta.rom |
| Quartet | quartet.zip | quartet.rom |
| Quartet (8751 315-5194) | quarteta.zip, quartet.zip | quarteta.rom |
| Quartet 2 (8751 317-0010) | quartet2.zip, quartet.zip | quartet2.rom |
| Quartet 2 (Unprotected) | quartet2a.zip, quartet.zip | quartet2a.rom |
| Riot City | riotcity.zip | riotcity.rom |
| RyuKyu | ryukyu.zip | ryukyu.rom |
| RyuKyu (Japan) (Bootleg Of FD1094 317-5023 Set) | ryukyud.zip, ryukyu.zip | ryukyud.rom |
| RyuKyu (Japan) (FD1094 317-5023) | ryukyua.zip, ryukyu.zip | ryukyua.rom |
| SDI - Strategic Defense Initiative | sdi.zip | sdi.rom |
| SDI - Strategic Defense Initiative (Bootleg, Original Hardware) | sdibl.zip, sdi.zip | sdibl.rom |
| SDI - Strategic Defense Initiative (Bootleg, Set 1) | sdibl2.zip, sdi.zip | sdibl2.rom |
| SDI - Strategic Defense Initiative (Bootleg, Set 2) | sdibl3.zip, sdi.zip | sdibl3.rom |
| SDI - Strategic Defense Initiative (Bootleg, Set 3) | sdibl4.zip, sdi.zip | sdibl4.rom |
| SDI - Strategic Defense Initiative (Bootleg, Set 4) | sdibl5.zip, sdi.zip | sdibl5.rom |
| SDI - Strategic Defense Initiative (Bootleg, Set 5) | sdibl6.zip, sdi.zip | sdibl6.rom |
| SDI - Strategic Defense Initiative (Japan, Old, System 16A, FD1089B 317-0027) | sdia.zip, sdi.zip | sdia.rom |
| SDI - Strategic Defense Initiative (System 16B, FD1089A 317-0028) | sdib.zip, sdi.zip | sdib.rom |
| Shinobi | shinobi.zip | shinobi.rom |
| Shinobi (Beta Bootleg) | shinoblb.zip, shinobi.zip | shinoblb.rom |
| Shinobi (Set 1, System 16A) (Bootleg Of FD1094 317-0050 Set) | shinobi1d.zip, shinobi.zip | shinobi1d.rom |
| Shinobi (Set 1, System 16A) (FD1094 317-0050) | shinobi1.zip, shinobi.zip | shinobi1.rom |
| Shinobi (Set 2, System 16B) (Bootleg Of FD1094 317-0049 Set) | shinobi2d.zip, shinobi.zip | shinobi2d.rom |
| Shinobi (Set 2, System 16B) (FD1094 317-0049) | shinobi2.zip, shinobi.zip | shinobi2.rom |
| Shinobi (Set 3, System 16B) (MC-8123B 317-0054) | shinobi3.zip, shinobi.zip | shinobi3.rom |
| Shinobi (Set 4, System 16B) (MC-8123B 317-0054) | shinobi4.zip, shinobi.zip | shinobi4.rom |
| Shinobi (Set 5, System 16B) (Unprotected) | shinobi5.zip, shinobi.zip | shinobi5.rom |
| Shinobi (Set 6, System 16B) (Unprotected) | shinobi6.zip, shinobi.zip | shinobi6.rom |
| Shinobi (Star Bootleg, System 16A) | shinobls.zip, shinobi.zip | shinobls.rom |
| Snapper | snapper.zip | snapper.rom |
| Sonic Boom | sonicbom.zip | sonicbom.rom |
| Sonic Boom (Bootleg Of FD1094 317-0053 Set) | sonicbomd.zip, sonicbom.zip | sonicbomd.rom |
| Sukeban Jansi Ryuko | sjryuko.zip | sjryuko.rom |
| Sukeban Jansi Ryuko (Set 1, System 16A, FD1089B 317-5021) | sjryuko1.zip, sjryuko.zip | sjryuko1.rom |
| Tetris | tetris.zip | tetris.rom |
| Tetris (Set 1, Japan, System 16B) (Bootleg Of FD1094 317-0091 Set) | tetris1d.zip, tetris.zip | tetris1d.rom |
| Tetris (Set 1, Japan, System 16B) (FD1094 317-0091) | tetris1.zip, tetris.zip | tetris1.rom |
| Tetris (Set 2, Japan, System 16B) (Bootleg Of FD1094 317-0092 Set) | tetris2d.zip, tetris.zip | tetris2d.rom |
| Tetris (Set 2, Japan, System 16B) (FD1094 317-0092) | tetris2.zip, tetris.zip | tetris2.rom |
| Tetris (Set 3, Japan, System 16A) (Bootleg Of FD1094 317-0093a Set) | tetris3d.zip, tetris.zip | tetris3d.rom |
| Tetris (Set 3, Japan, System 16A) (FD1094 317-0093a) | tetris3.zip, tetris.zip | tetris3.rom |
| Tetris (Set 4, Japan, System 16A) (Bootleg Of FD1094 317-0093 Set) | tetrisd.zip, tetris.zip | tetrisd.rom |
| The Destroyer From Jail | dfjail.zip | dfjail.rom |
| Time Scanner | timescan.zip | timescan.rom |
| Time Scanner (Set 1, System 16A, FD1089B 317-0024) | timescan1.zip, timescan.zip | timescan1.rom |
| Time Scanner (Set 3, Japan, System 16B) (FD1089B 317-0024) | timescan3.zip, timescan.zip | timescan3.rom |
| Toryumon | toryumon.zip | toryumon.rom |
| Tough Turf | tturf.zip | tturf.rom |
| Tough Turf (Set 1, US) (8751 317-0099) | tturfu.zip, tturf.zip | tturfu.rom |
| Waku Waku Ultraman Racing | ultracin.zip | ultracin.rom |
| Wanpaku Fishing | wfishing.zip | wfishing.rom |
| Wonder Boy III - Monster Lair | wb3.zip | wb3.rom |
| Wonder Boy III - Monster Lair (Set 1, Japan, System 16A) (Bootleg Of FD1094 317-0084 Set) | wb31d.zip, wb3.zip | wb31d.rom |
| Wonder Boy III - Monster Lair (Set 1, Japan, System 16A) (FD1094 317-0084) | wb31.zip, wb3.zip | wb31.rom |
| Wonder Boy III - Monster Lair (Set 2, Japan, System 16B) (Bootleg Of FD1094 317-0085 Set) | wb32d.zip, wb3.zip | wb32d.rom |
| Wonder Boy III - Monster Lair (Set 2, Japan, System 16B) (FD1094 317-0085) | wb32.zip, wb3.zip | wb32.rom |
| Wonder Boy III - Monster Lair (Set 3, World, System 16B) (Bootleg Of FD1094 317-0089 Set) | wb33d.zip, wb3.zip | wb33d.rom |
| Wonder Boy III - Monster Lair (Set 3, World, System 16B) (FD1094 317-0089) | wb33.zip, wb3.zip | wb33.rom |
| Wonder Boy III - Monster Lair (Set 4, Japan, System 16B) (Bootleg Of FD1094 317-0087 Set) | wb34d.zip, wb3.zip | wb34d.rom |
| Wonder Boy III - Monster Lair (Set 4, Japan, System 16B) (FD1094 317-0087) | wb34.zip, wb3.zip | wb34.rom |
| Wonder Boy III - Monster Lair (Set 5, Japan, System 16A) (Bootleg Of FD1089A 317-0086 Set) | wb35d.zip, wb3.zip | wb35d.rom |
| Wonder Boy III - Monster Lair (Set 5, Japan, System 16A) (FD1089A 317-0086) | wb35.zip, wb3.zip | wb35.rom |
| Wrestle War | wrestwar.zip | wrestwar.rom |
| Wrestle War (Set 1, Japan) (Bootleg Of FD1094 317-0090 Set) | wrestwar1d.zip, wrestwar.zip | wrestwar1d.rom |
| Wrestle War (Set 1, Japan) (FD1094 317-0090) | wrestwar1.zip, wrestwar.zip | wrestwar1.rom |
| Wrestle War (Set 2, World) (Bootleg Of FD1094 317-0102 Set) | wrestwar2d.zip, wrestwar.zip | wrestwar2d.rom |
| Wrestle War (Set 2, World) (FD1094 317-0102) | wrestwar2.zip, wrestwar.zip | wrestwar2.rom |

## Credits

- Sega System 16 arcade core: **RodimusFVC** ([Arcade-SegaSystem16_MiSTer](https://github.com/RodimusFVC/Arcade-SegaSystem16_MiSTer)). Released on Pocket with permission.
- Analogue Pocket port and Windows ROM Builder: BAZSET.
- Chip cores and their upstream authors: see [NOTICE](NOTICE.txt).

The games and their artwork belong to their respective owners. This project is not affiliated with or endorsed by them.

[Build instructions](BUILD.md) · [Release receipt](RELEASE_RECEIPT.json) · [Compatibility](../docs/COMPATIBILITY.md)

<div align="center">

## Follow BAZSET

Follow my arcade builds on [Patreon](https://www.patreon.com/c/bazset), catch new releases on [X](https://x.com/bazset_), or join me in [Slop Goblins](https://discord.gg/epjZXhukK).

**Happy Gaming!**

</div>
