# BAZSET Pocket MRA coverage

[Arcade collection](../README.md) · [ROM Builder guide](ROM_BUILDER_GUIDE.md) · [Release standard](MRA_STANDARD.md)

Audit of all 41 public catalogue projects (December 15, 2026). **224 offline MRA recipes** are available across 28 released cores plus the historical CPS III preview. These are independent alternatives to the existing BAZSET GUI ROM Builder, not MiSTer launchers or firmware-consumed files. No game ROMs are included.

All emitted recipes passed synthetic byte-for-byte comparisons using actual pinned standalone MRA software against the relevant Pocket builder algorithms. This does **not** establish real-ROM parity for every set or new hardware qualification. Core notes record the specific local checks and known expected output hashes. Build in a fresh directory and verify the full final output before copying it to Pocket. Do not rely on converter exit status alone. The existing install ZIPs and their qualified bitstreams/builders remain unchanged until the exact release-package gates pass.

## Released cores

| Core | MRA recipes | Coverage / caveat |
|---|---:|---|
| [Asuka Shoot 'em Up Collection](../Asuka_and_Asuka/mra/README.md) | 5 | Direct assembly recipes; see qualification notes |
| [B.Rap Boys](../B_Rap_Boys/mra/README.md) | 0 | Builder required — Custom CALC3 runtime/EEPROM data |
| [Blood Warrior](../Blood_Warrior/mra/README.md) | 2 | Direct assembly recipes; see qualification notes |
| [Bonk's Adventure](../Bonks_Adventure/mra/README.md) | 1 | Direct assembly recipes; see qualification notes |
| [Bonze Adventure](../Bonze_Adventure/mra/README.md) | 2 | Direct assembly recipes; see qualification notes |
| [Chack'n Pop](../Chack_n_Pop/mra/README.md) | 1 | Direct assembly recipes; see qualification notes |
| [Diamond Run](../Diamond_Run/mra/README.md) | 1 | Direct assembly recipes; see qualification notes |
| [Dooyong Arcade](../Dooyong_Arcade/mra/README.md) | 25 | Direct assembly recipes; see qualification notes |
| [Dyger](../Dyger/mra/README.md) | 1 | Direct assembly recipes; see qualification notes |
| [Galaxian Hardware](../Galaxian_Hardware/mra/README.md) | 19 | Partial — 19 of 23; transformed/sliced region CRCs |
| [Gorf](../Gorf/mra/README.md) | 0 | Builder required — SC-01 speech decoding |
| [Great 1000 Miles Rally 2](../Great_1000_Miles_Rally_2/mra/README.md) | 2 | Direct assembly recipes; see qualification notes |
| [Irem M62](../Irem_M62/mra/README.md) | 15 | Direct assembly recipes; see qualification notes |
| [Krull](../Krull/mra/README.md) | 1 | Direct assembly recipes; see qualification notes |
| [Meikyū Jima](../Meikyu_Jima/mra/README.md) | 0 | Builder required — Custom JTFRAME graphics address permutation |
| [Mr. Do!](../Mr_Do/mra/README.md) | 1 | Direct assembly recipes; see qualification notes |
| [Mug Smashers](../Mug_Smashers/mra/README.md) | 1 | Direct assembly recipes; see qualification notes |
| [Mysterious Stones](../Mysterious_Stones/mra/README.md) | 3 | Direct assembly recipes; see qualification notes |
| [Nintendo 8080 Arcade Collection](../Nintendo_8080/mra/README.md) | 6 | Direct assembly recipes; see qualification notes |
| [Pack 'n Bang Bang](../Pack_n_Bang_Bang/mra/README.md) | 1 | Direct assembly recipes; see qualification notes |
| [Sega System 1 / 2](../Sega_System_1_2/mra/README.md) | 14 | Partial — 14 of 59; custom lookup/decryption and provenance |
| [Sega System E Arcade Multi](../Sega_System_E/mra/README.md) | 8 | Partial — 8 of 9; inline table provenance |
| [Seicross Arcade Multi](../Seicross/mra/README.md) | 4 | Partial — 4 of 5; inline default-data provenance |
| [Solomon's Key](../Solomons_Key/mra/README.md) | 1 | Direct assembly recipes; see qualification notes |
| [Sunsoft Arcade Collection](../Sunsoft_Arcade_Collection/mra/README.md) | 1 | Partial — 1 of 7; CRC trailer/split chip qualification |
| [Taito F2 Arcade Collection](../Taito_F2/mra/README.md) | 42 | Direct assembly recipes; see qualification notes |
| [Taito L System](../Taito_L_System/mra/README.md) | 35 | Direct assembly recipes; see qualification notes |
| [The Berlin Wall](../The_Berlin_Wall/mra/README.md) | 1 | Direct assembly recipes; see qualification notes |
| [Toki](../Toki/mra/README.md) | 0 | Builder required — Custom dictionary encoding |
| [Turtle Ship](../Turtle_Ship/mra/README.md) | 5 | Direct assembly recipes; see qualification notes |
| [Universal Do! Castle Family](../Mr_Do_Castle_Family/mra/README.md) | 9 | Direct assembly recipes; see qualification notes |
| [UPL Arcade Collection](../UPL_Arcade_Collection/mra/README.md) | 12 | Partial — 12 of 16; MC8123 key-based decryption |
| [Wizard of Wor](../Wizard_of_Wor/mra/README.md) | 0 | Builder required — SC-01 speech decoding |

## Development and historical previews

| Core | MRA recipes | Status |
|---|---:|---|
| [Capcom CPS III](../CPS3/mra/README.md) | 5 | Historical P066 preview only; not later private formats |
| [Chase H.Q.](../Chase_HQ/mra/README.md) | 0 | Development only |
| [Dragon Gun](../Dragon_Gun/mra/README.md) | 0 | Development only |
| [Gals Panic II](../Gals_Panic_II/mra/README.md) | 0 | Experimental P029 package/ROM-builder contract reconciliation pending |
| [Kyugo Arcade Collection](../Kyugo_Arcade_Collection/mra/README.md) | 0 | Awaiting redistribution permission |
| [Qix](../Qix/mra/README.md) | 0 | Awaiting redistribution permission |
| [Seta 68K Arcade Collection](../Seta_68K/mra/README.md) | 0 | Development; ROM contract not final |
| [Space Gun](../Space_Gun/mra/README.md) | 0 | Development only |

The new BAZSET standard requires one qualified MRA per compatible game or a documented exception, plus the native GUI builder, in every future ROM-free Pocket Library package. Nothing in this audit changes a project's release status or timing/hardware qualifications.
