# Locked 'n Loaded — MRA compatibility

**Direct Pocket MRA: not supported.** The L002 Pocket loader requires a complete LNL1 container. A generic MRA assembles raw byte lanes but cannot reproduce the DECO74 tile decryption, plane interleaving, sprite-page permutation, tile/OKI slot divisions, padding and LNL1 header needed by this core.

Use the included local BAZSET ROM Builder to create the Pocket ROM from your own legally obtained MAME inputs. The current release supports **lockloadu** only; the public display title is Locked 'n Loaded.

| Item | Value |
| --- | --- |
| Required archive | `lockloadu.zip` (complete non-merged) or a merged `lockload.zip`; split sets need both |
| Final Pocket filename | `LNL1_Locked_n_Loaded_US_Conversion.rom` |
| Exact final length | 22,872,080 bytes |
| Expected final SHA-256 | `2ca58cf704b1e4f534cdceb37db957bc29c94c7f030124da9b06f807e1bbe1de` |
| Asset directory | `Assets/lockloadu/bazset.LockedNLoaded/` |

## Raw-reference MRA (not an installable game ROM)

`Locked n Loaded (builder input only).mra` documents the eight raw MAME regions before the Pocket-specific transforms. It refers to the merged parent `lockload.zip`, consuming the CRC-selected **lockloadu** revision. It deliberately has no launchable RBF. It does not directly produce the Pocket asset or substitute for the builder.

Local verification checked 23 authentic inputs by CRC32 and SHA-1, every lane and continuation slice, and all eight raw-region SHA-256 digests against the pinned builder receipt. The reference was parsed independently in memory (not executed with a third-party standalone converter). Its raw output would be 21,692,416 bytes with SHA-256 `c06f7433dc622b13fd40a56497719735a40e53c41b64d7ae3e884d419a0dff1e`. This is **not** the required LNL1 hash. Do not put that raw output on the SD card. No raw or transformed ROM was written or included in this directory.

## Source and provenance

Input metadata comes from the pinned BSD-3-Clause MAME `dragngun.cpp` (Bryan McPhail and MAME contributors). The original source pin and per-input CRC32/SHA-1 verification are in the production builder recipe. See also the release's third-party notices and [MiSTer MRA format reference](https://mister-devel.github.io/MkDocs_MiSTer/developer/mra/).

Only the native local builder generates a release-qualified Pocket input. No commercial game files are distributed or downloaded.
