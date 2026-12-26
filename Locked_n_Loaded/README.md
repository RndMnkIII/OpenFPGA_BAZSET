<a name="cabinet"></a>
<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#locked_n_loaded"><img src="../docs/assets/readme/lockednloaded.png" alt="Locked 'n Loaded approved cropped marquee" width="800"></a>

# Locked 'n Loaded

**Data East • 1994 • ANALOGUE POCKET**

![PLATFORM](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![STATUS](https://img.shields.io/badge/STATUS-RELEASED-238636?style=for-the-badge)

**Released - 1.0.0 (L002)** | Owner accepted for release; internal timing closed.

[Download Pocket ZIP](Locked_n_Loaded_Pocket.zip) | [Windows ROM Builder](BAZSET_Locked_n_Loaded_ROM_Builder.exe) | [ROM Builder Guide](ROM_BUILDER_GUIDE.md)

[All BAZSET Cores](../) &nbsp; • &nbsp; [Controls](#play-controls) &nbsp; • &nbsp; [Installation](#pocket-setup) &nbsp; • &nbsp; [Arcade history](#arcade-board) &nbsp; • &nbsp; [Artwork references](#arcade-gallery)

</div>

---

**ROM generation:** [MRA reference and compatibility notes](mra/README.md).

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/) · [Compatibility](../docs/COMPATIBILITY.md)

## Welcome to Locked 'n Loaded!

This BAZSET core brings Data East's 1994 arcade action game to the Analogue Pocket. The exact Pocket button assignments are transcribed from the shipped core package below.

## Game information

Locked 'n Loaded is a 1994 Data East light-gun arcade game. It offers cooperative, target-practice and competitive shooting challenges for one or two players. The US version shares the Dragon Gun hardware lineage, making it a natural follow-up to the existing [Dragon Gun Pocket core](../Dragon_Gun/).

| Pocket guide | Release 1.0.0 |
| :--- | :--- |
| Original display | Horizontal |
| ROM profile | US set, MAME short name `lockloadu` |
| Players | Original arcade supports one or two players; two-player Pocket/Dock testing not independently recorded |
| Release status | Owner accepted L002 for release; four internal timing corners pass |

## Release notes

L002 preserves the working Dragon Gun-related Pocket FPGA implementation and includes:

- Independent player reticles, shown for active players only.
- White shot flash, with an optional menu toggle.
- Normal coin/start flow instead of default free play.
- All four internal timing corners pass: worst setup +0.209 ns, worst hold +0.036 ns, zero failing endpoints.

Owner accepted L002 for release; four internal timing corners pass. Detailed two-player, Dock and external-interface checks not independently logged. Internal timing signoff does not establish physical-board or Dock qualification. The published bitstream is the exact gated L002 bitstream, unchanged for this release; the Pocket display name is simplified.

<a name="play-controls"></a>

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/lockloadu"><img src="../docs/assets/references/locked_n_loaded/mame/lockloadu.png" alt="Locked &#x27;n Loaded (builder input only) — original arcade gameplay screenshot" width="220"></a><br><b>Locked &#x27;n Loaded (builder input only)</b><br><a href="https://data.spludlow.co.uk/mame/machine/lockloadu">MAME set: lockloadu</a></td></tr>
</table>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
<a name="guide-board"></a>

## Verified original arcade game and hardware data

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/lockloadu">lockloadu</a></td><td>Locked &#x27;n Loaded (US Master-0 Version 0.0, 1994-11-09, Dragon Gun conversion)</td><td>1994</td><td>Data East Corporation</td><td>2</td><td>320×240, rotate 0°, 57.80 Hz</td><td>ARM @ 7.00 MHz; Hudson Soft HuC6280 @ 2.69 MHz</td><td>Hudson Soft HuC6280 @ 2.69 MHz; Hudson Soft HuC6280 PSG @ 1.34 MHz; Sanyo LC7535; YM2151 OPM @ 3.58 MHz; OKI MSM6295 ADPCM @ 1.01 MHz; OKI MSM6295 ADPCM @ 2.01 MHz</td><td>lightgun, 2 button(s)</td></tr>
</tbody></table>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [Locked_n_Loaded_Pocket.zip](Locked_n_Loaded_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 | Controller 2 |
|---|---|---|
| A | Fire | Fire |
| B | Reload | Reload |
| L | Pause | Pause |
| R | Service Coin | Service Coin |
| Start | Start | Start |
| Select | Coin | Coin |

*Packaged definition: Cores/bazset.LockedNLoaded/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

<a name="guide-history"></a>

## Did you know?

- MAME lists the machine as **Locked 'n Loaded (US Master-0 Version 0.0, 1994-11-09, Dragon Gun conversion)** (1994), manufacturer field **Data East Corporation**.
- The original MAME record lists **2** player(s), with display **320×240, rotate 0°, 57.80 Hz** and controls **lightgun, 2 button(s)**.
- The recorded hardware includes CPU **ARM @ 7.00 MHz; Hudson Soft HuC6280 @ 2.69 MHz** and audio **Hudson Soft HuC6280 @ 2.69 MHz; Hudson Soft HuC6280 PSG @ 1.34 MHz; Sanyo LC7535; YM2151 OPM @ 3.58 MHz; OKI MSM6295 ADPCM @ 1.01 MHz; OKI MSM6295 ADPCM @ 2.01 MHz**.

*Source: the linked MAME machine records in the [set-by-set metadata audit](../docs/MAME_METADATA_AUDIT.tsv).*


<a name="guide-tips"></a>

## Playing tips

- Pocket button reference: A = Fire; B = Reload; L = Pause; R = Service Coin; Start = Start; Select = Coin. The full shipped mapping, including other controllers, is in the table above.
- Check the matching MAME row for the selected game before playing: original joystick types and button counts vary between sets.
- For multiplayer titles, check the Controller 2 and later columns in the Pocket mapping table; not every game uses every controller slot.

*Pocket assignments are taken from the input.json inside the shipped ZIP; original cabinet controls come from the linked MAME records.*


<a name="guide-buttons"></a>

## Pocket controls

| Control | Function |
| :--- | :--- |
| D-pad | Aim |
| A | Fire |
| B | Reload |
| Start | Start |
| Select | Coin |
| L | Pause |
| R | Service coin |

Menu options: Aim speed (1–10, Normal 5), Arcade Test Mode, and Shot flash (On/Off). Two-player Pocket/Dock operation has not been independently verified. No physical light-gun accessory compatibility is promised.

<a name="pocket-setup"></a>

<a name="guide-install"></a>

## Pocket setup and installation

1. Download the [ROM-free Pocket ZIP](Locked_n_Loaded_Pocket.zip) and extract its Cores, Assets and Platforms folders to the SD-card root. Keep the Windows builder on your PC.
2. Open the [Windows ROM Builder](BAZSET_Locked_n_Loaded_ROM_Builder.exe). Choose the folder containing your own `lockloadu.zip` and/or merged parent `lockload.zip`, an output folder, confirm authorization to use those inputs and select Build verified ROM.
3. Copy the generated file to `Assets/lockloadu/bazset.LockedNLoaded/LNL1_Locked_n_Loaded_US_Conversion.rom`. This internal filename is intentionally unchanged for existing installations. The builder verifies the exact LNL1 output (22,872,080 bytes).
4. Launch Locked 'n Loaded from the Arcade menu and select your generated ROM. Use Select to coin up and Start to play.

Only the supported US `lockloadu` set is qualified for the builder; World and Japanese sets are not supported. The native builder performs custom LNL1 preprocessing; the MRA describes raw reference interleaving only and is not a direct-launch recipe. No game ROMs are distributed.

[Full ROM Builder Guide](ROM_BUILDER_GUIDE.md) · [Beginner ROM Builder tutorial](../docs/ROM_BUILDER_GUIDE.md) · [MRA notes](mra/README.md) · [Compatibility dashboard](../docs/COMPATIBILITY.md) · [What's new](../docs/WHATS_NEW.md) · [Report a core bug](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-board"></a>

## Arcade history and hardware

- Data East released the game in 1994.
- The US revision is identified as a conversion for Dragon Gun hardware in the MAME machine database.
- The game offers team, firing-range and competitive modes.
- The Pocket development is based on the existing BAZSET Dragon Gun and Locked 'n Loaded hardware-core work.

**Playing tip:** Take advantage of the firing-range mode to get comfortable with aiming and reload timing before trying competitive play.

References: [Data East / G-MODE official title page](https://www.dataeastgames.com/title_lockednloaded/) • [MAME US machine reference](https://arcade.vastheman.com/minimaws/machine/lockloadu) • [MobyGames](https://www.mobygames.com/game/149091/locked-n-loaded/)

<a name="arcade-gallery"></a>

## Artwork references

The image above uses the owner-supplied and approved cropped title artwork. It is not independently authenticated as an original cabinet scan. View the original archival arcade references: [North American flyer](https://flyers.arcade-museum.com/videogames/show/4578) • [European flyer](https://flyers.arcade-museum.com/videogames/show/2691). The approved [521 × 165 grayscale marquee](../docs/assets/marquees/lockloadu.png) ships in the Pocket package.

<a name="guide-source"></a>

## Credits

Original arcade game: Data East. FPGA development and Pocket port: BAZSET. See the [Dragon Gun project](../Dragon_Gun/) for the related hardware-core lineage. See the [build guide](BUILD.md) and [component credits and licenses](THIRD_PARTY_NOTICES.txt) for the corresponding source and preserved donor notices.

[BAZSET arcade website](https://bazset.github.io/OpenFPGA_BAZSET/) • [BAZSET on GitHub](https://github.com/bazset)

## Follow BAZSET

- [Patreon](https://www.patreon.com/c/bazset) ? interaction, Quips and upcoming previews.
- [Slop Goblins Discord](https://discord.gg/epjZXhukK) ? community chat.
- [X](https://x.com/bazset_).

**Happy Gaming!**
