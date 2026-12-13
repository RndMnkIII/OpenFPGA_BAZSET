<a name="cabinet"></a>
<div align="center">
<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#taito_l_system"><img src="../docs/assets/arcade/taitol-bazset.webp" alt="Taito L System — Raimais racing craft and mechanical insect" width="800"></a>

# Taito L System

**TAITO &middot; 1988-1993 &middot; ANALOGUE POCKET**

![Core](https://img.shields.io/badge/CORE-1.0.0-8b5cf6?style=for-the-badge) ![Platform](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![Release](https://img.shields.io/badge/POCKET-Download_available-2ea44f?style=for-the-badge)

[![Download](https://img.shields.io/badge/DOWNLOAD-Pocket_Core_1.0.0-238636?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Taito_L_System/Taito_L_System_Pocket.zip)

[![ROM Builder EXE](https://img.shields.io/badge/DOWNLOAD-Windows_ROM_Builder_EXE-238636?style=for-the-badge&logo=windows)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Taito_L_System/BAZSET_Taito_L_System_ROM_Builder.exe)

[![How to install](https://img.shields.io/badge/START_HERE-ROM_Builder_Tutorial-f5bc2b?style=for-the-badge)](../docs/ROM_BUILDER_GUIDE.md)

[Follow BAZSET](https://www.patreon.com/c/bazset) &middot; [FPGA Source](source/) &middot; [All BAZSET Cores](../)

[Controls](#play-controls) &middot; [Setup](#pocket-setup) &middot; [Playing tips](#play-tips) &middot; [Hardware](#arcade-board) &middot; [Gallery](#arcade-gallery)

</div>

---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/#taito_l_system) · [Compatibility](../docs/COMPATIBILITY.md)

**Released · 1.0.0 (P005) · Horizontal and vertical**

Owner-tested; formal timing closure outstanding; Dock/multiplayer not independently verified.

**One-credit challenge**

Play one round of Plotting and one of Puzznic. In each game, call the next match before you move the first block.

## Welcome to Taito L System!

Thirteen arcade game families and 35 individually selectable variants on a single Pocket core. Taito's late-eighties and early-nineties puzzle games, martial arts, wrestling, shooters and maze action come together in Arcade Multi. This is BAZSET's Pocket adaptation of decoryah's Taito L System FPGA implementation; the exact P005 bitstream was owner-tested working on real hardware.

## Supported games

| Game family | Primary MAME set | Original display |
| --- | --- | --- |
| American Horseshoes | horshoes.zip | Vertical |
| Champion Wrestler | champwr.zip | Horizontal |
| Cuby Bop | cubybop.zip | Horizontal |
| Evil Stone | evilston.zip | Vertical |
| Fighting Hawk | fhawk.zip | Vertical |
| Kuri Kinton | kurikint.zip | Horizontal |
| Palamedes | palamed.zip | Horizontal |
| Play Girls | plgirls.zip | Vertical |
| Play Girls 2 | plgirls2.zip | Vertical |
| Plotting / Flipull | plotting.zip | Horizontal |
| Puzznic | puzznic.zip | Horizontal |
| Raimais | raimais.zip | Horizontal |
| Tube-It / Cachat | tubeit.zip | Horizontal |

<details><summary>All 35 variants and exact MAME input ZIP names</summary>

| Variant | Input ZIP(s) | Builder output |
| --- | --- | --- |
| American Horseshoes (US) | horshoes.zip | horshoes.rom |
| Cachat (Japan) | cachat.zip | cachat.rom |
| Champion Wrestler (Japan) | champwrj.zip, champwr.zip | champwrj.rom |
| Champion Wrestler (US) | champwru.zip, champwr.zip | champwru.rom |
| Champion Wrestler (World) | champwr.zip | champwr.rom |
| Cuby Bop (Japan, location test) | cubybop.zip | cubybop.rom |
| Evil Stone | evilston.zip | evilston.rom |
| Fighting Hawk (Japan) | fhawkj.zip, fhawk.zip | fhawkj.rom |
| Fighting Hawk (World) | fhawk.zip | fhawk.rom |
| Flipull (Japan) | flipull.zip, plotting.zip | flipull.rom |
| Kuri Kinton (Japan) | kurikintj.zip, kurikint.zip | kurikintj.rom |
| Kuri Kinton (US) | kurikintu.zip, kurikint.zip | kurikintu.rom |
| Kuri Kinton (US, World Games license) | kurikintw.zip, kurikint.zip | kurikintw.rom |
| Kuri Kinton (World) | kurikint.zip | kurikint.rom |
| Kuri Kinton (World, prototype) | kurikinta.zip, kurikint.zip | kurikinta.rom |
| LA Girl | lagirl.zip, plgirls.zip | lagirl.rom |
| Palamedes (Japan) | palamedj.zip, palamed.zip | palamedj.rom |
| Palamedes (US) | palamed.zip | palamed.rom |
| Play Girls | plgirls.zip | plgirls.rom |
| Play Girls 2 (Europe) | plgirls2.zip | plgirls2.rom |
| Play Girls 2 (Japan) | plgirls2j.zip, plgirls2.zip | plgirls2j.rom |
| Plotting (US) | plottingu.zip, plotting.zip | plottingu.rom |
| Plotting (World set 1) | plotting.zip | plotting.rom |
| Plotting (World set 2, protected) | plottinga.zip, plotting.zip | plottinga.rom |
| Plotting (World set 3, earliest version) | plottingb.zip, plotting.zip | plottingb.rom |
| Puzznic (bootleg, set 1) | puzznicb.zip, puzznic.zip | puzznicb.rom |
| Puzznic (bootleg, set 2) | puzznicba.zip, puzznic.zip | puzznicba.rom |
| Puzznic (Italian bootleg) | puzznici.zip, puzznic.zip | puzznici.rom |
| Puzznic (Japan) | puzznicj.zip, puzznic.zip | puzznicj.rom |
| Puzznic (US) | puzznicu.zip, puzznic.zip | puzznicu.rom |
| Puzznic (World) | puzznic.zip | puzznic.rom |
| Raimais (Japan) | raimaisjo.zip, raimais.zip | raimaisjo.rom |
| Raimais (Japan, rev 1) | raimaisj.zip, raimais.zip | raimaisj.rom |
| Raimais (World, rev 1) | raimais.zip | raimais.rom |
| Tube-It | tubeit.zip, cachat.zip | tubeit.rom |

</details>

[Compatibility dashboard](../docs/COMPATIBILITY.md) &middot; [What's new](../docs/WHATS_NEW.md) &middot; [Report a core issue](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-gallery"></a>
## Screenshots and arcade artwork

[View the colour marquee](../docs/assets/arcade/taitol-bazset.webp) · [Pocket preview](../docs/assets/marquees/taitol.png) · [Original Raimais artwork](https://images.launchbox-app.com/e80497e8-bbf0-4ede-a0ed-82705685c3b0.jpg)

<table><tr><td align="center"><img src="https://raw.githubusercontent.com/decoryah/Arcade-TaitoLSystem_MiSTer/c1c0df31a1a23e53c3c3e947f55851760e21c286/docs/titles/horshoes.png" alt="American Horseshoes MAME title or attract screen" width="240"><br>American Horseshoes</td><td align="center"><img src="https://raw.githubusercontent.com/decoryah/Arcade-TaitoLSystem_MiSTer/c1c0df31a1a23e53c3c3e947f55851760e21c286/docs/titles/champwr.png" alt="Champion Wrestler MAME title or attract screen" width="240"><br>Champion Wrestler</td><td align="center"><img src="https://raw.githubusercontent.com/decoryah/Arcade-TaitoLSystem_MiSTer/c1c0df31a1a23e53c3c3e947f55851760e21c286/docs/titles/cubybop.png" alt="Cuby Bop MAME title or attract screen" width="240"><br>Cuby Bop</td><td align="center"><img src="https://raw.githubusercontent.com/decoryah/Arcade-TaitoLSystem_MiSTer/c1c0df31a1a23e53c3c3e947f55851760e21c286/docs/titles/evilston.png" alt="Evil Stone MAME title or attract screen" width="240"><br>Evil Stone</td></tr><tr><td align="center"><img src="https://raw.githubusercontent.com/decoryah/Arcade-TaitoLSystem_MiSTer/c1c0df31a1a23e53c3c3e947f55851760e21c286/docs/titles/fhawk.png" alt="Fighting Hawk MAME title or attract screen" width="240"><br>Fighting Hawk</td><td align="center"><img src="https://raw.githubusercontent.com/decoryah/Arcade-TaitoLSystem_MiSTer/c1c0df31a1a23e53c3c3e947f55851760e21c286/docs/titles/kurikint.png" alt="Kuri Kinton MAME title or attract screen" width="240"><br>Kuri Kinton</td><td align="center"><img src="https://raw.githubusercontent.com/decoryah/Arcade-TaitoLSystem_MiSTer/c1c0df31a1a23e53c3c3e947f55851760e21c286/docs/titles/palamed.png" alt="Palamedes MAME title or attract screen" width="240"><br>Palamedes</td><td align="center"><img src="https://raw.githubusercontent.com/decoryah/Arcade-TaitoLSystem_MiSTer/c1c0df31a1a23e53c3c3e947f55851760e21c286/docs/titles/plgirls.png" alt="Play Girls MAME title or attract screen" width="240"><br>Play Girls</td></tr><tr><td align="center"><img src="https://raw.githubusercontent.com/decoryah/Arcade-TaitoLSystem_MiSTer/c1c0df31a1a23e53c3c3e947f55851760e21c286/docs/titles/plgirls2.png" alt="Play Girls 2 MAME title or attract screen" width="240"><br>Play Girls 2</td><td align="center"><img src="https://raw.githubusercontent.com/decoryah/Arcade-TaitoLSystem_MiSTer/c1c0df31a1a23e53c3c3e947f55851760e21c286/docs/titles/plotting.png" alt="Plotting / Flipull MAME title or attract screen" width="240"><br>Plotting / Flipull</td><td align="center"><img src="https://raw.githubusercontent.com/decoryah/Arcade-TaitoLSystem_MiSTer/c1c0df31a1a23e53c3c3e947f55851760e21c286/docs/titles/puzznic.png" alt="Puzznic MAME title or attract screen" width="240"><br>Puzznic</td><td align="center"><img src="https://raw.githubusercontent.com/decoryah/Arcade-TaitoLSystem_MiSTer/c1c0df31a1a23e53c3c3e947f55851760e21c286/docs/titles/raimais.png" alt="Raimais MAME title or attract screen" width="240"><br>Raimais</td></tr><tr><td align="center"><img src="https://raw.githubusercontent.com/decoryah/Arcade-TaitoLSystem_MiSTer/c1c0df31a1a23e53c3c3e947f55851760e21c286/docs/titles/tubeit.png" alt="Tube-It MAME title screen" width="240"><br>Tube-It</td></tr></table>

The title and attract screens are references from MAME 0.289, documented by [decoryah's upstream project](https://github.com/decoryah/Arcade-TaitoLSystem_MiSTer), not Pocket captures. Game names and imagery belong to their respective rights holders.

<a name="guide-history"></a>

## Did you know?

- The TC0090LVC combines a Z80 with the video section: two scrolling tile layers, a text layer, sprites, a palette and bitmap mode.
- The board varies between one, two or three Z80s depending on the game.
- Flipull is the Japanese version of Plotting, while Cachat is the Japanese counterpart of Tube-It.
- American Horseshoes uses a trackball on the original cabinet. The Pocket port exposes digital controls; original specialized input fidelity and external controllers are not independently verified.

Source: [upstream implementation and board notes](https://github.com/decoryah/Arcade-TaitoLSystem_MiSTer) and [MAME Taito L driver](https://github.com/mamedev/mame/blob/master/src/mame/taito/taito_l.cpp).

<a name="play-tips"></a>
<a name="guide-tips"></a>

## Playing tips

- **Plotting / Flipull:** Match and clear the blocks with careful shots.
- **Puzznic:** Move blocks into matching groups.
- **Palamedes:** Match dice to clear the screen.
- **Kuri Kinton:** Fight your way through the stages.
- **Fighting Hawk:** Dodge and shoot through enemy waves.
- **Champion Wrestler:** Time your moves in the ring.
- **Raimais:** Navigate the maze and avoid enemies.

<a name="arcade-board"></a>
<a name="guide-board"></a>

## Original arcade hardware

| | Details |
| --- | --- |
| Manufacturer | Taito |
| CPU | 1-3 Z80 CPUs depending on the board |
| Video | TC0090LVC tile, sprite, text and bitmap modes |
| Audio | YM2203 or YM2610, with MSM5205 where used |
| Native Pocket raster | 320 x 224, per-game rotation |

## Game information

| | Details |
| --- | --- |
| Arcade games | 13 game families, 35 selectable variants |
| Arcade years | 1988–1993 |
| Arcade company | Taito |
| Genres | Puzzle, maze, fighting, sports and shooting |
| Pocket port | BAZSET for Analogue Pocket |
| Pocket category | Arcade Multi |
| Release | 1.0.0 (P005) |
| Status | Owner-tested on Pocket. Formal timing closure remains outstanding. |

<a name="play-controls"></a>
<a name="guide-buttons"></a>

## Pocket controls

<img src="../docs/assets/controls-taitol.svg" alt="Taito L System Pocket control mapping" width="850">

| Button | Action |
| --- | --- |
| D-pad | Move / steer |
| A | Action 1 |
| B | Action 2 |
| Select | Coin |
| Start | Start |
| X | Start 2P |
| R | Mappable Pause |

Game-specific controls may vary. Dock and multiplayer are not independently verified.

<a name="pocket-setup"></a>
<a name="guide-install"></a>

## ROM Builder and installation

[Quick start](START_HERE.txt) · [Release checksums](RELEASE_SHA256.json) · [Pocket artwork guide](../docs/ROM_BUILDER_GUIDE.md#pocket-menu-artwork)

**Already installed?** Copy only `Platforms/_images/taitol.bin` from the ZIP to the same location on your SD card to update the menu picture. Your existing ROMs and saves can stay in place.

1. Download and extract the ROM-free ZIP. Copy its Cores, Platforms and Assets folders to the root of your Pocket SD card.
2. Run the included standalone Windows ROM Builder EXE, choose your own compatible MAME 0.289 archive(s), choose the SD root and verify/build.
3. The builder creates the verified ROM at `Assets/taitol/bazset.TaitoLSystem/roms/<set>.rom` (3,803,184 bytes per variant). No ROMs are included.
4. Open Arcade Multi / Taito L System and select the desired game.

[Download the native Windows ROM Builder](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Taito_L_System/BAZSET_Taito_L_System_ROM_Builder.exe) &middot; [Beginner ROM Builder guide](../docs/ROM_BUILDER_GUIDE.md)

<a name="guide-source"></a>

## Developer information

- Owner-reported P005 works perfectly. The exact checked bitstream is retained, without a new Quartus build.
- Thirteen startup simulation families matched the baseline. The native GUI builder was revalidated against all 35 variant checksums; official Library package validator exited 0.
- Formal timing not closed: minimum cold-corner setup slack -0.599 ns, external SDRAM timing coverage incomplete. Hardware approval does not certify timing or all game variants/features.
- [Build instructions](BUILD.md) &middot; [Development notes](DEVELOPMENT.md) &middot; [Release SHA-256 and qualification](RELEASE_SHA256.json) &middot; [Source](source/).

## Credits and licenses

Thanks to [decoryah](https://github.com/decoryah/Arcade-TaitoLSystem_MiSTer), MAME contributors, TV80, Jotego and the module authors. Upstream revision c1c0df31a1a23e53c3c3e947f55851760e21c286; GPLv3 and component notices are preserved. See [NOTICE](NOTICE.md) and [GPL license](COPYING-GPL-3.0.txt).

---

<div align="center">

## Follow BAZSET

[Watch BAZSET Sundays on Patreon](https://www.patreon.com/bazset/posts/bazset-sunday-12-178078227?utm_medium=clipboard_copy&utm_source=copyLink&utm_campaign=postshare_creator&utm_content=join_link) · My FPGA video roundup

<a href="https://discord.gg/epjZXhukK"><img src="../docs/assets/slop-goblin.svg" alt="Join Slop Goblins on Discord" width="54"></a>

Follow my arcade builds on [Patreon](https://www.patreon.com/c/bazset) for Quips and previews, catch new releases on [X](https://x.com/bazset_), or join me in [Slop Goblins](https://discord.gg/epjZXhukK) to talk arcade hardware.

[![Patreon](https://img.shields.io/badge/CHAT%20%26%20QUIPS-Patreon-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/c/bazset) [![Discord](https://img.shields.io/badge/JOIN-Slop_Goblins-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/epjZXhukK) [![X](https://img.shields.io/badge/FOLLOW-%40bazset__-181818?style=for-the-badge&logo=x&logoColor=white)](https://x.com/bazset_)

[Explore the arcade](https://bazset.github.io/OpenFPGA_BAZSET/) · [All cores](../) · [Back to the top](#cabinet)

**Happy Gaming!**

</div>
