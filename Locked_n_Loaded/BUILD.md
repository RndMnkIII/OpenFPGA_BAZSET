# Locked 'n Loaded — release build L002

The release bitstream is copied directly from the verified L002 checkpoint, not recompiled. Pocket RBF SHA-256: 1c2dc70b34959396c1a28ea428912c165678386fce44f0413884acc270904859; 2,138,216 bytes.

The exact local source manifest covers 197 files, all individually verified. The QPF/QSF are unchanged from the build; original_candidate.qsf is the preflight copy and is byte-identical to the fitted QSF. Three local path strings in generated source/constraint comments were redacted in the public copy. These edits were verified not to change non-comment bytes. Public-source differences and SHA-256s are recorded in PUBLIC_SOURCE_MANIFEST.json. The source adds the editable upstream HuC6280 VHDL and notices, as in the licensed Dragon Gun release.

## Corresponding build

- Quartus Prime Lite 17.0.2 build 602, Cyclone V 5CEBA4F23C8.
- Project: source/DragonGunPocket_P007_Q025_bankb48.qpf (historical filename; target is Locked 'n Loaded).
- From source/: quartus_map DragonGunPocket_P007_Q025_bankb48 -c DragonGunPocket_P007_Q025_bankb48, then quartus_cdb DragonGunPocket_P007_Q025_bankb48 -c DragonGunPocket_P007_Q025_bankb48 --merge, then quartus_fit DragonGunPocket_P007_Q025_bankb48 -c DragonGunPocket_P007_Q025_bankb48 --seed=2. The original build additionally ran an independent mapped physical-path preflight.
- The final timing audit used an isolated clone of the successfully fitted database and replaced the selected SDC with evidence/audited_postfit.sdc, not refitting. This exact audited SDC has the audio aliases/CDC classifier reconciliation and is supplied for post-fit evidence only; do not transplant fitted endpoint exceptions blindly to new builds. See the timing receipt, all four operating corners, physical capture checks and constraints scope.
- Assembly: from original fit, quartus_asm DragonGunPocket_P007_Q025_bankb48 -c DragonGunPocket_P007_Q025_bankb48, then quartus_cpf -c -o bitstream_compression=on <revision>.sof <revision>.rbf. Pocket RBF_R is bit-reversed per byte from raw RBF as in the BAZSET package. The original raw and Pocket hashes and exact assembly receipts are in evidence/.

## Qualification

Internal static timing: all four corners, 124 rows, worst setup +0.209 ns, worst hold +0.036 ns; recovery +5.810 ns, removal +0.491 ns, minimum pulse +0.434 ns; zero violating rows/endpoints. Fitted physical SDRAM paths pass. Logic ALM 15,811/18,480; RAM blocks 302/308; DSP 39/66. Internal timing does not establish external asynchronous CRAM/SRAM, APF/scaler or board margins, and the report explicitly records unconstrained external ports. Owner authorized release of this build; independent detailed hardware test matrix has not been recorded. The source-specific directed checks are distinct from hardware coverage.

See evidence manifest for original and public receipt hashes (absolute local validation paths omitted where indicated). No game ROMs or private test folders are included. Users supply their own legal local archives to the standalone builder.
