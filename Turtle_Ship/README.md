<div align="center">

<img src="../docs/assets/bazset-logo-transparent.png" alt="BAZSET" width="220">

<h3>OpenFPGA COLLECTION</h3>

<img src="https://images.launchbox-app.com/69abae97-6e89-4a1a-a41e-4c07edbb8e7e.jpg" alt="Turtle Ship reference artwork" width="520">

# Turtle Ship

**PHILKO • 1988 • ANALOGUE POCKET**

![CORE](https://img.shields.io/badge/CORE-B01-8b5cf6?style=for-the-badge)
![PLATFORM](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge)
![STATUS](https://img.shields.io/badge/STATUS-Download%20available-2ea44f?style=for-the-badge)

[![Download](https://img.shields.io/badge/DOWNLOAD-Pocket_Core-238636?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Turtle_Ship/TurtleShip_Pocket.zip)

[Game post on Patreon](https://www.patreon.com/bazset/posts/turtle-ship-1988-177458428) • [Follow BAZSET](https://www.patreon.com/c/bazset) • [X / Twitter](https://x.com/bazset_) • [All BAZSET Cores](../)

</div>

---

## 🕹️ Welcome to Turtle Ship!

An ancient turtle warship becomes a futuristic flying machine! Blast your way through Philko's colourful horizontal shooter, collecting power-ups and taking on waves of enemy craft.

## 🎬 BAZSET gameplay & release post

[![Watch the BAZSET Patreon post](https://img.shields.io/badge/BAZSET-Patreon_gameplay_post-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/bazset/posts/turtle-ship-1988-177458428)

View the original BAZSET post for gameplay footage and release information. Patreon may require sign-in to view the media.

## 📸 Screenshots & arcade history

<table>
<tr>
<td align="center" width="50%"><img src="https://data.spludlow.co.uk/mame/machine/turtship.png" alt="Arcade gameplay reference" width="320"><br><b>Arcade gameplay reference</b></td>
<td align="center" width="50%"><img src="https://data.spludlow.co.uk/mame/machine/turtshipj.png" alt="Japanese arcade version — gameplay" width="320"><br><b>Japanese arcade version — gameplay</b></td>
</tr>
</table>

*Historical game and artwork references, not captures from the BAZSET Pocket core. [View the original promotional flyer at the Arcade Flyer Archive](https://flyers.arcade-museum.com/arcades/show/1190). Image sources: [MAME data / Spludlow](https://data.spludlow.co.uk/mame/machine/turtship), [Arcade Flyer Archive](https://flyers.arcade-museum.com/arcades/show/1190) and LaunchBox marquee imagery. Game imagery belongs to its respective rights holders.*

## 💡 Did you know?

- **From ancient to futuristic:** The original flyer pitches a mythical warship transformed into a powerful aircraft.
- **Super Thunder:** The flyer highlights a screen-clearing special weapon alongside the ordinary firepower.
- **An unusual arcade connection:** MAME documents the game in its Side Arms hardware driver, with two Z80 processors and YM2203 sound.
- **Around the world:** The BAZSET builder manifest lists North American, Japanese and three Korean sets.

*Game history sources: [Museum of the Game](https://www.arcade-museum.com/tech-center/machine/turtship) and [Arcade Flyer Archive](https://flyers.arcade-museum.com/arcades/show/1190).*

## 📋 Game information

| | Details |
| --- | --- |
| Arcade developer/publisher | Philko |
| Original arcade era | 1988 |
| Genre | Horizontal shoot ’em up |
| Main processor | Dual Z80 |
| Sound hardware | YM2203 |
| Core platform | Analogue Pocket |
| Pocket port | BAZSET |
| Core snapshot | B01 |
| Status | Download available |

## 🎮 Pocket controls

The arcade game uses an eight-way directional control and three action buttons. The checked-in Pocket input definition has no explicit custom button mappings; consult the Pocket's controller settings rather than assuming a fixed mapping.

## 📥 Installation / getting started

1. Extract the [Pocket ZIP](TurtleShip_Pocket.zip) to the SD card root.
2. Run the BAZSET ROM Builder with your own lawful arcade archives.
3. Ensure the generated ROM is in `Assets/turtship/common/` and select the matching variant.

| Variant | Output |
| --- | --- |
| North America | `turtship.rom` |
| Japan | `turtshipj.rom` |
| Korea | `turtshipk.rom` |
| Korea, 88/9 | `turtshipkn.rom` |
| Korea, older | `turtshipko.rom` |

Each manifest output is 967,200 bytes. [ROM Builder source](tools/rom_builder/).

## ⚙️ Developer information & release notes

Sources from the B01 Pocket project lineage. Based on Jotego/JTFRAME and upstream contributors; see LICENSE and NOTICE.txt.

### Build

Open build/TurtleShipPocket.qpf in Intel Quartus Prime with Cyclone V device support
(target 5CEBA4F23C8), or invoke quartus_sh --flow compile from the
project directory using the project base name. No game ROMs are required
for synthesis. A newly built bitstream is not a hardware-tested release.

Pocket configuration metadata is under apf/. ROM preparation source is
under tools/. Original arcade game ROMs must be supplied separately.

Small, non-game build dependencies such as CPU microcode, fonts, and OSD
message tables are retained. No game program, graphics, audio or MCU ROM dumps
are included.

---

<div align="center">

## Follow BAZSET

Keep up with the latest arcade FPGA cores, beta releases, development news and community discussions.

[![Patreon](https://img.shields.io/badge/FOLLOW-Patreon-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/c/bazset)
[![X](https://img.shields.io/badge/FOLLOW-%40bazset__-181818?style=for-the-badge&logo=x&logoColor=white)](https://x.com/bazset_)

**Happy Gaming!**

</div>
