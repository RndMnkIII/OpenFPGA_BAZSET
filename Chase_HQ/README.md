<a name="cabinet"></a>

<div align="center">
<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#chase_hq"><img src="../docs/assets/references/chase_hq/chase-h-q-original-arcade-marquee-48ba07dd.webp" alt="Chase H.Q. original arcade marquee" width="800"></a>

# Chase H.Q.

**Taito &middot; 1988 &middot; ANALOGUE POCKET**

![PLATFORM](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![STATUS](https://img.shields.io/badge/STATUS-IN%20DEVELOPMENT-d97706?style=for-the-badge)

**In development** - No installable public Pocket release yet.

[All BAZSET cores](../) &middot; [Controls](#play-controls) &middot; [Availability](#pocket-setup) &middot; [Playing tips](#play-tips) &middot; [Hardware](#arcade-board) &middot; [Gallery](#arcade-gallery)

</div>


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

---

## Game information

Take the wheel of an undercover police car and chase suspects across winding, traffic-filled roads. Catch up before the clock expires, then stop the fugitive by making contact with their vehicle. Manage your gears, speed and limited turbo boosts as the pursuit heats up.

| Pocket guide | Arcade racing - Development |
| :--- | :--- |
| Original display | Horizontal, 320 x 240 |
| Original arcade players | One |
| Initial target ROM archive | `chasehq.zip` (World) |
| Pocket hardware status | Not qualified |
| ROM Builder | Planned Windows GUI; not released |
| Public package | None |

[Compatibility dashboard](../docs/COMPATIBILITY.md) &middot; [What's new](../docs/WHATS_NEW.md) &middot; [Arcade website](https://bazset.github.io/OpenFPGA_BAZSET/#chase_hq)

<a name="arcade-gallery"></a>

## Original arcade artwork & screenshots

<table>
<tr><td align="center" width="50%"><img src="../docs/assets/references/chase_hq/original-north-american-flyer-026e05ac.webp" alt="Original North American flyer" width="320"><br><b>Original arcade flyer</b></td><td align="center" width="50%"><img src="../docs/assets/references/chase_hq/arcade-gameplay-f87fca38.webp" alt="Arcade gameplay" width="320"><br><b>Original arcade gameplay</b></td></tr>
<tr><td align="center"><img src="../docs/assets/references/chase_hq/original-title-screen-10ae7e4e.webp" alt="Original title screen" width="320"><br><b>Original title screen</b></td><td align="center"><img src="../docs/assets/references/chase_hq/original-taito-board-bec5ba19.webp" alt="Original Taito board" width="320"><br><b>Original arcade circuit board</b></td></tr>
</table>

*Historical arcade references from the [LaunchBox Games Database](https://gamesdb.launchbox-app.com/games/images/23042-chase-hq), not captures from the Pocket core. Original imagery belongs to its respective rights holders.*

## Did you know?

- Taito introduced Chase H.Q. in 1988 as part of the Taito Z hardware family.
- The objective is pursuit and apprehension rather than finishing ahead of rival racers.
- The arcade cabinet controls include a steering wheel, pedals, gear shift and turbo.
- Taito followed the game with Special Criminal Investigation in 1989.

<a name="play-tips"></a>

## Playing tips

Avoid unnecessary collisions, pay attention to the route and save turbo boosts for where you can use the extra speed. Once the suspect is in range, focus on controlled contact rather than maximum speed.

<a name="arcade-board"></a>

## Inside the arcade hardware

| Device | Original arcade |
| --- | --- |
| Main CPUs | Two Motorola MC68000 processors, 12 MHz each |
| Audio CPU | Zilog Z80, 4 MHz |
| Audio generator | Yamaha YM2610, 8 MHz |
| Graphics | Taito Z road, tile and sprite hardware |
| Raster | 320 x 240, approximately 60 Hz |

Original hardware references: [Museum of the Game](https://www.arcade-museum.com/tech-center/machine/chasehq) and [System 16](https://www.system16.com/hardware.php?id=657).

<a name="play-controls"></a>

## Pocket controls

Steering, acceleration, braking, gear shift, turbo, coin and start are planned for handheld play. Final button mapping, analog behavior, Dock and accessory support remain subject to qualification.

## Development Lab

The BAZSET Pocket adaptation is based on the preferred Meathax B02-derived baseline, with the high-score work retained as a development priority. The MiSTer core remains separate and unchanged by this port.

Current priorities:

- Reduce FPGA resource usage with Pocket-specific memory placement and targeted caching.
- Qualify loading, memory initialization, CPU startup, video and audio.
- Preserve high-score RAM behavior and verify real save persistence on hardware.
- Complete physical fitting, timing and representative gameplay tests.
- Prepare and validate a ROM-free installable package with the standard Windows ROM Builder.

This announcement is not a hardware-test result. Public source and bitstream distribution are subject to upstream provenance and redistribution checks. Game ROMs are not distributed.

<a name="pocket-setup"></a>

## Installation

There is currently no installable public package or downloadable ROM Builder. The initial planned archive is the World set, `chasehq.zip`. For released BAZSET cores, see the [illustrated ROM Builder tutorial](../docs/ROM_BUILDER_GUIDE.md).

## Credits and references

Original arcade game and hardware: Taito. MiSTer baseline: Meathax B02-derived work. Pocket adaptation: BAZSET. Full source provenance and applicable contributor credits will be documented before public core distribution.

<div align="center">

## Follow BAZSET

[Watch BAZSET Sundays on Patreon](https://www.patreon.com/collection/2550315?view=expanded)

[![Patreon](https://img.shields.io/badge/CHAT%20%26%20QUIPS-Patreon-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/c/bazset) [![Discord](https://img.shields.io/badge/JOIN-Slop_Goblins-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/epjZXhukK) [![X](https://img.shields.io/badge/FOLLOW-%40bazset__-181818?style=for-the-badge&logo=x&logoColor=white)](https://x.com/bazset_)

[Explore the arcade](https://bazset.github.io/OpenFPGA_BAZSET/) &middot; [All cores](../) &middot; [Back to the top](#cabinet)

**Happy Gaming!**

</div>
