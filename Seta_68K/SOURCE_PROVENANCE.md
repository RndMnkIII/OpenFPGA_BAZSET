# Source provenance and notices - P069R

Original Seta FPGA hardware: Paul Priest (ppriest), Arcade-Seta_MiSTer,
commit 53db7d86194da6d9e248c4dbf49691bc38ee9634, GPL-3.0.
fx68k: Jorge Cwik, GPLv3. SDRAM: Sorgelig, GPL-3.0-or-later.
Pocket port and changes: BAZSET. Preserve every original file header.
Exact 75-file manifest and GPL license provided in source/.
Public template reference: open-fpga/core-template commit da3a021b1eaf742604d86d8dc9b33a6666263e6a.
apf_top.v, common.v, mf_datatable.v, mf_ddio_bidir_12.v match that commit byte-for-byte.
io_pad_controller.v matches with line endings normalized.
io_bridge_peripheral.v and core_bridge_cmd.v have local changes from that template reference.
All APF and Intel header notices are preserved; no Quartus installation, vendor binaries or IP libraries are included.
Analogue APF source terms and EULA apply, with stated GPL/MIT precedence in case of conflict.
The installed Intel Quartus Prime Lite 17.0 license, section 2.5, permits redistribution of covered IP megafunction/component design files for Altera devices. The P069R native map report lists RAM:2-PORT and ALTDDIO_BIDIR, license type N/A; the production assembly succeeded. The exact original 18.1 wrapper-specific agreement was not independently retrieved. Therefore the four unmodified vendor wrapper/QIP files are obtained directly from the official pinned template, not redistributed in this repository. Their URLs and SHA-256 values are in source/EXTERNAL_TEMPLATE_FILES.json. Running source/materialize_source.py successfully reconstructed and verified all 75 locked build inputs. The installed agreement SHA-256 is CEC323B41FEE8867F597D4B032C2C8949066E4BADDE398D5C893DE546C2F8732. No additional license rights are asserted.
MAME 0.289 reference files verified as BSD-3-Clause:
- src/mame/seta/seta.cpp: Luca Elia; git blob bf6b02538c938151f80d622ff621e6a311a0efe0
- src/devices/video/x1_001.cpp: Luca Elia, David Haywood; b0502765a54f91de94dcc6f08f6be88e07e8d1ea
- src/devices/sound/x1_010.cpp: Luca Elia; d7c396751b511c2b3e84209485eb64156d70486f
- src/devices/machine/adc083x.cpp: smf; 8759cabe095a68866343dc7c6c77f700103c2dfb
- src/mame/seta/x1_012.cpp: Luca Elia; 9fcad14920917d94fe17a2512e240e7d09eab59d
- src/devices/machine/pit8253.cpp: Wilbert Pol, Nathan Woods; dd6f693e6e335df06121e7bab181f082255a0658

See https://github.com/mamedev/mame/tree/mame0289. Source references are reference provenance, not a claim of exact historical transcription revision.
