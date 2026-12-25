<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#dragon_gun"><img src="../docs/assets/readme/dragngun.jpg" alt="Dragon Gun arcade marquee" width="800"></a>

# Dragon Gun

**Data East • 1992 • ANALOGUE POCKET**

![PLATFORM](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![STATUS](https://img.shields.io/badge/STATUS-RELEASED-238636?style=for-the-badge)

**Released - 1.0.0 (Q205)** | Owner-tested on Pocket; internal timing closed.

[Download Pocket ZIP](Dragon_Gun_Pocket.zip) | [Windows ROM Builder](BAZSET_Dragon_Gun_ROM_Builder.exe) | [All BAZSET Cores](../)

[Controls](#play-controls) &nbsp; · &nbsp; [Installation](#pocket-setup) &nbsp; · &nbsp; [Playing tips](#play-tips) &nbsp; · &nbsp; [Hardware](#arcade-board) &nbsp; · &nbsp; [Gallery](#arcade-gallery)

</div>


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/) · [Compatibility](../docs/COMPATIBILITY.md)

## Game information

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/#dragon_gun) · [Compatibility](../docs/COMPATIBILITY.md)

**Released - 1.0.0 (Q205) - Owner-tested**

Owner reports Q205 works perfectly on Pocket. Specific regional and external-interface hardware checks were not separately logged.

**What to watch for**

Watch an arcade run and follow the targets at the edges of the screen. Which movement gives away the next attack?

## 🕹️ Welcome to Dragon Gun!

Leave the everyday world behind and step into Data East’s fantasy shooting adventure. Fight strange monsters with the magical Dragon Gun, alone or with a partner in the original arcade.

| Pocket guide | Arcade shooter · Development |
| :--- | :--- |
| Original display | Horizontal |
| Multiplayer | Arcade supports two players; Dock multiplayer not independently verified |
| ROM input | DGR2, 42,795,016 bytes; US and Japan builder parity verified |

[Compatibility dashboard](../docs/COMPATIBILITY.md) · [What’s new](../docs/WHATS_NEW.md) · [Report a core issue](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-gallery"></a>

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/dragngun"><img src="../docs/assets/references/dragon_gun/mame/dragngun.png" alt="Dragon Gun (builder input only) — original arcade gameplay screenshot" width="220"></a><br><b>Dragon Gun (builder input only)</b><br><a href="https://data.spludlow.co.uk/mame/machine/dragngun">MAME set: dragngun</a></td></tr>
</table>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
## Verified original arcade game and hardware data

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/dragngun">dragngun</a></td><td>Dragon Gun (US, LTEST-02 Version 0.00, 1992-12-08)</td><td>1992</td><td>Data East Corporation</td><td>2</td><td>320×240, rotate 0°, 57.80 Hz</td><td>ARM @ 7.00 MHz; Hudson Soft HuC6280 @ 2.69 MHz</td><td>Hudson Soft HuC6280 @ 2.69 MHz; Hudson Soft HuC6280 PSG @ 1.34 MHz; Sanyo LC7535; YM2151 OPM @ 3.58 MHz; OKI MSM6295 ADPCM @ 1.01 MHz; OKI MSM6295 ADPCM @ 2.01 MHz</td><td>lightgun, 2 button(s)</td></tr>
</tbody></table>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [Dragon_Gun_Pocket.zip](Dragon_Gun_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 | Controller 2 |
|---|---|---|
| A | Fire | Fire |
| B | Bomb / Reload | Bomb / Reload |
| L | Pause | Pause |
| R | Service Coin | Service Coin |
| Start | Start | Start |
| Select | Coin | Coin |

*Packaged definition: Cores/bazset.DragonGun/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

## 📸 Original arcade artwork & screenshots

<details>
<summary>View the original arcade artwork</summary>

<p align="center">
<img src="../docs/assets/references/dragon_gun/dragon-gun-original-north-american-promotional-f-d6d88b78.webp" alt="Dragon Gun — Original North American promotional flyer" width="390">
</p>

</details>

<table>
<tr><td align="center" width="50%"><img src="../docs/assets/references/dragon_gun/dragon-gun-original-north-american-promotional-f-d6d88b78.webp" alt="Original North American promotional flyer" width="320"><br><b>Original North American promotional flyer</b></td><td align="center" width="50%"><img src="../docs/assets/references/dragon_gun/arcade-title-screen-74c411ec.webp" alt="Arcade title screen" width="320"><br><b>Arcade title screen</b></td></tr>
<tr><td align="center" width="50%"><img src="../docs/assets/references/dragon_gun/original-arcade-cabinet-reference-de6dceeb.webp" alt="Original arcade cabinet reference" width="320"><br><b>Original arcade cabinet reference</b></td><td align="center" width="50%"><img src="../docs/assets/references/dragon_gun/arcade-marquee-8b64102f.webp" alt="Arcade marquee" width="320"><br><b>Arcade marquee</b></td></tr>
</table>

*Images are original arcade references from the [LaunchBox Games Database](https://gamesdb.launchbox-app.com/games/details/35995-dragon-gun), not BAZSET Pocket captures. Game imagery belongs to its respective rights holders.*

[Explore more arcade imagery](https://gamesdb.launchbox-app.com/games/details/35995-dragon-gun) · [Additional arcade reference](https://gamesdb.launchbox-app.com/games/images/35995-dragon-gun)

<a name="guide-history"></a>

## 💡 Did you know?

- The Museum of the Game dates the original Data East release to 1992.
- The original arcade supports two simultaneous players.
- The Japanese release has different voice acting.
- The Museum of the Game notes shared staff and hardware connections with Locked ’n Loaded.

*Historical references: [Arcade history](https://www.arcade-museum.com/Videogame/dragon-gun) · [Additional reference](https://gamesdb.launchbox-app.com/games/images/35995-dragon-gun).*

<a name="play-tips"></a>

<a name="guide-tips"></a>

## 🏆 Playing tips

Prioritize incoming threats before moving to the larger enemies.

<a name="arcade-board"></a>

<a name="guide-board"></a>

## 🛠️ Inside the arcade hardware

Original horizontal arcade display; Data East gun-game hardware, with an additional sound processor documented by the Museum of the Game.

<a name="play-controls"></a>

<a name="guide-buttons"></a>

## 🎮 Pocket controls

Pocket: D-pad aim; A Fire; B Bomb/Reload; L Pause; R Service Coin; Start; Select Coin. Aim Speed and Arcade Test Mode available. External gun accessories are not independently verified.

## Release and build information

Dragon Gun is released for the BAZSET Analogue Pocket collection. Version 1.0.0 uses the exact Q205 owner-tested bitstream.

| | Details |
| --- | --- |
| Original publisher | Data East |
| Original arcade era | 1992 |
| Genre | Arcade shooter |
| Target platform | Analogue Pocket |
| Status | Released (1.0.0 Q205) |

Q205 closes the four internal timing corners (setup +0.055 ns, hold +0.109 ns); diagnostics removed. The owner reports the Pocket test works perfectly. Specific board-interface and region hardware tests were not separately recorded.

[Build notes](BUILD.md) | [Exact source](source/) | [Timing evidence](evidence/release_timing_gate.json) | [Third-party notices](THIRD_PARTY_NOTICES.txt). No game ROMs are distributed.

<a name="pocket-setup"></a>

<a name="guide-install"></a>

## 📥 Installation

1. Download [Dragon_Gun_Pocket.zip](Dragon_Gun_Pocket.zip) and extract Cores, Platforms, and Assets to your SD card root.
2. Use the [Windows ROM Builder](BAZSET_Dragon_Gun_ROM_Builder.exe) and your own local archives; supply the authenticated DVI lookup from a local archive or separate file.
3. Copy the generated DGR2 ROM(s) to Assets/dragngun/bazset.DragonGun/. See [detailed ROM Builder guide](ROM_BUILDER_GUIDE.md) and [MRA limitation](mra/README.md).
4. Launch Dragon Gun and pick the ROM. No game ROMs included.

<a name="guide-source"></a>

## Credits and references

Original arcade title: Data East. [Museum of the Game — Dragon Gun](https://www.arcade-museum.com/Videogame/dragon-gun) provides historical reference information. FPGA and tool sources, upstream contributor credits and licenses: [third-party notices](THIRD_PARTY_NOTICES.txt). Game names and historical references belong to their respective rights holders.

<div align="center">

## Follow BAZSET

[Watch BAZSET Sundays on Patreon](https://www.patreon.com/collection/2550315?view=expanded) · My FPGA video roundup

<a href="https://discord.gg/epjZXhukK"><img src="../docs/assets/slop-goblin.svg" alt="Join Slop Goblins on Discord" width="54"></a>

Follow my arcade builds on [Patreon](https://www.patreon.com/c/bazset) for Quips and previews, catch new releases on [X](https://x.com/bazset_), or join me in [Slop Goblins](https://discord.gg/epjZXhukK) to talk arcade hardware.

[![Patreon](https://img.shields.io/badge/CHAT%20%26%20QUIPS-Patreon-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/c/bazset) [![Discord](https://img.shields.io/badge/JOIN-Slop_Goblins-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/epjZXhukK) [![X](https://img.shields.io/badge/FOLLOW-%40bazset__-181818?style=for-the-badge&logo=x&logoColor=white)](https://x.com/bazset_)

[Explore the arcade](https://bazset.github.io/OpenFPGA_BAZSET/) · [All cores](../) · [Back to the top](#cabinet)

**Happy Gaming!**

</div>
