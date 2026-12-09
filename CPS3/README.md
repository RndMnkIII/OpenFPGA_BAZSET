# Capcom CPS III — Analogue Pocket

**Status: Work in progress — not released**

BAZSET is actively developing an Analogue Pocket openFPGA port based on the original open-source CPS-3 core by [javi-ivaj — CPS3-FPGA](https://github.com/javi-ivaj/cps3-fpga).

## Current development focus

| Game | Development status |
| --- | --- |
| Street Fighter III: New Generation | Boots and is playable in private hardware testing; performance and graphics refinement ongoing. |
| Red Earth / Warzard | Boots and is playable in private hardware testing; remaining graphics and performance issues under investigation. |

Additional CPS III titles are not yet qualified for this Pocket port.

## What is available here?

The current development line remains a **source preview**, not a complete buildable core. The [P066 historical source snapshot](P066) is now available, including its original Quartus project, source dependencies, and build instructions. The included [diagnostic recorder RTL](rtl/p373_recorder.sv) is a passive, standalone SystemVerilog module used to investigate rendering deadlines, CPU stalls and memory waits. It does not contain game code, graphics, sound, or ROM data.

The current development priorities are:

- Improve graphics accuracy and gameplay speed.
- Compare handheld and docked hardware behavior using diagnostic reports.
- Validate changes in simulation before hardware testing.
- Publish the complete core when it is ready for release qualification.

## Download the historical preview

[Download P066 Pocket preview ZIP](CPS3_Pocket.zip) ? includes the original P066 bitstream and matching Windows ROM builder. The preview is experimental, not timing closed. Only New Generation and Red Earth have been played in private hardware testing; other titles are unqualified. No game ROMs or private test packages are included. Supply your own lawful game ROMs. The latest development build remains separate.

## Credits and license

Original CPS-3 core: [javi-ivaj — CPS3-FPGA](https://github.com/javi-ivaj/cps3-fpga).

Analogue Pocket adaptation and diagnostics: BAZSET.

JTFRAME and Analogue's openFPGA developer framework are acknowledged separately as upstream framework components, not as the authors of the original CPS-3 core. Upstream notices and licenses will be preserved for their respective components.

The included source preview is covered by the project's [GNU GPL v3 license](LICENSE).

[Patreon](https://www.patreon.com/c/bazset) | [X — @bazset_](https://x.com/bazset_)

**Happy Gaming!**
