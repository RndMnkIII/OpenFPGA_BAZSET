<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#pack_n_bang_bang"><img src="../docs/assets/readme/packbang.jpg" alt="Pack &#x27;n Bang Bang arcade marquee" width="800"></a>

# Pack 'n Bang Bang

**KANEKO • 1994 • ANALOGUE POCKET**

![CORE](https://img.shields.io/badge/CORE-B02%20(v1.0.1)-8b5cf6?style=for-the-badge) ![PLATFORM](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![STATUS](https://img.shields.io/badge/STATUS-Download%20available-2ea44f?style=for-the-badge)

[![Download](https://img.shields.io/badge/DOWNLOAD-Pocket_Core-238636?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Pack_n_Bang_Bang/PackNBangBang_Pocket.zip)

[![How to install](https://img.shields.io/badge/START_HERE-ROM_Builder_Tutorial-f5bc2b?style=for-the-badge)](../docs/ROM_BUILDER_GUIDE.md)

[Game post on Patreon](https://www.patreon.com/bazset/posts/packn-bang-bang-177688956) • [Follow BAZSET](https://www.patreon.com/c/bazset) • [X / Twitter](https://x.com/bazset_) • [All BAZSET Cores](../)

[Controls](#play-controls) &nbsp; · &nbsp; [Setup](#pocket-setup) &nbsp; · &nbsp; [Playing tips](#play-tips) &nbsp; · &nbsp; [Hardware](#arcade-board) &nbsp; · &nbsp; [Gallery](#arcade-gallery)

</div>


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/#pack_n_bang_bang) · [Compatibility](../docs/COMPATIBILITY.md) · [Setup](../docs/ROM_BUILDER_GUIDE.md)

**Released · B02 (1.0.1) · Vertical (original ROT90)**

Original arcade supports 2; Pocket not verified.

**One-credit challenge**

Choose your landing spot before each jump. Can you land in position to throw a bomb without taking another step?

## 🕹️ Welcome to Pack 'n Bang Bang!

A brightly coloured blast from Kaneko's arcade catalogue. Jump across platforms, throw bombs, dodge enemies and keep the explosive action rolling.

| Pocket guide | Action / puzzle · B02 (1.0.1) |
| :--- | :--- |
| Original display | Vertical (original ROT90) |
| Multiplayer | Original arcade supports 2. Pocket not verified |
| ROM input | `packbang.zip` |

[Compatibility dashboard](../docs/COMPATIBILITY.md) · [What’s new](../docs/WHATS_NEW.md) · [Report a core issue](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/packbang"><img src="../docs/assets/references/pack_n_bang_bang/mame/packbang.png" alt="Pack&#x27;n Bang Bang (Retail) — original arcade gameplay screenshot" width="220"></a><br><b>Pack&#x27;n Bang Bang (Retail)</b><br><a href="https://data.spludlow.co.uk/mame/machine/packbang">MAME set: packbang</a></td></tr>
</table>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
## Verified original arcade game and hardware data

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/packbang">packbang</a></td><td>Pack&#x27;n Bang Bang</td><td>1994</td><td>Kaneko</td><td>2</td><td>256×224, rotate 90°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz</td><td>YM2149 SSG @ 1.00 MHz; OKI MSM6295 ADPCM @ 2.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
</tbody></table>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [PackNBangBang_Pocket.zip](PackNBangBang_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 | Controller 2 |
|---|---|---|
| A | Throw Bomb | Throw Bomb |
| B | Jump | Jump |
| Start | Start | Start |
| Select | Coin | Coin |
| L | Pause | Pause |
| R | Service Credit | — |

*Packaged definition: Cores/bazset.PackNBangBang/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

## 🎬 BAZSET gameplay & release post

[![Watch the BAZSET Patreon post](https://img.shields.io/badge/BAZSET-Patreon_gameplay_post-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/bazset/posts/packn-bang-bang-177688956)

View the original BAZSET post for gameplay footage and release information. Patreon may require sign-in to view the media.

<a name="arcade-gallery"></a>

## 📸 Screenshots & arcade history

<details>
<summary>View the original arcade artwork</summary>

<p align="center">
<img src="../docs/assets/references/pack_n_bang_bang/original-pack-n-bang-bang-arcade-flyer-9f426238.webp" alt="Original Pack 'n Bang Bang arcade flyer" width="320">
</p>

</details>

<table>
<tr>
<td align="center" width="50%"><img src="../docs/assets/references/pack_n_bang_bang/original-arcade-title-screen-6b400fc9.webp" alt="Original arcade title screen" width="320"><br><b>Original arcade title screen</b></td>
<td align="center" width="50%"><img src="../docs/assets/references/pack_n_bang_bang/original-pack-n-bang-bang-arcade-flyer-9f426238.webp" alt="Original arcade promotional flyer" width="320"><br><b>Original arcade promotional flyer</b></td>
</tr>
</table>

*Historical game and artwork references, not captures from the BAZSET Pocket core. [View the original promotional flyer at the Arcade Museum](https://www.arcade-museum.com/Videogame/packin-bang-bang). Image sources: [LaunchBox arcade artwork and screenshots](https://gamesdb.launchbox-app.com/games/images/75067-packn-bang-bang), [MAME data / Spludlow](https://data.spludlow.co.uk/mame/machine/packbang) and [Arcade Museum](https://www.arcade-museum.com/Videogame/packin-bang-bang). Game imagery belongs to its respective rights holders.*

<a name="guide-history"></a>

## 💡 Did you know?

- **Bombs away:** The original promotional flyer advertises bomb-throwing and dart-shooting action.
- **Competitive play:** The flyer also promotes two-player combat and changing enemy types.
- **Vertical arcade display:** MAME documents a 90-degree rotation for the original raster game.
- **An arcade rarity:** MAME documents both the parent set and a separate prototype.

*Game history sources: [Arcade Museum](https://www.arcade-museum.com/Videogame/packin-bang-bang) and [MAME data / Spludlow](https://data.spludlow.co.uk/mame/machine/packbang).*

<a name="play-tips"></a>

<a name="guide-tips"></a>

## 🏆 Playing tips

Use jumps to reposition before throwing bombs; the arcade flyer also advertises dart-shooting action.

[Report a bug](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-board"></a>

<a name="guide-board"></a>

## 🛠️ Inside the arcade hardware

- **Main processor:** Motorola 68000
- **Sound hardware:** Dual YM2149 + OKI6295
- **Original display:** Vertical (original ROT90).

[Arcade Museum](https://www.arcade-museum.com/Videogame/packin-bang-bang) · [MAME data / Spludlow](https://data.spludlow.co.uk/mame/machine/packbang) — historical arcade and hardware references. Original arcade features are not a claim of Pocket feature qualification.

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

<a name="play-controls"></a>

<a name="guide-buttons"></a>

## 🎮 Pocket controls

<img src="../docs/assets/controls-pack_n_bang_bang.svg" alt="Illustrated Pack 'n Bang Bang control guide" width="850">

| Button | Action |
| --- | --- |
| D-pad | Move |
| A | Throw bomb |
| B | Jump |
| START | Start |
| SELECT | Coin |
| L | Pause |
| R | Service credit |

<a name="guide-source"></a>

## ⚙️ Developer information & release notes

Kaneko, 1994 | BAZSET Pocket B02 (v1.0.1)

<a name="pocket-setup"></a>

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

[Watch BAZSET Sundays on Patreon](https://www.patreon.com/collection/2550315?view=expanded) · My FPGA video roundup

<a href="https://discord.gg/epjZXhukK"><img src="../docs/assets/slop-goblin.svg" alt="Join Slop Goblins on Discord" width="54"></a>

Follow my arcade builds on [Patreon](https://www.patreon.com/c/bazset) for Quips and previews, catch new releases on [X](https://x.com/bazset_), or join me in [Slop Goblins](https://discord.gg/epjZXhukK) to talk arcade hardware.

[![Patreon](https://img.shields.io/badge/CHAT%20%26%20QUIPS-Patreon-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/c/bazset) [![Discord](https://img.shields.io/badge/JOIN-Slop_Goblins-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/epjZXhukK) [![X](https://img.shields.io/badge/FOLLOW-%40bazset__-181818?style=for-the-badge&logo=x&logoColor=white)](https://x.com/bazset_)

[Explore the arcade](https://bazset.github.io/OpenFPGA_BAZSET/) · [All cores](../) · [Back to the top](#cabinet)

**Happy Gaming!**

</div>
