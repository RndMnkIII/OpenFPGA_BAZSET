<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#cps3"><img src="../docs/assets/readme/cps3.jpg" alt="Capcom CPS III arcade marquee" width="800"></a>

# Capcom CPS III

**CAPCOM • 1996–1999 • ANALOGUE POCKET**

![CORE](https://img.shields.io/badge/CORE-1.0.0-8b5cf6?style=for-the-badge) ![PLATFORM](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![STATUS](https://img.shields.io/badge/STATUS-Released-22863a?style=for-the-badge)

**1.0.0 · P1285 · Released December 23, 2026**

[Installation](#pocket-setup)

[![Download](https://img.shields.io/badge/DOWNLOAD-1.0.0-238636?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/CPS3/CPS3_Pocket.zip)

[Game post on Patreon](https://www.patreon.com/bazset/posts/cps-3-system-177444858) • [Follow BAZSET](https://www.patreon.com/c/bazset) • [X / Twitter](https://x.com/bazset_) • [All BAZSET Cores](../)

[Controls](#play-controls) &nbsp; · &nbsp; [Setup](#pocket-setup) &nbsp; · &nbsp; [Playing tips](#play-tips) &nbsp; · &nbsp; [Hardware](#arcade-board) &nbsp; · &nbsp; [Six games](#arcade-gallery)

</div>


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/#cps3) · [Compatibility](../docs/COMPATIBILITY.md)

**Released · 1.0.0 (P1285) · Horizontal**

## 🕹️ Welcome to Capcom CPS III!

Capcom's final in-house arcade platform is renowned for expressive hand-drawn fighting-game animation. BAZSET's ongoing Pocket adaptation aims to preserve the original hardware's look and feel within the handheld FPGA's constraints.

| Pocket guide | Fighting system · 1.0.0 |
| :--- | :--- |
| Original display | Horizontal |
| Multiplayer | Title-specific |
| ROM input | [MAME 0.289 ZIPs](#pocket-setup) |

[Compatibility dashboard](../docs/COMPATIBILITY.md) · [What’s new](../docs/WHATS_NEW.md) · [Report a core issue](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/jojoba"><img src="../docs/assets/references/cps3/mame/jojoba.png" alt="JoJo&#x27;s Bizarre Adventure (Europe 991015, NO CD) — original arcade gameplay screenshot" width="220"></a><br><b>JoJo&#x27;s Bizarre Adventure (Europe 991015, NO CD)</b><br><a href="https://data.spludlow.co.uk/mame/machine/jojoba">MAME set: jojoba</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/jojon"><img src="../docs/assets/references/cps3/mame/jojon.png" alt="JoJo&#x27;s Venture (Asia 990128, NO CD) — original arcade gameplay screenshot" width="220"></a><br><b>JoJo&#x27;s Venture (Asia 990128, NO CD)</b><br><a href="https://data.spludlow.co.uk/mame/machine/jojon">MAME set: jojon</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/redearthn"><img src="../docs/assets/references/cps3/mame/redearthn.png" alt="Red Earth (Asia 961121, NO CD) — original arcade gameplay screenshot" width="220"></a><br><b>Red Earth (Asia 961121, NO CD)</b><br><a href="https://data.spludlow.co.uk/mame/machine/redearthn">MAME set: redearthn</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/sfiii3n"><img src="../docs/assets/references/cps3/mame/sfiii3n.png" alt="Street Fighter III - 3rd Strike (Japan 990608, NO CD) — original arcade gameplay screenshot" width="220"></a><br><b>Street Fighter III - 3rd Strike (Japan 990608, NO CD)</b><br><a href="https://data.spludlow.co.uk/mame/machine/sfiii3n">MAME set: sfiii3n</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/sfiii2n"><img src="../docs/assets/references/cps3/mame/sfiii2n.png" alt="Street Fighter III 2nd Impact: Giant Attack (Asia 970930, NO CD) — original arcade gameplay screenshot" width="220"></a><br><b>Street Fighter III 2nd Impact: Giant Attack (Asia 970930, NO CD)</b><br><a href="https://data.spludlow.co.uk/mame/machine/sfiii2n">MAME set: sfiii2n</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/sfiiin"><img src="../docs/assets/references/cps3/mame/sfiiin.png" alt="Street Fighter III: New Generation (Asia 970204, NO CD, BIOS set 1) — original arcade gameplay screenshot" width="220"></a><br><b>Street Fighter III: New Generation (Asia 970204, NO CD, BIOS set 1)</b><br><a href="https://data.spludlow.co.uk/mame/machine/sfiiin">MAME set: sfiiin</a></td></tr>
</table>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
## Verified original arcade game and hardware data

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/jojoba">jojoba</a></td><td>JoJo&#x27;s Bizarre Adventure (Europe 991015, NO CD)</td><td>1999</td><td>Capcom</td><td>2</td><td>384×224, rotate 0°, 59.60 Hz</td><td>Hitachi SH-2 (SH7604) @ 25.00 MHz</td><td>CD/DA @ 44.1 kHz; CPS3 Custom Sound @ 14.32 MHz</td><td>joy 8-way, 6 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/jojon">jojon</a></td><td>JoJo&#x27;s Venture (Asia 990128, NO CD)</td><td>1998</td><td>Capcom</td><td>2</td><td>384×224, rotate 0°, 59.60 Hz</td><td>Hitachi SH-2 (SH7604) @ 25.00 MHz</td><td>CD/DA @ 44.1 kHz; CPS3 Custom Sound @ 14.32 MHz</td><td>joy 8-way, 6 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/redearthn">redearthn</a></td><td>Red Earth (Asia 961121, NO CD)</td><td>1996</td><td>Capcom</td><td>2</td><td>384×224, rotate 0°, 59.60 Hz</td><td>Hitachi SH-2 (SH7604) @ 25.00 MHz</td><td>CD/DA @ 44.1 kHz; CPS3 Custom Sound @ 14.32 MHz</td><td>joy 8-way, 6 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/sfiii2n">sfiii2n</a></td><td>Street Fighter III 2nd Impact: Giant Attack (Asia 970930, NO CD)</td><td>1997</td><td>Capcom</td><td>2</td><td>384×224, rotate 0°, 59.60 Hz</td><td>Hitachi SH-2 (SH7604) @ 25.00 MHz</td><td>CD/DA @ 44.1 kHz; CPS3 Custom Sound @ 14.32 MHz</td><td>joy 8-way, 6 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/sfiii3n">sfiii3n</a></td><td>Street Fighter III 3rd Strike: Fight for the Future (Japan 990608, NO CD)</td><td>1999</td><td>Capcom</td><td>2</td><td>384×224, rotate 0°, 59.60 Hz</td><td>Hitachi SH-2 (SH7604) @ 25.00 MHz</td><td>CD/DA @ 44.1 kHz; CPS3 Custom Sound @ 14.32 MHz</td><td>joy 8-way, 6 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/sfiiin">sfiiin</a></td><td>Street Fighter III: New Generation (Asia 970204, NO CD, BIOS set 1)</td><td>1997</td><td>Capcom</td><td>2</td><td>384×224, rotate 0°, 59.60 Hz</td><td>Hitachi SH-2 (SH7604) @ 25.00 MHz</td><td>CD/DA @ 44.1 kHz; CPS3 Custom Sound @ 14.32 MHz</td><td>joy 8-way, 6 button(s)</td></tr>
</tbody></table>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [CPS3_Pocket.zip](CPS3_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 | Controller 2 |
|---|---|---|
| Y | Light Punch | Light Punch |
| X | Medium Punch | Medium Punch |
| R | Heavy Punch | Heavy Punch |
| B | Light Kick | Light Kick |
| A | Medium Kick | Medium Kick |
| L | Heavy Kick | Heavy Kick |
| Start | Start | Start |
| Select | Coin | Coin |

*Packaged definition: Cores/bazset.CPS3/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

## 🎬 BAZSET gameplay & release post

[![Watch the BAZSET Patreon post](https://img.shields.io/badge/BAZSET-Patreon_gameplay_post-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/bazset/posts/cps-3-system-177444858)

View the original BAZSET post for gameplay footage and release information. Patreon may require sign-in to view the media.

<a name="arcade-gallery"></a>

## All six games

<details>
<summary>View the original arcade artwork</summary>

<p align="center">
<img src="../docs/assets/cps3-third-strike-flyer.webp" alt="Original Street Fighter III: 3rd Strike arcade flyer" width="420">
</p>

</details>

The public Pocket Manager and bundled Windows builder support all six games. ROM conversion is verified for every set.

<table>
<tr>
<td align="center" width="50%"><a href="https://gamesdb.launchbox-app.com/games/images/7956-red-earth"><img src="../docs/assets/cps3-games/redearth.png" alt="Red Earth / Warzard arcade gameplay screenshot" width="384"></a><br><b>Red Earth / Warzard (1996)</b><br>Fantasy boss battles and character progression.<br><a href="https://gamesdb.launchbox-app.com/games/images/7956-red-earth">Arcade reference</a></td>
<td align="center" width="50%"><a href="https://gamesdb.launchbox-app.com/games/images/12251-street-fighter-iii-new-generation"><img src="../docs/assets/cps3-games/sfiii.png" alt="Street Fighter III: New Generation arcade gameplay screenshot" width="384"></a><br><b>Street Fighter III: New Generation (1997)</b><br>The first Street Fighter III entry introduced a new cast and parrying.<br><a href="https://gamesdb.launchbox-app.com/games/images/12251-street-fighter-iii-new-generation">Arcade reference</a></td>
</tr>
<tr>
<td align="center" width="50%"><a href="https://gamesdb.launchbox-app.com/games/images/39182-street-fighter-iii-2nd-impact-giant-attack"><img src="../docs/assets/cps3-games/sfiii2.png" alt="Street Fighter III: 2nd Impact - Giant Attack arcade gameplay screenshot" width="384"></a><br><b>Street Fighter III: 2nd Impact - Giant Attack (1997)</b><br>Expanded roster and upgraded combat mechanics.<br><a href="https://gamesdb.launchbox-app.com/games/images/39182-street-fighter-iii-2nd-impact-giant-attack">Arcade reference</a></td>
<td align="center" width="50%"><a href="https://gamesdb.launchbox-app.com/games/images/36950-jojos-venture"><img src="../docs/assets/cps3-games/jojo.png" alt="JoJo&#x27;s Venture arcade gameplay screenshot" width="384"></a><br><b>JoJo&#x27;s Venture (1998)</b><br>Manga-inspired fighting with Stand abilities.<br><a href="https://gamesdb.launchbox-app.com/games/images/36950-jojos-venture">Arcade reference</a></td>
</tr>
<tr>
<td align="center" width="50%"><a href="https://gamesdb.launchbox-app.com/games/images/39183-street-fighter-iii-3rd-strike-fight-for-the-future"><img src="../docs/assets/cps3-games/sfiii3.png" alt="Street Fighter III: 3rd Strike - Fight for the Future arcade gameplay screenshot" width="384"></a><br><b>Street Fighter III: 3rd Strike - Fight for the Future (1999)</b><br>The third Street Fighter III entry, with Chun-Li&#x27;s return.<br><a href="https://gamesdb.launchbox-app.com/games/images/39183-street-fighter-iii-3rd-strike-fight-for-the-future">Arcade reference</a></td>
<td align="center" width="50%"><a href="https://gamesdb.launchbox-app.com/games/images/32138-jojos-bizarre-adventure-heritage-for-the-future"><img src="../docs/assets/cps3-games/jojoba.jpg" alt="JoJo&#x27;s Bizarre Adventure: Heritage for the Future arcade gameplay screenshot" width="384"></a><br><b>JoJo&#x27;s Bizarre Adventure: Heritage for the Future (1999)</b><br>An expanded follow-up with additional characters and mechanics.<br><a href="https://gamesdb.launchbox-app.com/games/images/32138-jojos-bizarre-adventure-heritage-for-the-future">Arcade reference</a></td>
</tr>
</table>

*Authentic original arcade gameplay screenshots from the linked LaunchBox Games Database arcade entries. These are historical reference images, not captures of the BAZSET Pocket port. The 1999 Street Fighter III: 3rd Strike cover flyer was supplied by BAZSET. Game images belong to their respective rights holders.*

<a name="guide-history"></a>

## 💡 Did you know?

- **Only six games:** The original CPS III library consists of six fighting games released between 1996 and 1999.
- **A different medium:** The original board installed games from CD into flash SIMMs.
- **Red Earth came first:** Known as Warzard in Japan, it launched the platform in 1996.
- **A lasting legacy:** Street Fighter III: 3rd Strike remains a celebrated competitive fighter.

*Game history sources: [Arcades World — CPS-3 hardware](https://arcades.world/systems/capcom-cps-3) and [System 16](https://www.system16.com/hardware.php?id=799).*

<a name="play-tips"></a>

<a name="guide-tips"></a>

## 🏆 Playing tips

For the original Street Fighter III games, learn the three strengths of punches and kicks. The six attack buttons are all mapped on Pocket.

[Report a bug](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-board"></a>

<a name="guide-board"></a>

## 🛠️ Inside the arcade hardware

<img src="../docs/assets/references/cps3/street-fighter-iii-new-generation-original-arcad-aaa9d080.webp" alt="Street Fighter III New Generation original arcade PCB" width="380">

*Original arcade circuitry reference: [LaunchBox Games Database](https://gamesdb.launchbox-app.com/games/images/12251-street-fighter-iii-new-generation).*

- **Main processor:** Hitachi SH-2 architecture
- **Sound hardware:** CPS III custom audio
- **Original display:** Horizontal.
- **Original PCB photo gallery:** [System 16 — CPS III board, RAM and cartridge photographs](https://www.system16.com/hardware.php?id=799).

[Arcades World — CPS-3 hardware](https://arcades.world/systems/capcom-cps-3) · [System 16](https://www.system16.com/hardware.php?id=799) — historical arcade and hardware references. Original arcade features are not a claim of Pocket feature qualification.

## 📋 Game information

| | Details |
| --- | --- |
| Arcade developer/publisher | Capcom |
| Original arcade era | 1996–1999 |
| Genre | 2D fighting-game hardware |
| Main processor | Hitachi SH-2 architecture |
| Sound hardware | CPS III custom audio |
| Core platform | Analogue Pocket |
| Pocket port | BAZSET |
| Core version | 1.0.0 (P1285) |
| Status | Released |

<a name="play-controls"></a>

<a name="guide-buttons"></a>

## 🎮 Pocket controls

<img src="../docs/assets/controls-cps3.svg" alt="Illustrated Capcom CPS III control guide" width="850">

| Pocket | Arcade |
| --- | --- |
| Y / X / R | Light, medium, heavy punch |
| B / A / L | Light, medium, heavy kick |
| Start | Start |
| Select | Coin |

<a name="pocket-setup"></a>

<a name="guide-install"></a>

## 📥 Installation / getting started

### Using BAZSET Pocket Manager

1. Open the [public Pocket Manager](https://bazset.github.io/OpenFPGA_BAZSET/pocket-manager/) and refresh the catalogue.
2. Choose **Capcom CPS III** 1.0.0. Select the games you own, your MAME 0.289 ZIP folder and the SD card, then install.
3. On Pocket, open Capcom CPS 3 and pick a game.

> **Updating from the 0.1240.0 preview?** Build 2nd Impact again to get its new graphics data. The manager and the Windows builder both replace the preview file for you. The other five ROMs stay as they are.

### Installing manually

[Download 1.0.0](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/CPS3/CPS3_Pocket.zip). Extract the archive on a Windows PC and copy `Cores`, `Platforms` and `Assets` to the SD root. Run `PC Tools/BAZSET_CPS3_ROM_Builder.exe` on the PC. Select a game, choose **Find in folder**, point to your MAME ZIPs and set the destination to the SD root. Choose **VERIFY & BUILD ROM**. The builder writes to `Assets/cps3/common` and refuses to overwrite different files.

| Game | Accepted archive names |
| --- | --- |
| Street Fighter III - New Generation (Asia 970204, NO CD, BIOS set 1) | `sfiiin.zip`, `sfiii.zip` |
| Red Earth (Asia 961121, NO CD) | `redearthn.zip`, `redearth.zip` |
| JoJo's Venture (Asia 990128, NO CD) | `jojon.zip`, `jojo.zip` |
| Street Fighter III - 2nd Impact (Asia 970930, NO CD) | `sfiii2n.zip`, `sfiii2.zip` |
| JoJo's Bizarre Adventure (Europe 991015, NO CD) | `jojoba.zip` |
| Street Fighter III - 3rd Strike (Japan 990608, NO CD) | `sfiii3n.zip`, `sfiii3.zip` |

Use merged parent archives or supply both parent and clone when needed. Keep your ZIPs intact. No game ROMs or BIOS files are included. [Two offline recipes](mra/README.md) support standard images. The other four games require graphics preprocessing by the manager or Windows builder.

<a name="guide-source"></a>

## Developer information and release notes

[Source and build notes](P1285/README.md) · [Package and converter hashes](P1285_PACKAGE.json) · [ROM Builder guide](../docs/ROM_BUILDER_GUIDE.md)


### Credits and license

Original CPS-3 core: [javi-ivaj — CPS3-FPGA](https://github.com/javi-ivaj/cps3-fpga).

Analogue Pocket adaptation and diagnostics: BAZSET.

JTFRAME and Analogue's openFPGA developer framework are acknowledged separately as upstream framework components, not as the authors of the original CPS-3 core. Upstream notices and licenses are preserved for their respective components.

The included source is covered by the project's [GNU GPL v3 license](LICENSE).

---

<div align="center">

## Follow BAZSET

[Watch BAZSET Sundays on Patreon](https://www.patreon.com/collection/2550315?view=expanded) · My FPGA video roundup

<a href="https://discord.gg/epjZXhukK"><img src="../docs/assets/slop-goblin.svg" alt="Join Slop Goblins on Discord" width="54"></a>

Follow my arcade builds on [Patreon](https://www.patreon.com/c/bazset) for Quips and previews, catch new releases on [X](https://x.com/bazset_), or join me in [Slop Goblins](https://discord.gg/epjZXhukK) to talk arcade hardware.

[![Patreon](https://img.shields.io/badge/CHAT%20%26%20QUIPS-Patreon-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/c/bazset) [![Discord](https://img.shields.io/badge/JOIN-Slop_Goblins-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/epjZXhukK) [![X](https://img.shields.io/badge/FOLLOW-%40bazset__-181818?style=for-the-badge&logo=x&logoColor=white)](https://x.com/bazset_)

[Explore the arcade](https://bazset.github.io/OpenFPGA_BAZSET/) · [All cores](../) · [Back to the top](#cabinet)

**Happy Gaming!**

</div>
