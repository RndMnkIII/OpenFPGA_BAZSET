# Zero Team USA — component provenance and license review

- Meathax / meatsauce: pinned 00383ea96e0ba72af8039b32b895a952eec2d832, https://github.com/meathax/meatsauce. Owner reports port permission; retain original conditions. Numerous assigned files retain specific original authors' terms.
- Umberto Parisi (rmonic79): Raiden II/Seibu adaptation, Arcade-Raiden_MiSTer reference 28cd62a632f8a5c12dfc81e0882b9869ac57940d; included HDL has GPL-3.0-or-later notices. Original authorship retained.
- Jamie Iles: 80x86, pinned a12778b40ae905f82eb2c23ea4ac037f98099fae, https://github.com/jamieiles/80x86, GPL-3.0-or-later. All editable microassembler inputs and generated RTL included. Removed older nuV30 dependency. Original BAZSET modifications preserved.
- Jose Tejada Gomez and contributors: JTFRAME/JTOPL/JT6295, GPL-3.0-or-later in respective sources.
- Guy Hutchison (and TV80 contributors): TV80 MIT notice in source.
- Sorgelig: SDRAM controller derived from Toki Pocket integration, original GPL-3.0-or-later header.
- Andreas Naive and Olivier Galibert: retained three sprite algorithm tables matched to BSD-3-Clause MAME reference 6d6de13e5f388ada44a7a1aa39e3ea1d6876563a.
- Analogue APF: official template reference da3a021b1eaf742604d86d8dc9b33a6666263e6a. Original APF agreement retained, including its GPL/MIT precedence provision. Several files differ from the official reference; guarded bridge command handler retains original 2022 Analogue attribution. SDK terms must be respected. Do not claim an unrestricted license for APF.
- Intel generated memory/I/O modules: original Intel notices and device-specific terms retained. QIP files map to associated wizard-generated sources.
- BAZSET local transport: family audio donor matches local Mr. Do Castle Family source byte-for-byte; other local adapters retain their original notices, including local SRAM and PLL-derived files. The retained I2S and mailbox modules match the published Mr_Do_Castle_Family/source/apf_build_P005/core/transport.sv at ec817f7, with its GPLv3 COPYING. Owner project adapters retain their original terms.
- BAZSET standalone Windows ROM builder: exact source/resource inputs hash-matched to the tested executable; original branded assets and ROM recipe metadata only.


The APF agreement applies to applications for Analogue products and incorporates its EULA; it expressly gives precedence to applicable MIT/GPL terms where they conflict. The installed Quartus 17.0 license, section 2.5, permits distribution of free source-form IP Megafunctions/Components and derivatives solely for use programming supported Devices. Intel-generated notices remain intact. This is an Analogue Pocket/Cyclone V target, not a vendor-independent IP license. No Quartus tools or protected software binaries included.
