<div align="center">

<img src="../docs/assets/bazset-logo-transparent.png" alt="BAZSET" width="220">

<h3>OpenFPGA COLLECTION</h3>

<img src="https://data.spludlow.co.uk/mame/machine/packbang.png" alt="Pack 'n Bang Bang arcade reference" width="320">

# Pack 'n Bang Bang

**KANEKO • 1994 • ANALOGUE POCKET**

![CORE](https://img.shields.io/badge/CORE-B02%20(v1.0.1)-8b5cf6?style=for-the-badge)
![PLATFORM](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge)
![STATUS](https://img.shields.io/badge/STATUS-Download%20available-2ea44f?style=for-the-badge)

[![Download](https://img.shields.io/badge/DOWNLOAD-Pocket_Core-238636?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Pack_n_Bang_Bang/PackNBangBang_Pocket.zip)

[Game post on Patreon](https://www.patreon.com/bazset/posts/packn-bang-bang-177688956) • [Follow BAZSET](https://www.patreon.com/c/bazset) • [X / Twitter](https://x.com/bazset_) • [All BAZSET Cores](../)

</div>

---

## 🕹️ Welcome to Pack 'n Bang Bang!

A brightly coloured blast from Kaneko's arcade catalogue. Jump across platforms, throw bombs, dodge enemies and keep the explosive action rolling.

## 🎬 BAZSET gameplay & release post

[![Watch the BAZSET Patreon post](https://img.shields.io/badge/BAZSET-Patreon_gameplay_post-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/bazset/posts/packn-bang-bang-177688956)

View the original BAZSET post for gameplay footage and release information. Patreon may require sign-in to view the media.

## 📸 Screenshots & arcade history

<table>
<tr>
<td align="center" width="50%"><img src="https://data.spludlow.co.uk/mame/machine/packbang.png" alt="Arcade game reference" width="320"><br><b>Arcade game reference</b></td>
<td align="center" width="50%"><img src="https://data.spludlow.co.uk/mame/machine/packbangp.png" alt="Prototype arcade gameplay" width="320"><br><b>Prototype arcade gameplay</b></td>
</tr>
</table>

*Historical game and artwork references, not captures from the BAZSET Pocket core. [View the original promotional flyer at the Arcade Museum](https://www.arcade-museum.com/Videogame/packin-bang-bang). Image sources: [MAME data / Spludlow](https://data.spludlow.co.uk/mame/machine/packbang) and [Arcade Museum](https://www.arcade-museum.com/Videogame/packin-bang-bang). Game imagery belongs to its respective rights holders.*

## 💡 Did you know?

- **Bombs away:** The original promotional flyer advertises bomb-throwing and dart-shooting action.
- **Competitive play:** The flyer also promotes two-player combat and changing enemy types.
- **Vertical arcade display:** MAME documents a 90-degree rotation for the original raster game.
- **An arcade rarity:** MAME documents both the parent set and a separate prototype.

*Game history sources: [Arcade Museum](https://www.arcade-museum.com/Videogame/packin-bang-bang) and [MAME data / Spludlow](https://data.spludlow.co.uk/mame/machine/packbang).*

## 📋 Game information

| | Details |
| --- | --- |
| Arcade developer/publisher | Kaneko |
| Original arcade era | 1994 |
| Genre | Action / puzzle platformer |
| Main processor | Motorola 68000 |
| Sound hardware | Dual YM2149 + OKI6295 |
| Core platform | Analogue Pocket |
| Pocket port | BAZSET |
| Core snapshot | B02 (v1.0.1) |
| Status | Download available |

## 🎮 Pocket controls

| Button | Action |
| --- | --- |
| D-pad | Move |
| A | Throw bomb |
| B | Jump |
| START | Start |
| SELECT | Coin |
| L | Pause |
| R | Service credit |

## ⚙️ Developer information & release notes

Kaneko, 1994 | BAZSET Pocket B02 (v1.0.1)

### Download and install

[Download the compiled Pocket core](PackNBangBang_Pocket.zip). Extract the archive directly to your SD card root, preserving Cores, Platforms and Assets. The included BAZSET Windows ROM Builder creates and verifies Assets/packbang/common/packbang.rom from your own packbang.zip MAME set. No game ROMs are included. Keep your existing ROM if you already have the verified 6,422,528-byte image.

A: Throw Bomb; B: Jump; D-pad: Move; Start: Start; Select: Coin; L: Pause; R: Service Credit.

### Build from source

Open source/ap_core.qpf in Intel Quartus Prime Lite 17.0.2 (Cyclone V device support, target 5CEBA4F23C8), or run tools/build.ps1 on Windows with Quartus installed. This performs sequential synthesis, fitting, timing analysis, assembly and compressed RBF creation. No game ROMs are required for synthesis.

The source lock records the exact B02 build inputs, except the metadata-only cartridge-adapter normalization required by openFPGA Library. The downloadable bitstream is byte-for-byte the owner-approved B02 test bitstream. A newly synthesized bitstream is not independently hardware tested.

The ROM Builder source, manifest and artwork are in tools/rom_builder; tools/build_rom_builder.ps1 rebuilds the executable with Windows .NET Framework 4.x. Run tools/package_pocket.py with the compressed RBF, builder executable and output ZIP paths as arguments to create the ROM-free SD installation ZIP.

The B02 memory controller registers SRAM strobes, checks writes by readback, and retries transient failures. The corrected single throw button and required branding are retained.

See [LICENSE](LICENSE) and [NOTICE](NOTICE.txt). The included HDL microcode tables are CPU implementation dependencies, not game data. No arcade ROM dumps are included.

---

<div align="center">

## Follow BAZSET

Keep up with the latest arcade FPGA cores, beta releases, development news and community discussions.

[![Patreon](https://img.shields.io/badge/FOLLOW-Patreon-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/c/bazset)
[![X](https://img.shields.io/badge/FOLLOW-%40bazset__-181818?style=for-the-badge&logo=x&logoColor=white)](https://x.com/bazset_)

**Happy Gaming!**

</div>
