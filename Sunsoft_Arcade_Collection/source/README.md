# Sunsoft Arcade Collection - BAZSET

Analogue Pocket Arcade Multi core for Ikki (1985), Markham (1983), Strength & Skill (1984), and BanBam (1984), built on the Meathax authorized Ikki FPGA base and BAZSET family extensions. No Rodimus board or MCU source included.

**1.0.0 (P004) - owner-tested working.**

## Installation
Extract the ROM-free installation ZIP to the SD card root. Build the four ROM files from your own verified MAME archives with the included BAZSET GUI ROM Builder. Select Arcade Multi > Sunsoft Arcade Collection. Use Select for coin, Start for player 1, L for player 2, A/B for actions, and R for mappable Pause.

## Build
Open apf_build/ap_core.qpf in Quartus 17.0.2; map, fit, TimeQuest, then compressed bitstream assembly. Preserve source notices. Original game ROMs are not included. BanBam uses a MAME-compatible HLE packet interface (not the MCU firmware); command 0x60 RNG is approximate.

## Credits and licences
See docs/SOURCE_PROVENANCE.md and licenses/. JT89 is GPL v3+; include full corresponding HDL with binary releases. T80 BSD-style notices retained; MAME hardware references BSD-3-Clause.

Follow me:
Patreon: https://www.patreon.com/bazset
X: https://x.com/bazset_

Happy Gaming!
