<div align="center">

<img src="../docs/assets/bazset-logo-transparent.png" alt="BAZSET" width="220">

<h3>OpenFPGA COLLECTION</h3>

<img src="https://cdn.capcom-unity.com/2022/02/Screenshot-%E2%80%93-Red-Earth-1024x576.jpg" alt="Capcom CPS III reference artwork" width="520">

# Capcom CPS III

**CAPCOM • 1996–1999 • ANALOGUE POCKET**

![CORE](https://img.shields.io/badge/CORE-P066%20historical%20preview-8b5cf6?style=for-the-badge)
![PLATFORM](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge)
![STATUS](https://img.shields.io/badge/STATUS-Experimental%20WIP-d97706?style=for-the-badge)

[![Download](https://img.shields.io/badge/DOWNLOAD-Experimental_Preview-238636?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/CPS3/CPS3_Pocket.zip)

[Game post on Patreon](https://www.patreon.com/bazset/posts/cps-3-system-177444858) • [Follow BAZSET](https://www.patreon.com/c/bazset) • [X / Twitter](https://x.com/bazset_) • [All BAZSET Cores](../)

</div>

---

## 🕹️ Welcome to Capcom CPS III!

Capcom's final in-house arcade platform is renowned for expressive hand-drawn fighting-game animation. BAZSET's ongoing Pocket adaptation aims to preserve the original hardware's look and feel within the handheld FPGA's constraints.

## 🎬 BAZSET gameplay & release post

[![Watch the BAZSET Patreon post](https://img.shields.io/badge/BAZSET-Patreon_gameplay_post-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/bazset/posts/cps-3-system-177444858)

View the original BAZSET post for gameplay footage and release information. Patreon may require sign-in to view the media.

## 📸 Screenshots & arcade history

<table>
<tr>
<td align="center" width="50%"><img src="https://cdn.capcom-unity.com/2022/02/Screenshot-%E2%80%93-Red-Earth-1024x576.jpg" alt="Red Earth — arcade reference" width="320"><br><b>Red Earth — arcade reference</b></td>
<td align="center" width="50%"><img src="https://data.spludlow.co.uk/mame/machine/sfiii.png" alt="Street Fighter III: New Generation" width="320"><br><b>Street Fighter III: New Generation</b></td>
</tr>
</table>

*Historical game and artwork references, not captures from the BAZSET Pocket core. Image sources: [Capcom Unity](https://www.capcom-unity.com/) and [MAME data / Spludlow](https://data.spludlow.co.uk/mame/machine/sfiii) Street Fighter III reference image. Game imagery belongs to its respective rights holders.*

## 💡 Did you know?

- **Only six games:** The original CPS III library consists of six fighting games released between 1996 and 1999.
- **A different medium:** The original board installed games from CD into flash SIMMs.
- **Red Earth came first:** Known as Warzard in Japan, it launched the platform in 1996.
- **A lasting legacy:** Street Fighter III: 3rd Strike remains a celebrated competitive fighter.

*Game history sources: [Arcades World — CPS-3 hardware](https://arcades.world/systems/capcom-cps-3) and [System 16](https://www.system16.com/hardware.php?id=799).*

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
| Core snapshot | P066 historical preview |
| Status | Experimental WIP |

## 🎮 Pocket controls

Controls and title-specific mappings remain subject to ongoing Pocket development and qualification; the original Street Fighter III arcade games use six attack buttons.

## 📥 Installation / getting started

**Historical experimental preview only.** The P066 download is not the latest development build and is not timing closed. See the development status below before testing.

## ⚙️ Developer information & release notes

**Status: Work in progress — not released**

BAZSET is actively developing an Analogue Pocket openFPGA port based on the original open-source CPS-3 core by [javi-ivaj — CPS3-FPGA](https://github.com/javi-ivaj/cps3-fpga).

### Current development focus

| Game | Development status |
| --- | --- |
| Street Fighter III: New Generation | Boots and is playable in private hardware testing; performance and graphics refinement ongoing. |
| Red Earth / Warzard | Boots and is playable in private hardware testing; remaining graphics and performance issues under investigation. |

Additional CPS III titles are not yet qualified for this Pocket port.

| Other original CPS III games | Release year | Pocket status |
| --- | --- | --- |
| Street Fighter III: 2nd Impact | 1997 | Not qualified |
| JoJo's Venture | 1998 | Not qualified |
| Street Fighter III: 3rd Strike | 1999 | Not qualified |
| JoJo's Bizarre Adventure: Heritage for the Future | 1999 | Not qualified |

### What is available here?

The current development line remains a **source preview**, not a complete buildable core. The [P066 historical source snapshot](P066) is now available, including its original Quartus project, source dependencies, and build instructions. The included [diagnostic recorder RTL](rtl/p373_recorder.sv) is a passive, standalone SystemVerilog module used to investigate rendering deadlines, CPU stalls and memory waits. It does not contain game code, graphics, sound, or ROM data.

The current development priorities are:

- Improve graphics accuracy and gameplay speed.
- Compare handheld and docked hardware behavior using diagnostic reports.
- Validate changes in simulation before hardware testing.
- Publish the complete core when it is ready for release qualification.

### Download the historical preview

[Download P066 Pocket preview ZIP](CPS3_Pocket.zip) ? includes the original P066 bitstream and matching Windows ROM builder. The preview is experimental, not timing closed. Only New Generation and Red Earth have been played in private hardware testing; other titles are unqualified. No game ROMs or private test packages are included. Supply your own lawful game ROMs. The latest development build remains separate.

### Credits and license

Original CPS-3 core: [javi-ivaj — CPS3-FPGA](https://github.com/javi-ivaj/cps3-fpga).

Analogue Pocket adaptation and diagnostics: BAZSET.

JTFRAME and Analogue's openFPGA developer framework are acknowledged separately as upstream framework components, not as the authors of the original CPS-3 core. Upstream notices and licenses will be preserved for their respective components.

The included source preview is covered by the project's [GNU GPL v3 license](LICENSE).

---

<div align="center">

## Follow BAZSET

Keep up with the latest arcade FPGA cores, beta releases, development news and community discussions.

[![Patreon](https://img.shields.io/badge/FOLLOW-Patreon-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/c/bazset)
[![X](https://img.shields.io/badge/FOLLOW-%40bazset__-181818?style=for-the-badge&logo=x&logoColor=white)](https://x.com/bazset_)

**Happy Gaming!**

</div>
