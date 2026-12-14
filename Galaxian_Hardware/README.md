<div align="center">

<img src="../docs/assets/readme/galaxian-hardware-marquee.webp" alt="BAZSET Galaxian Hardware" width="960">

# Galaxian Hardware — Analogue Pocket

**Namco and related hardware · 1979 onward · Fixed shooters**

![Status](https://img.shields.io/badge/STATUS-IN%20DEVELOPMENT-d97706?style=for-the-badge) ![Build](https://img.shields.io/badge/ENGINEERING-P003-395f9f?style=for-the-badge)

[Arcade collection](https://bazset.github.io/OpenFPGA_BAZSET/#galaxian_hardware) · [Compatibility](../docs/COMPATIBILITY.md) · [What's new](../docs/WHATS_NEW.md)

</div>

## About the hardware

Galaxian was introduced by Namco in 1979, with a vertical display and a Z80-based arcade board. Its fixed-screen shooter gameplay features attacking enemy formations. The related hardware family includes Moon Cresta (Nichibutsu, 1980). The goal is to bring independently implemented, qualified hardware variants to Analogue Pocket using one collection.

## Planned game targets

| Game | Year | Company | MAME input archive | Current status |
| --- | --- | --- | --- | --- |
| Galaxian | 1979 | Namco | `galaxian.zip` | Initial target; not yet gameplay-qualified |
| Moon Cresta | 1980 | Nichibutsu | `mooncrst.zip` | Follow-on candidate; not yet implemented/qualified |

Other board variants and games will be evaluated individually. A candidate ROM list is not a compatibility list.

## Development status

P003 is an independent simulation-first engineering foundation based on permissively licensed hardware references and components. Eleven synthetic subsystem tests passed, covering CPU-to-video tile access, address decoding, pixel timing and NMI behavior. No complete gameplay equivalence or Pocket hardware test is claimed.

| Milestone | Status |
| --- | --- |
| Independent CPU, addressing and video foundation | Synthetic subsystem tests passed |
| Complete tile/sprite/starfield integration | Pending |
| Audio and gameplay qualification | Pending |
| Pocket framework integration and controls | Pending |
| FPGA fitting and timing closure for P003 | Pending |
| Physical Pocket / Dock validation | Pending |
| Windows ROM Builder and release packaging | Planned |

## Pocket setup

**In development — no public installable build or ROM Builder.** Do not install earlier engineering files as a release. The matching builder and SD-card instructions will be provided with a qualified public release. No game ROMs are included or distributed.

## Play controls

Planned base-game mapping (not hardware verified):

| Pocket | Arcade action |
| --- | --- |
| D-pad left/right | Move |
| A | Fire |
| Select | Coin |
| Start | Start |

Vertical display orientation and Dock behavior will be verified before release.

## Hardware reference

[MAME Galaxian hardware driver](https://github.com/mamedev/mame/blob/master/src/mame/galaxian/galaxian.cpp) — hardware and game metadata reference. This development page contains no core source code or game ROMs. The header marquee was supplied by BAZSET and is not a gameplay screenshot.



## Arcade gameplay reference

<img src="../docs/assets/references/galaxian_hardware/galaxian-mame-reference.webp" width="260" alt="galaxian original arcade gameplay reference"> <img src="../docs/assets/references/galaxian_hardware/mooncrst-mame-reference.webp" width="260" alt="mooncrst original arcade gameplay reference">

*Original arcade/MAME reference imagery, not a capture from the Pocket core.* [Artwork sources](../docs/assets/references/README.md)

## Follow BAZSET

[Patreon](https://www.patreon.com/c/bazset) · [X](https://x.com/bazset_) · [GitHub](https://github.com/bazset)

**Happy Gaming!**
