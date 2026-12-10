<div align="center">

<img src="../docs/assets/bazset-logo-transparent.png" alt="BAZSET" width="220">

<h3>OpenFPGA COLLECTION</h3>

<img src="https://images.igdb.com/igdb/image/upload/t_cover_big_2x/co65af.jpg" alt="Blood Warrior reference artwork" width="520">

# Blood Warrior

**KANEKO • 1994 • ANALOGUE POCKET**

![CORE](https://img.shields.io/badge/CORE-R16%20(0.1.0)-8b5cf6?style=for-the-badge)
![PLATFORM](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge)
![STATUS](https://img.shields.io/badge/STATUS-Hardware%20tested-2ea44f?style=for-the-badge)

[![Download](https://img.shields.io/badge/DOWNLOAD-Pocket_Core-238636?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Blood_Warrior/BloodWarrior_Pocket.zip)

[Game post on Patreon](https://www.patreon.com/bazset/posts/blood-warrior-177836765) • [Follow BAZSET](https://www.patreon.com/c/bazset) • [X / Twitter](https://x.com/bazset_) • [All BAZSET Cores](../)

</div>

---

## 🕹️ Welcome to Blood Warrior!

Martial arts warriors face off in this dramatic one-on-one arcade fighter from Kaneko. Time your attacks, mix punches and kicks, and outmanoeuvre your opponent in the game's historical fantasy setting.

## 🎬 BAZSET gameplay & release post

[![Watch the BAZSET Patreon post](https://img.shields.io/badge/BAZSET-Patreon_gameplay_post-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/bazset/posts/blood-warrior-177836765)

View the original BAZSET post for gameplay footage and release information. Patreon may require sign-in to view the media.

## 📸 Screenshots & arcade history

<table>
<tr>
<td align="center" width="50%"><img src="https://3.bp.blogspot.com/--Hs_9QJsXE8/TnIrGMC_0_I/AAAAAAAAJA0/kh0G5WhXIv0/s1600/Blood_Warrior_%2528Arcade%2529_18.png" alt="Arcade match reference" width="320"><br><b>Arcade match reference</b></td>
<td align="center" width="50%"><img src="https://data.spludlow.co.uk/mame/machine/bloodwar.png" alt="Arcade combat — Ninjataro vs. Kappa" width="320"><br><b>Arcade combat — Ninjataro vs. Kappa</b></td>
</tr>
</table>

*Historical game and artwork references, not captures from the BAZSET Pocket core. Image sources: IGDB cover reference, Blogger arcade screenshot and [MAME data / Spludlow](https://data.spludlow.co.uk/mame/machine/bloodwar) arcade screenshot. Game imagery belongs to its respective rights holders.*

## 💡 Did you know?

- **Two names:** The overseas version is Blood Warrior; in Japan it is known as Oo-edo Fight.
- **A different visual style:** The fighters use digitized images of actors rather than conventional hand-drawn sprite art.
- **Shogun Warriors connection:** Arcade History groups Blood Warrior with the earlier 1992 fighting game.
- **Four attack buttons:** Weak and strong versions of punches and kicks give combat its familiar arcade fighting-game layout.

*Game history sources: [Arcade History](https://www.arcade-history.com/game/293) and [Loading Geek arcade reference](https://www.youtube.com/watch?v=Hp600-n86xQ).*

## 📋 Game information

| | Details |
| --- | --- |
| Arcade developer/publisher | Kaneko |
| Original arcade era | 1994 |
| Genre | One-on-one fighting |
| Main processor | Motorola 68000 (Kaneko arcade hardware) |
| Sound hardware | Sample-based arcade sound |
| Core platform | Analogue Pocket |
| Pocket port | BAZSET |
| Core snapshot | R16 (0.1.0) |
| Status | Hardware tested |

## 🎮 Pocket controls

| Button | Action |
| --- | --- |
| D-pad | Move |
| A | Weak punch |
| B | Weak kick |
| X | Strong punch |
| Y | Strong kick |
| L | Pause |
| START | Start |
| SELECT | Coin |

## ⚙️ Developer information & release notes

BAZSET openFPGA core. Public R16 is based on the hardware-tested R14 graphics fix, with the game-derived Toybox descriptor tables removed from FPGA initialization. R16 also shortens the SDRAM arbitration path while preserving its cycle timing. R16 reads descriptors directly from the user's own original MCU ROM. The original ROM layout and checksum are unchanged. R16 passed FPGA timing, package validation, and a successful hands-on Analogue Pocket test by BAZSET.

### Install

Download BloodWarrior_Pocket.zip from this folder. Extract Cores, Platforms and Assets to the root of your Pocket SD card. Run the included standalone Windows BAZSET ROM Builder. Approve the two official MAME reference downloads or select matching local files. Choose your legally obtained bloodwar.zip and SD root; the builder verifies and emits Assets/bloodwar/common/bloodwar.rom. Previously verified R14 assets are byte-identical. No ROMs are included.

### Source

See [BUILD.md](BUILD.md) for FPGA and builder compilation, [NOTICE.txt](NOTICE.txt) for attribution, and [LICENSE](LICENSE) for licensing. MAME reference C++ files are fetched only with the user's consent; the pinned compatible versions are verified locally and not redistributed.

---

<div align="center">

## Follow BAZSET

Keep up with the latest arcade FPGA cores, beta releases, development news and community discussions.

[![Patreon](https://img.shields.io/badge/FOLLOW-Patreon-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/c/bazset)
[![X](https://img.shields.io/badge/FOLLOW-%40bazset__-181818?style=for-the-badge&logo=x&logoColor=white)](https://x.com/bazset_)

**Happy Gaming!**

</div>
