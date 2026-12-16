# Locked 'n Loaded Pocket ROM Builder

[Download Windows GUI ROM Builder](BAZSET_Locked_n_Loaded_ROM_Builder.exe) · [ROM-free Pocket ZIP](Locked_n_Loaded_Pocket.zip) · [Game guide](README.md)

This release uses the verified L002 LNL1 ROM contract.

1. Run BAZSET_Locked_n_Loaded_ROM_Builder.exe on Windows.
2. Under **Local MAME ZIP folder**, select the folder containing your lawfully obtained `lockloadu.zip` and/or merged parent `lockload.zip`. Split archives are accepted if all exact required files are present. The qualified local execution used the owner's merged archive.
3. Choose an **Output folder**. This is the destination folder for the resulting file, not automatically an SD-card root.
4. Confirm **I own or have authorization to use the local ROM inputs**, and click **Build verified ROM**. The builder validates 23 input files against their pinned CRC32 and SHA-1, performs the custom graphics and ROM transforms, and verifies the final pinned digest.
5. Copy the generated `LNL1_Locked_n_Loaded_US_Conversion.rom` into `Assets/lockloadu/bazset.LockedNLoaded/` on your Pocket SD card.
6. Extract the ROM-free core ZIP to the card root, merge existing folders, and start *Locked 'n Loaded*. Use Select to insert a coin and Start to begin. D-pad aims; A fires; B reloads.

| Verified asset | Required value |
| --- | --- |
| Supported MAME profile | `lockloadu` (US) |
| Format | LNL1 |
| Byte size | 22,872,080 |
| SHA-256 | `2ca58cf704b1e4f534cdceb37db957bc29c94c7f030124da9b06f807e1bbe1de` |
| Exact SD-relative path | `Assets/lockloadu/bazset.LockedNLoaded/LNL1_Locked_n_Loaded_US_Conversion.rom` |

If the output file already exists and is exactly verified, the builder retains it unchanged. A conflicting output file is rejected and preserved. The program neither downloads game files nor bundles any ROM payload. Do not put the builder EXE on the Pocket.

## MRA compatibility

The [included MRA](mra/README.md) is a raw builder-input reference, not a Pocket-launchable recipe. The actual LNL1 format requires preprocessing that conventional MRA interleaving cannot express. Use the GUI or the qualified local manager adapter to build the exact final asset. Raw reference interleave was independently checked against all eight pinned raw regions; direct conventional MRA conversion was not qualified.

The matching bitstream is the unchanged L002 release (`1c2dc70b34959396c1a28ea428912c165678386fce44f0413884acc270904859`). All four internal timing corners passed. The owner's release approval and builder parity are not an independent two-player, Dock or physical-board qualification.
