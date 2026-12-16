# B.Rap Boys — MRA support status (Pocket M15)

**Not supported by a standalone MRA at present.** Use the existing [M15 ROM Builder](../tools/rom_builder/) and [installation instructions](../README.md) instead.

The published builder's World recipe assembles a legacy 16,121,856-byte image, then generates and appends CALC3 runtime lookup data and factory EEPROM initialisation from verified local references. The Pocket M15 data slot requires 16,156,724 bytes. A standard MRA can express the legacy concatenation and interleaving but cannot perform the runtime-derived table generation. A legacy MRA output is incompatible with the released M15 core.

The existing builder remains available; this status does not affect its functionality. An eventual standard MRA + external postprocessor workflow must generate the same full asset from users' own archives, validate size and SHA-256 against the known-good builder output, and pass the release package checks before it can be advertised. No game ROM or generated table data is provided here.
