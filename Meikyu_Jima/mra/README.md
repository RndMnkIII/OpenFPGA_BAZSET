# Meikyū Jima — MRA availability

The current BAZSET Pocket release remains **ROM Builder only**. The 983,040-byte Japanese board image is not a straight copy or simple interleave of `kikcubic.zip`. After weaving the tile and sprite chip lanes, the release builder applies two distinct JTFRAME graphics address permutations (4-bit field rotated by one, and 6-bit field rotated by two). Ordinary MRA recipes do not provide a portable operation for this address rearrangement. A raw upstream MiSTer MRA without the matching preprocessing would produce the wrong image.

Use the supplied offline [ROM Builder](../README.md) with your own lawful Japanese arcade archive. The Python source is available at [Meikyu_Jima_ROM_Builder.py](../Meikyu_Jima_ROM_Builder.py); retain the exact Pocket output path `Assets/meikyujima/bazset.MeikyuJima/roms/kikcubic.rom`. No game ROMs are included or downloaded.

A standalone MRA will be released only if its generated Pocket image can be qualified byte-for-byte against the current builder. No FPGA change is required to add a future conversion alternative.
