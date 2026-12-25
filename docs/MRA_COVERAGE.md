# BAZSET Pocket MRA coverage

[Arcade collection](../README.md) · [ROM Builder guide](ROM_BUILDER_GUIDE.md) · [Release standard](MRA_STANDARD.md)

The December 15 audit covered 281 offline recipes in 30 released cores and five historical CPS III P066 recipes. EXPRO-02 is a P037 V1 review candidate with 34 offline MRA recipes and a ROM-free EXP2 wrapper. The pinned mra-tools-c converter plus wrapper and the native Windows builder both have 34/34 real-MAME-archive parity, including missw02 using the exact local u81/u80 chip CRCs 86ca4d5f and 96d40592. The MRA and native builder outputs match the owner-local P037 assets byte-for-byte. The source archive and generated payloads remain local and are not distributed. The MRA alone is not a Pocket asset: the wrapper adds the 16-byte EXP2 header and verifies the complete 0xB00010 output. The same 34 recipes are included under Assets/expro02/common for this single-slot core. No ROM payloads are distributed. CPS III 1.0.0 replaces the historical CPS III recipes with two independently verified standard layouts; its four remaining games need graphics preprocessing in the Windows builder or public Pocket Manager. See the [CPS III comparison](../CPS3/mra/parity.json).

The existing BAZSET GUI ROM Builder remains available. These are offline Pocket ROM-generation recipes, not MiSTer launchers and not files Pocket firmware loads directly. Build in a fresh directory and verify the final exact size/hash before copying; do not trust the converter exit code alone. ROM-generation parity is not new gameplay qualification or proof of FPGA timing closure. The historical MRA delivery was separate; Qix and Kyugo v1.0.0 include their qualified MRA recipes in the ZIP. All tested bitstreams/builders are unchanged, and future release ZIPs must include the matching `mra/` directory after the exact release-package gates.

## Released cores

| Core | MRA recipes | Coverage / caveat |
|---|---:|---|
| [Asuka Shoot 'em Up Collection](../Asuka_and_Asuka/mra/README.md) | 5 | All emitted recipes passed real ROM output checks |
| [B.Rap Boys](../B_Rap_Boys/mra/README.md) | 0 | Builder required — Custom CALC3 runtime/EEPROM generation |
| [Blood Warrior](../Blood_Warrior/mra/README.md) | 2 | All emitted recipes passed real ROM output checks |
| [Bonk's Adventure](../Bonks_Adventure/mra/README.md) | 1 | All emitted recipes passed real ROM output checks |
| [Bonze Adventure](../Bonze_Adventure/mra/README.md) | 2 | All emitted recipes passed real ROM output checks |
| [Chack'n Pop](../Chack_n_Pop/mra/README.md) | 1 | All emitted recipes passed real ROM output checks |
| [Diamond Run](../Diamond_Run/mra/README.md) | 1 | All emitted recipes passed real ROM output checks |
| [Dooyong Arcade](../Dooyong_Arcade/mra/README.md) | 25 | All emitted recipes passed real ROM output checks |
| [Dyger](../Dyger/mra/README.md) | 1 | All emitted recipes passed real ROM output checks |
| [Galaxian Hardware](../Galaxian_Hardware/mra/README.md) | 21 | Partial — 21 of 23 — Moon Cresta and Victory C require data-bit transformations |
| [Gorf](../Gorf/mra/README.md) | 0 | Builder required — SC-01 speech decoding |
| [Great 1000 Miles Rally 2](../Great_1000_Miles_Rally_2/mra/README.md) | 2 | All emitted recipes passed real ROM output checks |
| [Irem M62](../Irem_M62/mra/README.md) | 15 | All emitted recipes passed real ROM output checks |
| [Krull](../Krull/mra/README.md) | 1 | All emitted recipes passed real ROM output checks |
| [Locked 'n Loaded](../Locked_n_Loaded/mra/README.md) | 0 direct-launch; 1 builder-input reference | LNL1 requires preprocessing; exact native builder output verified; raw MRA interleave independently checked, no direct-launch conversion verified |
| [Meikyū Jima](../Meikyu_Jima/mra/README.md) | 0 | Builder required — Custom JTFRAME graphics address permutation |
| [Mr. Do!](../Mr_Do/mra/README.md) | 1 | All emitted recipes passed real ROM output checks |
| [Mug Smashers](../Mug_Smashers/mra/README.md) | 1 | All emitted recipes passed real ROM output checks |
| [Mysterious Stones](../Mysterious_Stones/mra/README.md) | 3 | All emitted recipes passed real ROM output checks |
| [Nintendo 8080 Arcade Collection](../Nintendo_8080/mra/README.md) | 6 | All emitted recipes passed real ROM output checks |
| [Pack 'n Bang Bang](../Pack_n_Bang_Bang/mra/README.md) | 1 | All emitted recipes passed real ROM output checks |
| [Sega System 1 / 2](../Sega_System_1_2/mra/README.md) | 59 | All emitted recipes passed real ROM output checks |
| [Sega System E Arcade Multi](../Sega_System_E/mra/README.md) | 9 | All emitted recipes passed real ROM output checks |
| [Seicross Arcade Multi](../Seicross/mra/README.md) | 5 | All emitted recipes passed real ROM output checks |
| [Solomon's Key](../Solomons_Key/mra/README.md) | 1 | All emitted recipes passed real ROM output checks |
| [Sunsoft Arcade Collection](../Sunsoft_Arcade_Collection/mra/README.md) | 7 | All emitted recipes passed real ROM output checks |
| [Taito F2 Arcade Collection](../Taito_F2/mra/README.md) | 42 | All emitted recipes passed real ROM output checks |
| [Taito L System](../Taito_L_System/mra/README.md) | 35 | All emitted recipes passed real ROM output checks |
| [The Berlin Wall](../The_Berlin_Wall/mra/README.md) | 1 | All emitted recipes passed real ROM output checks |
| [Toki](../Toki/mra/README.md) | 0 | Builder required — Custom data-dependent character dictionary encoding |
| [Turtle Ship](../Turtle_Ship/mra/README.md) | 5 | All emitted recipes passed real ROM output checks |
| [Universal Do! Castle Family](../Mr_Do_Castle_Family/mra/README.md) | 9 | All emitted recipes passed real ROM output checks |
| [UPL Arcade Collection](../UPL_Arcade_Collection/mra/README.md) | 12 | Partial — 12 of 16 — four MC8123 key-based decryption variants require builder |
| [Pac-Man](../Pac_Man/mra/README.md) | 1 | Passed real ROM parity; exact MRA files included in v1.0.0 ZIP |
| [Puckman Multi](../Puckman_Multi/mra/README.md) | 159 | All recipes byte-identical to the ROM Builder on real archives |
| [The Outfoxies](../The_Outfoxies/mra/README.md) | 1 | Passed real ROM parity; exact MRA files included in v1.0.0 ZIP |
| [Mach Breakers](../Mach_Breakers/mra/README.md) | 1 | Passed real ROM parity; exact MRA files included in v1.0.0 ZIP |
| [Diver Boy](../Diver_Boy/mra/README.md) | 1 | Passed real ROM parity; exact MRA files included in v1.0.0 ZIP |
| [Qix](../Qix/mra/README.md) | 1 | All recipes passed real ROM parity; exact MRA files included in v1.0.0 ZIP |
| [Namco System 1 Multicore](../NamcoSystem1/mra/README.md) | 51 | Passed real ROM parity; exact MRA files included in v1.0.0 ZIP |
| [Sega System 16](../Sega_System_16/mra/README.md) | 174 | Passed real ROM parity; exact MRA files included in v1.0.0 ZIP |
| [Toaplan 68k Multicore](../Toaplan68K/mra/README.md) | 74 | Passed real ROM parity; exact MRA files included in v1.0.0 ZIP |
| [Nintendo VS. System](../NintendoVS/mra/README.md) | 28 | Passed real ROM parity; exact MRA files included in v1.0.0 ZIP |
| [Irem M72](../IremM72/mra/README.md) | 49 | Passed real ROM parity; exact MRA files included in v1.0.0 ZIP |
| [Technos 6809](../Technos6809/mra/README.md) | 36 | Passed real ROM parity; exact MRA files included in v1.0.0 ZIP |
| [Kyugo Arcade Collection](../Kyugo_Arcade_Collection/mra/README.md) | 6 | All recipes passed real ROM parity; exact MRA files included in v1.0.0 ZIP |
| [Wizard of Wor](../Wizard_of_Wor/mra/README.md) | 0 | Builder required — SC-01 speech decoding |

## Development and historical previews

| Core | MRA recipes | Status |
|---|---:|---|
| [Capcom CPS III](../CPS3/mra/README.md) | 2 | Third Strike and Bizarre Adventure. Use the public manager or Windows builder for all six. |
| [Chase H.Q.](../Chase_HQ/mra/README.md) | 1 | Passed real ROM parity; exact MRA files included in v1.0.0 ZIP |
| [Dragon Gun](../Dragon_Gun/mra/README.md) | 0 direct-launch; 1 builder-input | DGR2 requires preprocessing; exact US/Japan builder output parity verified |
| [EXPRO-02 Arcade Collection](../Fantasia/mra/README.md) | 34 offline MRA recipes + EXP2 wrapper; 34/34 real-MAME parity | P037 candidate; native builder and real-MAME MRA+EXP2 parity 34/34; no ROMs distributed; hardware and Manager gates remain pending |
| [Primal Rage II](../Primal_Rage_II/mra/README.md) | 2 | Experimental; BIOS and board recipes only, fastload.rom needs the ROM Builder |
| [Gals Panic II](../Gals_Panic_II/mra/README.md) | 0 | Experimental P029 package/ROM-builder contract reconciliation pending |
| [Seta 68K Arcade Collection](../Seta_68K/mra/README.md) | 27 reference recipes | ST69 prepacked ROM format; use the included builder or Pocket Manager rather than raw MRA output. |
| [Space Gun](../Space_Gun/mra/README.md) | 1 | Passed real ROM parity; exact MRA files included in v1.0.0 ZIP |

## Future releases

The new Golden Rule 67 requires one qualified MRA per compatible game or a documented exception, plus the native GUI builder, in every future ROM-free Pocket Library package. The direct-recipe generator and independent MRA/ZIP verifier are linked in the [standard](MRA_STANDARD.md). ROM recipe qualification does not itself change gameplay or timing qualification.
