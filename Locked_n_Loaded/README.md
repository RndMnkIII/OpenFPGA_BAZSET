<a name="cabinet"></a>
<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#locked_n_loaded"><img src="../docs/assets/readme/lockednloaded.png" alt="Locked 'n Loaded approved cropped marquee" width="800"></a>

# Locked 'n Loaded

**Data East • 1994 • ANALOGUE POCKET**

![PLATFORM](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![STATUS](https://img.shields.io/badge/STATUS-IN%20DEVELOPMENT-d97706?style=for-the-badge)

**In development — private Pocket testing underway. No public download.**

[All BAZSET Cores](../) &nbsp; • &nbsp; [Controls](#play-controls) &nbsp; • &nbsp; [Availability](#pocket-setup) &nbsp; • &nbsp; [Arcade history](#arcade-board) &nbsp; • &nbsp; [Artwork references](#arcade-gallery)

</div>

---

## Game information

Locked 'n Loaded is a 1994 Data East light-gun arcade game. It offers cooperative, target-practice and competitive shooting challenges for one or two players. The US version shares the Dragon Gun hardware lineage, making it a natural follow-up to the existing [Dragon Gun Pocket core](../Dragon_Gun/).

| Pocket guide | Current target |
| :--- | :--- |
| Original display | Horizontal |
| ROM profile | US conversion, MAME short name `lockloadu` |
| Players | One or two; second-player physical verification pending |
| Development status | First private candidate booted on Pocket; revised candidate pending qualification |

## Development progress

The first private candidate (L001) boots and renders attract/gameplay successfully in owner testing. The latest candidate (L002) is intended to improve the presentation and controls without disturbing the known working rendering baseline.

- Independent player reticles, shown for active players only.
- White shot flash instead of the grid-like flash, with an optional menu toggle.
- Normal coin/start flow instead of default free play.
- Timing and physical-device regression qualification remain pending.

These are development targets, not claims of a fully qualified release. No public FPGA bitstream, source preview, ROM Builder or game ROMs are distributed on this page.

<a name="play-controls"></a>

## Pocket controls (planned mapping)

| Control | Function |
| :--- | :--- |
| D-pad | Aim |
| A | Fire |
| B | Reload |
| Start | Start |
| Select | Coin |
| L | Pause |
| R | Service coin |

The revised menu includes aim speed, arcade test mode and shot-flash settings. Local two-player operation and menu behavior still require Pocket/Dock verification. No physical light-gun accessory compatibility is promised.

<a name="pocket-setup"></a>

## Pocket setup and availability

There is no public installable package yet. The initial release target is the US conversion. The development ROM builder reads the required US files from a legally owned `lockloadu.zip` and/or merged parent `lockload.zip` and constructs the Pocket-specific data layout. World and Japanese sets are not currently supported. A Windows GUI builder and accurate MRA compatibility notes will accompany the qualified release where applicable; a standard MiSTer MRA is not assumed to produce the same packed Pocket data.

[Compatibility dashboard](../docs/COMPATIBILITY.md) • [What's new](../docs/WHATS_NEW.md)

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

The image above uses the owner-supplied and approved cropped title artwork. It is not independently authenticated as an original cabinet scan. View the original archival arcade references: [North American flyer](https://flyers.arcade-museum.com/videogames/show/4578) • [European flyer](https://flyers.arcade-museum.com/videogames/show/2691). The matching grayscale 521 × 165 version is prepared for the final Pocket package.

## Credits

Original arcade game: Data East. FPGA development and Pocket port: BAZSET. See the [Dragon Gun project](../Dragon_Gun/) for the related hardware-core lineage. Complete component licensing and attribution will accompany the source release.

[BAZSET arcade website](https://bazset.github.io/OpenFPGA_BAZSET/) • [BAZSET on GitHub](https://github.com/bazset)

**Happy Gaming!**
