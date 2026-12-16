# Toki / JuJu Densetsu — MRA compatibility

The released P024 / 0.24.4 Pocket format is not the raw stream described by the historical MiSTer MRA recipes. The current ROM Builder calls a lossless character-ROM dictionary encoder after normal MRA assembly; the output size remains unchanged but its contents and canonical SHA-256 differ.

Do not use an unmodified MiSTer MRA output as the Pocket ROM. A standalone standard MRA manifest cannot express that data-dependent dictionary encoder. Continue using the provided graphical builder or the existing local Python tooling in [the tools directory](../tools/). Future MRA support needs an explicit, verified postprocessor that matches the exact release contract, not a change to the user-tested FPGA bitstream.

This is a compatibility notice only. No ROM content is included.
