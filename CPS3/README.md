# Capcom CPS III — Analogue Pocket

**Status: Work in progress — not released**

BAZSET is actively developing an openFPGA port of the Capcom CP System III arcade hardware for Analogue Pocket.

## Current development focus

| Game | Development status |
| --- | --- |
| Street Fighter III: New Generation | Boots and is playable in private hardware testing; performance and graphics refinement ongoing. |
| Red Earth / Warzard | Boots and is playable in private hardware testing; remaining graphics and performance issues under investigation. |

Additional CPS III titles are not yet qualified for this Pocket port.

## What is available here?

This is an initial **source preview**, not a complete buildable core. The included [diagnostic recorder RTL](rtl/p373_recorder.sv) is a passive, standalone SystemVerilog module used to investigate rendering deadlines, CPU stalls and memory waits. It does not contain game code, graphics, sound, or ROM data.

The current development priorities are:

- Improve graphics accuracy and gameplay speed.
- Compare handheld and docked hardware behavior using diagnostic reports.
- Validate changes in simulation before hardware testing.
- Publish the complete core when it is ready for release qualification.

No game ROMs, compiled bitstreams or private test packages are provided in this folder. Users will need to supply their own lawful game ROMs when a release becomes available.

## Credits and license

Pocket adaptation and diagnostics: BAZSET. Thanks to the open-source CPS III hardware projects and contributors, [Jotego's JTFRAME](https://github.com/jotego/jtcores), and Analogue's openFPGA developer framework. Upstream notices and licenses will be preserved for their respective components.

The included source preview is covered by the project's [GNU GPL v3 license](LICENSE).

[Patreon](https://www.patreon.com/c/bazset) | [X — @bazset_](https://x.com/bazset_)

**Happy Gaming!**
