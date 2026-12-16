# Gorf — MRA compatibility

**A standalone MRA recipe is not supported for the speech-enabled 1.1.0 (B02 / P016) release.** Both game revisions need the core-specific SC-01 speech chip decoding implemented in BAZSET's [ROM Builder](../tools/native_builder/Builder.cs). This is a bit-level parameter extraction and phoneme-indexed table transformation, not simple concatenation, slicing, interleaving or byte swapping. Shipping the raw speech chip in an MRA-generated image would not reproduce the correct Pocket asset.

Use the normal included BAZSET ROM Builder EXE or [existing Python fallback](../tools/gorf_b02_builder.py) with your own `gorf.zip` and `votrsc01.zip` (SC-01, not SC-01A). The expected size and filename remain 33,280 bytes at `Assets/gorf/common/gorf.rom`. Standard is hardware tested; Program 1 is builder-verified only.

No fake or partial MRA is provided. No game or speech ROM bytes included. This exception does not change the tested core or existing installation process.
