# Wizard of Wor — MRA compatibility

**A standalone MRA recipe is not supported for the released 1.0.0 (P017) ROM format.** The core's [ROM Builder](../tools/rom_builder/Builder.cs) performs a bit-level SC-01 speech chip parameter extraction and phoneme-indexed table transformation. Standard MRA concatenation, slicing, interleaving and byte swapping cannot construct this decoded table from the original chip alone.

Use the existing BAZSET ROM Builder EXE with your own compatible MAME 0.289 `wow.zip` and `votrsc01.zip` (SC-01, not SC-01A). The expected size and filename remain 33,280 bytes at `Assets/wizardofwor/common/Wizard of Wor.rom`.

No fake or partial MRA is provided. No game or speech ROM bytes included. This exception does not change the tested core or existing installation process.
