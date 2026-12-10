<div align="center">

<img src="../docs/assets/bazset-logo-transparent.png" alt="BAZSET" width="220">

<h3>OpenFPGA COLLECTION</h3>

<img src="https://images.launchbox-app.com/b4bf3398-7fdc-4495-a755-4aecca20a8f5.jpg" alt="B.Rap Boys reference artwork" width="520">

# B.Rap Boys

**KANEKO • 1992 • ANALOGUE POCKET**

![CORE](https://img.shields.io/badge/CORE-M15%20(0.1.0--m15)-8b5cf6?style=for-the-badge)
![PLATFORM](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge)
![STATUS](https://img.shields.io/badge/STATUS-Full%20release-2ea44f?style=for-the-badge)

[![Download](https://img.shields.io/badge/DOWNLOAD-Pocket_Core-238636?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/B_Rap_Boys/BRapBoys_Pocket.zip)

[Game post on Patreon](https://www.patreon.com/bazset/posts/b-rap-boys-1992-177829797) • [Follow BAZSET](https://www.patreon.com/c/bazset) • [X / Twitter](https://x.com/bazset_) • [All BAZSET Cores](../)

</div>

---

## 🕹️ Welcome to B.Rap Boys!

Turn up the volume and hit the streets. Kaneko's hip-hop-flavoured beat ’em up lets the crew fight their way through urban mayhem on wheels, with rap music and sampled voices.

## 🎬 BAZSET gameplay & release post

[![Watch the BAZSET Patreon post](https://img.shields.io/badge/BAZSET-Patreon_gameplay_post-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/bazset/posts/b-rap-boys-1992-177829797)

View the original BAZSET post for gameplay footage and release information. Patreon may require sign-in to view the media.

## 📸 Screenshots & arcade history

<table>
<tr>
<td align="center" width="50%"><img src="https://hyperspin-fe.com/siteuploads/downloads/screenshots/monthly_06_2015/e2b2c8bfa464ea56838ac1e5f8f0b60f-brapboys.png" alt="Title screen" width="320"><br><b>Title screen</b></td>
<td align="center" width="50%"><img src="https://rh-handhelds-content.nyc3.cdn.digitaloceanspaces.com/2025/07/brapboys-2.png" alt="Street action" width="320"><br><b>Street action</b></td>
</tr>
</table>

*Historical game and artwork references, not captures from the BAZSET Pocket core. Image sources: LaunchBox marquee imagery, HyperSpin and RH Handhelds screenshot references. Game imagery belongs to its respective rights holders.*

## 💡 Did you know?

- **Three ways to roll:** The three heroes ride a skateboard, a bicycle and roller skates.
- **Bring your friends:** The original arcade game supports three simultaneous players.
- **A hip-hop soundtrack:** Sampled speech and rap songs are part of the game's distinctive personality.
- **The DJ Boy connection:** Arcade History lists B.Rap Boys as the follow-up to DJ Boy (1989).

*Game history sources: [Arcade History](https://www.arcade-history.com/game/161/).*

## 📋 Game information

| | Details |
| --- | --- |
| Arcade developer/publisher | Kaneko |
| Original arcade era | 1992 |
| Genre | Scrolling beat ’em up |
| Main processor | Motorola 68000 |
| Sound hardware | Dual OKI6295 |
| Core platform | Analogue Pocket |
| Pocket port | BAZSET |
| Core snapshot | M15 (0.1.0-m15) |
| Status | Full public release |

## ⚙️ Developer information & release notes

Kaneko, 1992 | Analogue Pocket | M15 (0.1.0-m15) full public release

### Download

- [Installable core ZIP with Windows and portable macOS/Python ROM Builder](BRapBoys_Pocket.zip)
- [Build the FPGA from source](BUILD.md)
- [ROM Builder instructions](tools/rom_builder/README.txt)

Extract the Cores, Platforms and Assets folders to the root of your Pocket SD card.
Run the included builder, approve its visible downloads of the pinned official MAME references,
choose your own legally obtained World brapboys.zip, and choose your Pocket SD root.
No MAME installation, separate reference-file download or FPGA compilation is needed by users.
The generated Assets/brapboys/common/brapboys.rom is exactly 16,156,724 bytes. M14 ROMs
are incompatible. Neither game ROMs nor generated CALC3/EEPROM initialization are distributed.
M15 initializes those memories at runtime from the user-generated asset.

The Windows consent workflow and ROM conversion were verified, including Yes/No, pinned SHA-256,
cache reuse and manual fallback. The portable conversion was verified on Windows; native macOS GUI
testing remains outstanding. The exact ZIP passed openFPGA Library validator 0.7.0 (exit 0).
The M15 bitstream is unchanged from the private test. The original M15 qualification record reported static timing slack of -1.204 ns and incomplete full gameplay/hardware qualification. BAZSET has since designated M15 a full public release; this does not assert new static timing closure or change the recorded test results.

### Controls

| Pocket / controller | Action |
| --- | --- |
| D-pad | Move |
| A | Attack |
| B | Jump |
| L | Pause |
| Start | Start |
| Select | Coin |

The same mappings apply for all three players. DIP options: Difficulty, Players, Coin Slots,
Service Mode and Switch Test.

---

<div align="center">

## Follow BAZSET

Keep up with the latest arcade FPGA cores, beta releases, development news and community discussions.

[![Patreon](https://img.shields.io/badge/FOLLOW-Patreon-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/c/bazset)
[![X](https://img.shields.io/badge/FOLLOW-%40bazset__-181818?style=for-the-badge&logo=x&logoColor=white)](https://x.com/bazset_)

**Happy Gaming!**

</div>
