<div align="center">
<img src="assets/bazset-logo-transparent.png" alt="BAZSET" width="180">

# Core compatibility dashboard

**Your guide to BAZSET's Analogue Pocket arcade cores**

[🎮 Arcade Collection](https://bazset.github.io/OpenFPGA_BAZSET/) · [GitHub catalogue](../README.md) · [ROM Builder guide](ROM_BUILDER_GUIDE.md) · [MRA coverage](MRA_COVERAGE.md) · [What's new](WHATS_NEW.md)

**54 released · 1 development / experimental · 55 total**

</div>

---

## At a glance

Each [game guide](../README.md) lists the build, original display and testing limits alongside a challenge or a detail to watch for. Qix and Kyugo Arcade Collection are now released with RodimusFVC permission.

This dashboard tracks **public packages**, not private test builds. Released cores are listed first, A–Z, followed by projects still in development or offered as experimental previews.

- 🟢 **Released** — a public installable package is available.
- 🟠 **Development / experimental** — not a fully qualified public release; see the individual notes.

[Released cores](#released-cores) · [Development projects](#development-and-experimental) · [ROM Builder and controls](#rom-builder-and-controls)

## Released cores

<!-- catalogue:status:released -->
| Core | Status | Published version | Original display | Multiplayer notes | Download |
| --- | --- | --- | --- | --- | --- |
| [Asuka Shoot 'em Up Collection](../Asuka_and_Asuka/) | 🟢 Released | 1.0.3 (P011) | Vertical | Four owner-tested game families, five selectable sets; multiplayer not independently verified | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Asuka_and_Asuka/Asuka_Pocket.zip) |
| [B.Rap Boys](../B_Rap_Boys/) | 🟢 Released | M15 (0.1.1-m15) | Horizontal | Three-player mapping documented; external controllers not independently verified | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/B_Rap_Boys/BRapBoys_Pocket.zip) |
| [Blood Warrior](../Blood_Warrior/) | 🟢 Released | R16 (0.1.1) | Horizontal | Multiplayer not independently verified on Pocket | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Blood_Warrior/BloodWarrior_Pocket.zip) |
| [Bonk's Adventure](../Bonks_Adventure/) | Released | 1.0.0 (B01/P001) | Horizontal | Owner-tested; multiplayer not independently verified | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Bonks_Adventure/BonksAdventure_Pocket.zip) |
| [Bonze Adventure](../Bonze_Adventure/) | 🟢 Released | 1.0.1 (P011) | Horizontal | Owner-tested; multiplayer not independently verified | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Bonze_Adventure/BonzeAdventure_Pocket.zip) |
| [Capcom CPS III](../CPS3/) | 🟢 Released | 1.0.0 (P1285) | Horizontal | All six CPS III games in one core, including Street Fighter III: 3rd Strike, with the full six-button layout. | [Download](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/CPS3/CPS3_Pocket.zip) |
| [Chack'n Pop](../Chack_n_Pop/) | 🟢 Released | B01 | Horizontal | Multiplayer not independently verified on Pocket | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Chack_n_Pop/ChacknPop_Pocket.zip) |
| [Chase H.Q.](../Chase_HQ/) | Released | 1.0.0 | Horizontal | Owner-tested build; 1.0.0 adds only a new button layout; 651 game-clock paths miss the slow corner (worst -3.68 ns); SDRAM pins pass; Dock not supported; high scores not saved | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Chase_HQ/ChaseHQ_Pocket.zip) |
| [Diamond Run](../Diamond_Run/) | Released | 1.0.0 (P001) | Horizontal | Owner-tested; timing passed; Dock and alternate-player operation not independently verified | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Diamond_Run/Diamond_Run_Pocket.zip) |
| [Diver Boy](../Diver_Boy/) | Released | 1.0.0 (P001) | Horizontal | Owner-tested P001; internal timing passes at four corners, +0.863 ns worst setup slack; memory timing uses assumed board delays; Dock and player 2 not verified; high scores are not saved | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Diver_Boy/DiverBoy_Pocket.zip) |
| [Dooyong Arcade](../Dooyong_Arcade/) | Released | 1.0.1 (P004) | Horizontal and vertical | Owner-tested; formal timing failed (-10.791 ns); Dock/multiplayer not independently verified | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Dooyong_Arcade/Dooyong_Arcade_Pocket.zip) |
| [Dragon Gun](../Dragon_Gun/) | Released | 1.0.0 (Q205) | Horizontal | Owner-tested; four internal timing corners pass. Detailed board/region checklist not independently recorded. | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Dragon_Gun/Dragon_Gun_Pocket.zip) |
| [Dyger](../Dyger/) | Released | 1.0.0 | Vertical (ROT270) | Owner-tested; substituted PROMs | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Dyger/Dyger_Pocket.zip) |
| [EXPRO-02 Arcade Collection](../Fantasia/) | 🟢 Released | 1.0.0 (P037) | Horizontal and vertical | 34 profiles; native builder and real-MAME MRA+EXP2 parity 34/34; 34 offline MRA recipes; no ROMs; owner-tested on Pocket; known issue: Fantasia CONTINUE text upside down | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Fantasia/EXPRO02_Pocket.zip) |
| [Galaxian Hardware](../Galaxian_Hardware/) | Released | 1.0.1 (P117, branding only) | Vertical | Owner-tested; 23/23 exact-ROM simulated startup; Dock not separately verified | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Galaxian_Hardware/Galaxian_Hardware_Pocket.zip) |
| [Gals Panic II](../Gals_Panic_II/) | Released | 1.0.0 | Vertical | Known issues: percentage can be wrong; some backgrounds fail to load; timing not closed, crashes possible; Dock and player 2 not verified | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Gals_Panic_II/GalsPanicII_Pocket.zip) |
| [Gorf](../Gorf/) | Released | 1.1.0 (B02) | Vertical | Owner-tested with speech; multiplayer not independently verified | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Gorf/Gorf_Pocket.zip) |
| [Great 1000 Miles Rally 2](../Great_1000_Miles_Rally_2/) | Released | 1.0.1 (B01/P001) | Horizontal | Owner-tested; Dock/multiplayer not independently verified | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Great_1000_Miles_Rally_2/Great1000MilesRally2_Pocket.zip) |
| [Irem M62](../Irem_M62/) | Released | 1.0.2 (P014) | Horizontal and vertical | Owner-tested; multiplayer and Dock not independently verified | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Irem_M62/IremM62_Pocket.zip) |
| [Irem M72](../IremM72/) | Released | 1.0.0 | Horizontal and vertical | Owner-tested; timing passes (+1.493 ns worst setup slack); not every set individually verified; high scores are not saved; no DIP switch menu; Dock and player 2 not verified | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/IremM72/IremM72_Pocket.zip) |
| [Krull](../Krull/) | Released | 1.0.0 (P020) | Vertical | Owner-tested; Dock and multiplayer not independently verified | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Krull/Krull_Pocket.zip) |
| [Kyugo Arcade Collection](../Kyugo_Arcade_Collection/) | Released | 1.0.1 (P001) | Mixed | Owner-tested P001; 76/76 timing checks passed, minimum slack +0.118 ns; Dock and multiplayer not independently verified. | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Kyugo_Arcade_Collection/Kyugo_Arcade_Collection_Pocket.zip) |
| [Locked 'n Loaded](../Locked_n_Loaded/) | Released | 1.0.0 (L002) | Horizontal | Owner accepted L002 for release; four internal timing corners pass. Detailed two-player, Dock and external-interface checks not independently logged. | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Locked_n_Loaded/Locked_n_Loaded_Pocket.zip) |
| [Mach Breakers](../Mach_Breakers/) | Released | 1.0.0 (P001) | Horizontal | Owner-tested P001; internal timing passes at four corners, +0.200 ns worst setup slack; memory timing uses assumed board delays; Dock and extra players not verified; high scores and settings are not saved | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Mach_Breakers/MachBreakers_Pocket.zip) |
| [Meikyū Jima](../Meikyu_Jima/) | Released | 1.0.0 (B01/P004) | Horizontal | Owner-tested P004; timing passed; Dock/alternate-player operation not independently verified | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Meikyu_Jima/MeikyuJima_Pocket.zip) |
| [Mr. Do!](../Mr_Do/) | Released | 1.0.0 (P014) | Vertical | Owner-tested; formal timing closure outstanding; Dock/multiplayer not independently verified | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Mr_Do/MrDo_Pocket.zip) |
| [Mug Smashers](../Mug_Smashers/) | 🟢 Released | 1.0.0 (P012) | Horizontal | Owner-tested; multiplayer not independently verified | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Mug_Smashers/MugSmashers_Pocket.zip) |
| [Mysterious Stones](../Mysterious_Stones/) | Released | 1.0.0 (P001) | Portrait | Owner-tested; multiplayer and Dock not independently verified | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Mysterious_Stones/MysteriousStones_Pocket.zip) |
| [Namco System 1 Multicore](../NamcoSystem1/) | Released | 1.0.0 | Horizontal and vertical | Owner-tested; timing passes (+0.650 ns worst setup slack); not every set individually verified; no pause; high scores are not saved; games use their default DIP settings; Dock and player 2 not verified | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/NamcoSystem1/NamcoSystem1_Pocket.zip) |
| [Nintendo 8080 Arcade Collection](../Nintendo_8080/) | Released | 1.0.1 (P008) | Vertical | Owner-tested; Dock and multiplayer not independently verified | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Nintendo_8080/Nintendo8080_Pocket.zip) |
| [Nintendo VS. System](../NintendoVS/) | Released | 1.0.0 | Horizontal | Owner-tested; timing passes (+1.062 ns worst setup slack); not every set individually verified; no save file, so high scores are not kept; no DIP switch menu; Dock and player 2 not verified; two-screen sets and Vs. Platoon are not supported | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/NintendoVS/NintendoVS_Pocket.zip) |
| [Pack 'n Bang Bang](../Pack_n_Bang_Bang/) | 🟢 Released | B02 (1.0.1) | Vertical (original ROT90) | Original arcade supports 2; Pocket not verified | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Pack_n_Bang_Bang/PackNBangBang_Pocket.zip) |
| [Puckman Multi](../Puckman_Multi/) | Released | 1.1.1 | Per game | Owner-tested on Pocket including Ms. Pac-Man; other sets not individually verified; internal timing passes, +0.121 ns worst slack; external I/O unconstrained; Dock, player 2 and non-vertical rotation not verified; fixed DIP settings | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Puckman_Multi/Puckman_Multi_Pocket.zip) |
| [Qix](../Qix/) | Released | 1.0.0 (P015) | Vertical | Owner-tested P015; reported minimum internal timing slack +0.151 ns; Dock, multiplayer and persistent NVRAM not independently verified. | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Qix/Qix_Pocket.zip) |
| [Sega System 1 / 2](../Sega_System_1_2/) | Released | 1.0.1 (P001) | Varies by title | Owner smoke test passed; full catalogue and multiplayer unverified | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Sega_System_1_2/SegaSystem12_Pocket.zip) |
| [Sega System 16](../Sega_System_16/) | Released | 1.0.0 | Horizontal and vertical | Owner-tested; timing passes (+0.366 ns worst setup slack); not every set individually verified; high scores are not saved; no DIP switch menu; Dock and player 2 not verified | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Sega_System_16/SegaSystem16_Pocket.zip) |
| [Sega System E Arcade Multi](../Sega_System_E/) | Released | 1.0.1 (P003) | Horizontal and vertical | Owner-tested; multiplayer and Dock not independently verified | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Sega_System_E/Sega_System_E_Pocket.zip) |
| [Seicross Arcade Multi](../Seicross/) | Released | 1.0.2 (P001) | Horizontal and vertical | Five selectable sets including Sector Zone and Radical Radial (Japan); owner-tested; multiplayer and Dock not independently verified | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Seicross/Seicross_Pocket.zip) |
| [Seta 68K Arcade Collection](../Seta_68K/) | Released | 1.0.1 (P069R) | Mixed horizontal/vertical | Timing closed; owner-tested Pocket; Dock not independently verified | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Seta_68K/Seta_68K_Arcade_Collection_Pocket.zip) |
| [Solomon's Key](../Solomons_Key/) | Released | 1.0.0 (P002) | Horizontal | Owner-tested; timing unqualified; multiplayer not independently verified | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Solomons_Key/SolomonsKey_Pocket.zip) |
| [Space Gun](../Space_Gun/) | Released | 1.0.0 (P077) | Horizontal | Owner-tested P077; timing passes at four corners, +0.424 ns worst setup slack, with assumed board delays; 27 ports unconstrained; Dock, player 2 and saved calibration not verified | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Space_Gun/SpaceGun_Pocket.zip) |
| [Sunsoft Arcade Collection](../Sunsoft_Arcade_Collection/) | Released | 1.0.1 (P004) | Horizontal 240 x 224 | Owner-tested; seven titles; Pettan Pyuu HLE provisional; Dock/multiplayer not independently verified | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Sunsoft_Arcade_Collection/SunsoftArcadeCollection_Pocket.zip) |
| [Taito F2 Arcade Collection](../Taito_F2/) | Released | 1.0.1 (P101) | Horizontal and vertical | Owner-tested P101; timing and fitted sprite audit passed; Dock/multiplayer not separately verified | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Taito_F2/Taito_F2_Pocket.zip) |
| [Taito L System](../Taito_L_System/) | Released | 1.0.0 (P005) | Horizontal and vertical | Owner-tested; formal timing closure outstanding; Dock/multiplayer not independently verified | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Taito_L_System/Taito_L_System_Pocket.zip) |
| [Technos 6809](../Technos6809/) | Released | 1.0.0 | Horizontal and vertical | Owner-tested; timing passes (+0.319 ns worst setup slack); not every set individually verified; no pause; high scores are not saved; DIP switches are raw bit flips; Dock and player 2 not verified | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Technos6809/Technos6809_Pocket.zip) |
| [The Berlin Wall](../The_Berlin_Wall/) | 🟢 Released | 1.0.0 (B01/P013) | Horizontal | Owner-tested; multiplayer not independently verified | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/The_Berlin_Wall/BerlinWall_Pocket.zip) |
| [The Outfoxies](../The_Outfoxies/) | Released | 1.0.0 (P001) | Horizontal | Owner-tested P001; internal timing passes at four corners, +0.091 ns worst setup slack; memory timing uses assumed board delays; Dock and extra players not verified; high scores and settings are not saved | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/The_Outfoxies/Outfoxies_Pocket.zip) |
| [Toaplan 68k Multicore](../Toaplan68K/) | Released | 1.0.0 | Horizontal and vertical | Owner-tested; timing passes (+0.446 ns worst setup slack); not every set individually verified; high scores are not saved; no DIP switch menu; Dock and player 2 not verified | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Toaplan68K/Toaplan68K_Pocket.zip) |
| [Toki](../Toki/) | 🟢 Released | P024 (0.24.4) | Horizontal | Owner-tested baseline; multiplayer not qualified | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Toki/Toki_Pocket.zip) |
| [Turtle Ship](../Turtle_Ship/) | 🟢 Released | B01 | Horizontal | Multiplayer not independently verified on Pocket | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Turtle_Ship/TurtleShip_Pocket.zip) |
| [Universal Do! Castle Family](../Mr_Do_Castle_Family/) | Released | 1.0.0 (B01/P005) | Per-title portrait/landscape | Owner-tested; multiplayer and Dock not independently verified | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Mr_Do_Castle_Family/DoCastleFamily_Pocket.zip) |
| [UPL Arcade Collection](../UPL_Arcade_Collection/) | Released | 1.0.0 (P010) | Horizontal and vertical | Owner-tested; 16-set ROM loading and simulation passed; timing passed; Dock not separately verified | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/UPL_Arcade_Collection/UPL_Arcade_Collection_Pocket.zip) |
| [Wizard of Wor](../Wizard_of_Wor/) | Released | 1.0.0 (P017) | Horizontal | Owner-tested; timing passed; Dock and multiplayer not independently verified | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Wizard_of_Wor/WizardOfWor_Pocket.zip) |
| [Zero Team USA](../Zero_Team_USA/) | Released | 0.1.0 (P011ZA) | Horizontal | Owner-tested on Pocket; Dock and multiplayer not independently verified | [ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Zero_Team_USA/ZeroTeamUSA_Pocket.zip) |

## Development and experimental

<!-- catalogue:status:development -->
| Core | Status | Published version | Original display | Multiplayer notes | Download |
| --- | --- | --- | --- | --- | --- |
| [Primal Rage II](../Primal_Rage_II/) | 🟠 In development — experimental preview | P083 (0.83.0-experimental) | Horizontal | Experimental; animation, sound and background faults remain | [Experimental ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Primal_Rage_II/PrimalRageII_Pocket.zip) |

> **Released** means a public installable package, not a promise that every feature or configuration is fully qualified. B.Rap Boys M15 retains the documented timing qualification caveat. Original arcade orientation and multiplayer do not automatically imply equivalent Pocket options.

## ROM Builder and controls

**Menu artwork** · The December 12 artwork update for Irem M62, Mr. Do!, Nintendo 8080, Sega System E, Sunsoft and Taito L preserves all six tested bitstreams. The compatibility notes above still apply. [Update the picture without rebuilding your ROMs](ROM_BUILDER_GUIDE.md#pocket-menu-artwork).

All public packages omit game ROMs. Use the included builder where provided and supply your own compatible ROM archives. See the [illustrated ROM Builder guide](ROM_BUILDER_GUIDE.md).

### Released — ROM requirements

<!-- catalogue:rom:released -->
| Core | Input archive | Control reference | ROM Builder |
| --- | --- | --- | --- |
| [Asuka Shoot 'em Up Collection](../Asuka_and_Asuka/) |asuka.zip, earthjkr.zip, galmedes.zip, asukaj.zip, mofflott.zip | [Guide](../Asuka_and_Asuka/README.md) | Included; [setup](ROM_BUILDER_GUIDE.md) |
| [B.Rap Boys](../B_Rap_Boys/) | `brapboys.zip (World)` | [Guide](../B_Rap_Boys/README.md) | Included; [setup](ROM_BUILDER_GUIDE.md) |
| [Blood Warrior](../Blood_Warrior/) | `bloodwar.zip`, `oedfight.zip` (parent `bloodwar.zip` if needed) | [Guide](../Blood_Warrior/README.md) | Included; [setup](ROM_BUILDER_GUIDE.md) |
| [Bonk's Adventure](../Bonks_Adventure/) | `bonkadv.zip` (World) | [Guide](../Bonks_Adventure/README.md) | Included; [setup](ROM_BUILDER_GUIDE.md) |
| [Bonze Adventure](../Bonze_Adventure/) |`bonzeadv.zip` and `cchip.zip`, jigkmgri.zip | [Guide](../Bonze_Adventure/README.md) | Included; [setup](ROM_BUILDER_GUIDE.md) |
| [Capcom CPS III](../CPS3/) | `MAME 0.289` | [Guide](../CPS3/README.md) | Windows GUI and public Pocket Manager |
| [Chack'n Pop](../Chack_n_Pop/) | `chaknpop.zip` | [Guide](../Chack_n_Pop/README.md) | Included; [setup](ROM_BUILDER_GUIDE.md) |
| [Chase H.Q.](../Chase_HQ/) | chasehq.zip | [ROM Builder](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Chase_HQ/BAZSET_ChaseHQ_ROM_Builder.exe) · [MRAs](../Chase_HQ/mra/README.md) | Assets/chasehq/common/ |
| [Diamond Run](../Diamond_Run/) | `diamrun.zip` | [Guide](../Diamond_Run/README.md) | Included Windows GUI; [setup](ROM_BUILDER_GUIDE.md) |
| [Diver Boy](../Diver_Boy/) | diverboy.zip | [ROM Builder](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Diver_Boy/BAZSET_DiverBoy_ROM_Builder.exe) · [MRAs](../Diver_Boy/mra/README.md) | Assets/diverboy/common/ |
| [Dooyong Arcade](../Dooyong_Arcade/) | 25 MAME 0.289 variants, see game guide | [Guide](../Dooyong_Arcade/README.md) | Included Windows GUI; [setup](ROM_BUILDER_GUIDE.md) |
| [Dragon Gun](../Dragon_Gun/) | US/Japan authenticated DGR2 | [Guide](../Dragon_Gun/ROM_BUILDER_GUIDE.md) | Windows GUI; builder-only MRA (custom preprocessing required) |
| [Dyger](../Dyger/) | dyger.zip, turtship.zip | [Guide](../Dyger/README.md) | Included Windows GUI; [setup](ROM_BUILDER_GUIDE.md) |
| [EXPRO-02 Arcade Collection](../Fantasia/) | 34 B96 source recipes; user-owned MAME ZIPs; missw02 exact u81/u80 CRCs verified | [Guide](../Fantasia/README.md) / [MRA + EXP2 recipes](../Fantasia/mra/README.md) | Native Windows GUI and pinned mra-tools-c/EXP2 wrapper real-MAME parity 34/34 |
| [Galaxian Hardware](../Galaxian_Hardware/) | 23 selectable sets (21 named titles); [exact set list](../Galaxian_Hardware/#games) | [Controls](../Galaxian_Hardware/#play-controls) | Included Windows GUI; [setup](ROM_BUILDER_GUIDE.md) |
| [Gals Panic II](../Gals_Panic_II/) | Parent / regional MAME archives | [ROM Builder](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Gals_Panic_II/BAZSET_GP2_Pocket_ROM_Builder_P024_Memguard_InstallSafe.exe) · [MRAs](../Gals_Panic_II/mra/README.md) | Assets/gp2_bazset/common/ |
| [Gorf](../Gorf/) | `gorf.zip` (World, 8 chips) and `votrsc01.zip` (sc01.bin) | [Guide](../Gorf/README.md) | Included Windows GUI; Python fallback; [setup](ROM_BUILDER_GUIDE.md) |
| [Great 1000 Miles Rally 2](../Great_1000_Miles_Rally_2/) |gtmr2.zip (gtmr2a merged), gtmr2u.zip | [Guide](../Great_1000_Miles_Rally_2/README.md) | Included native Windows GUI; [setup](ROM_BUILDER_GUIDE.md) |
| [Irem M62](../Irem_M62/) |ldrun.zip, ldrun2.zip, ldrun3.zip, ldrun4.zip, kungfum.zip, horizon.zip, battroad.zip, kidniki.zip, spelunkr.zip, spelunk2.zip, youjyudn.zip, spartanx.zip, spelunkrj.zip, ldrun3jc.zip, yanchamr.zip | [Guide](../Irem_M62/README.md) | Included Windows GUI; [setup](ROM_BUILDER_GUIDE.md) |
| [Irem M72](../IremM72/) | 49 sets, see game guide | [ROM Builder](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/IremM72/BAZSET_IremM72_ROM_Builder.exe) · [MRAs](../IremM72/mra/README.md) | Assets/irem_m72/common/ |
| [Krull](../Krull/) | krull.zip | [Guide](../Krull/README.md) | Included Windows GUI; [setup](ROM_BUILDER_GUIDE.md) |
| [Kyugo Arcade Collection](../Kyugo_Arcade_Collection/) | airwolf.zip, flashgal.zip, gyrodine.zip, legend.zip, repulse.zip, srdmissn.zip | [ROM Builder](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Kyugo_Arcade_Collection/BAZSET_Kyugo_ROM_Builder.exe) · [MRAs](../Kyugo_Arcade_Collection/mra/README.md) | Assets/kyugo/common/ |
| [Locked 'n Loaded](../Locked_n_Loaded/) | `lockloadu.zip` (US; merged parent `lockload.zip` where required) | [Guide](../Locked_n_Loaded/ROM_BUILDER_GUIDE.md) | Windows GUI; LNL1 builder required (MRA raw reference only) |
| [Mach Breakers](../Mach_Breakers/) | machbrkr.zip + namcoc75.zip | [ROM Builder](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Mach_Breakers/BAZSET_MachBreakers_ROM_Builder.exe) · [MRAs](../Mach_Breakers/mra/README.md) | Assets/machbreakers/common/ |
| [Meikyū Jima](../Meikyu_Jima/) | kikcubic.zip (Japan) | [Guide](../Meikyu_Jima/#play-controls) | Included Windows GUI; [setup](ROM_BUILDER_GUIDE.md) |
| [Mr. Do!](../Mr_Do/) | mrdo.zip | [Guide](../Mr_Do/README.md) | Included Windows GUI; [setup](ROM_BUILDER_GUIDE.md) |
| [Mug Smashers](../Mug_Smashers/) | `mugsmash.zip` | [Guide](../Mug_Smashers/README.md) | Included; [setup](ROM_BUILDER_GUIDE.md) |
| [Mysterious Stones](../Mysterious_Stones/) | mystston.zip / myststono.zip / myststonoi.zip | [Guide](../Mysterious_Stones/README.md) | Included Windows GUI; [setup](ROM_BUILDER_GUIDE.md) |
| [Namco System 1 Multicore](../NamcoSystem1/) | 51 sets, see game guide | [ROM Builder](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/NamcoSystem1/BAZSET_NamcoSystem1_ROM_Builder.exe) · [MRAs](../NamcoSystem1/mra/README.md) | Assets/namcos1/common/ |
| [Nintendo 8080 Arcade Collection](../Nintendo_8080/) |sheriff.zip, spacefev.zip, highsplt.zip, spacelnc.zip, helifire.zip, bandido.zip | [Guide](../Nintendo_8080/README.md) | Included Windows GUI; [setup](ROM_BUILDER_GUIDE.md) |
| [Nintendo VS. System](../NintendoVS/) | 28 sets, see game guide | [ROM Builder](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/NintendoVS/BAZSET_NintendoVS_ROM_Builder.exe) · [MRAs](../NintendoVS/mra/README.md) | Assets/nintendovs/common/ |
| [Pack 'n Bang Bang](../Pack_n_Bang_Bang/) | `packbang.zip` | [Guide](../Pack_n_Bang_Bang/README.md) | Included; [setup](ROM_BUILDER_GUIDE.md) |
| [Puckman Multi](../Puckman_Multi/) | Your MAME sets (see guide) | [ROM Builder](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Puckman_Multi/BAZSET_PuckmanMulti_ROM_Builder.exe) · [MRAs](../Puckman_Multi/mra/README.md) | Assets/pacman_bf/common/roms/ |
| [Qix](../Qix/) | qix.zip | [ROM Builder](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Qix/BAZSET_Qix_ROM_Builder.exe) · [MRAs](../Qix/mra/README.md) | Assets/qix/common/ |
| [Sega System 1 / 2](../Sega_System_1_2/) | [59 game/version profiles](../Sega_System_1_2/#game-and-mame-rom-catalogue) | [Game guide](../Sega_System_1_2/) | Native batch builder and ROM preflight included |
| [Sega System 16](../Sega_System_16/) | 174 sets, see game guide | [ROM Builder](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Sega_System_16/BAZSET_SegaSystem16_ROM_Builder.exe) · [MRAs](../Sega_System_16/mra/README.md) | Assets/segas16/common/ |
| [Sega System E Arcade Multi](../Sega_System_E/) |fantzn2.zip, hangonjr.zip, megrescu.zip, opaopa.zip, ridleofp.zip, slapshtr.zip, tetrisse.zip, transfrm.zip, astrofl.zip | [Guide](../Sega_System_E/README.md) | Included Windows GUI; [setup](ROM_BUILDER_GUIDE.md) |
| [Seicross Arcade Multi](../Seicross/) |seicross.zip, friskyt.zip, radrad.zip, sectrzon.zip, radradj.zip | [Guide](../Seicross/README.md) | Included Windows GUI; [setup](ROM_BUILDER_GUIDE.md) |
| [Seta 68K Arcade Collection](../Seta_68K/) | 27 primary MAME sets; [game list](../Seta_68K/#planned-game-targets) | [Controls](../Seta_68K/#play-controls) | [ROM Builder and MRA](../Seta_68K/mra/) |
| [Solomon's Key](../Solomons_Key/) | solomon.zip (arcade) | [Guide](../Solomons_Key/README.md) | Included Windows GUI; [setup](ROM_BUILDER_GUIDE.md) |
| [Space Gun](../Space_Gun/) | spacegun.zip | [ROM Builder](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Space_Gun/BAZSET_SpaceGun_ROM_Builder.exe) · [MRAs](../Space_Gun/mra/README.md) | Assets/spacegun/common/ |
| [Sunsoft Arcade Collection](../Sunsoft_Arcade_Collection/) | ikki.zip, markham.zip, strnskil.zip, banbam.zip, farmer.zip, guiness.zip, pettanp.zip | [Guide](../Sunsoft_Arcade_Collection/README.md) | Included Windows GUI; [setup](ROM_BUILDER_GUIDE.md) |
| [Taito F2 Arcade Collection](../Taito_F2/) |26 primary MAME archives, cameltryj.zip, dinorexj.zip, dondokodj.zip, driftoutj.zip, euroch92j.zip, finalbj.zip, htherou.zip, runark.zip, gunfrontj.zip, mizubaku.zip, megablstj.zip, metalbj.zip, pulirulaj.zip, majest12j.zip, ninjakj.zip, thundfoxj.zip | [Game and ROM catalogue](../Taito_F2/#game-and-mame-rom-catalogue) | Included Windows GUI; [setup](ROM_BUILDER_GUIDE.md) |
| [Taito L System](../Taito_L_System/) | 35 MAME 0.289 variants, see game guide | [Guide](../Taito_L_System/README.md) | Included Windows GUI; [setup](ROM_BUILDER_GUIDE.md) |
| [Technos 6809](../Technos6809/) | 36 sets, see game guide | [ROM Builder](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Technos6809/BAZSET_Technos6809_ROM_Builder.exe) · [MRAs](../Technos6809/mra/README.md) | Assets/technos6809/common/ |
| [The Berlin Wall](../The_Berlin_Wall/) | `berlwall.zip` (World) | [Guide](../The_Berlin_Wall/README.md) | Included; [setup](ROM_BUILDER_GUIDE.md) |
| [The Outfoxies](../The_Outfoxies/) | outfxies.zip + namcoc75.zip | [ROM Builder](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/The_Outfoxies/BAZSET_Outfoxies_ROM_Builder.exe) · [MRAs](../The_Outfoxies/mra/README.md) | Assets/outfoxies/common/ |
| [Toaplan 68k Multicore](../Toaplan68K/) | 74 sets, see game guide | [ROM Builder](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Toaplan68K/BAZSET_Toaplan68K_ROM_Builder.exe) · [MRAs](../Toaplan68K/mra/README.md) | Assets/toaplan68k/common/ |
| [Toki](../Toki/) | `toki.zip` / `juju.zip` (parent if needed) | [Guide](../Toki/README.md) | Included; [setup](ROM_BUILDER_GUIDE.md) |
| [Turtle Ship](../Turtle_Ship/) | `turtship.zip`, `turtshipj.zip`, `turtshipk.zip`, `turtshipkn.zip`, `turtshipko.zip` (parent `turtship.zip` if needed) | [Guide](../Turtle_Ship/README.md) | Included; [setup](ROM_BUILDER_GUIDE.md) |
| [Universal Do! Castle Family](../Mr_Do_Castle_Family/) | Nine MAME sets | [Guide](../Mr_Do_Castle_Family/README.md) | Included Windows GUI; [setup](ROM_BUILDER_GUIDE.md) |
| [UPL Arcade Collection](../UPL_Arcade_Collection/) | 16 MAME 0.289 sets; see [game guide](../UPL_Arcade_Collection/README.md) | [Guide](../UPL_Arcade_Collection/README.md) | Included Windows GUI; [setup](ROM_BUILDER_GUIDE.md) |
| [Wizard of Wor](../Wizard_of_Wor/) | `wow.zip` and `votrsc01.zip` | [Guide](../Wizard_of_Wor/README.md) | Included native Windows builder; [setup](ROM_BUILDER_GUIDE.md) |
| [Zero Team USA](../Zero_Team_USA/) | `zeroteam.zip` | [Guide](../Zero_Team_USA/README.md) | Included native Windows builder and MRA; [setup](ROM_BUILDER_GUIDE.md) |

### Development and experimental — ROM requirements

<!-- catalogue:rom:development -->
| Core | Input archive | Control reference | ROM Builder |
| --- | --- | --- | --- |
| [Primal Rage II](../Primal_Rage_II/) | primrag2.zip + coh1000w.zip + primrag2.vhd | [Guide](../Primal_Rage_II/) | Windows GUI in the ZIP |

High-score saving, link play, save states, filters and controller compatibility are **not assumed**. Check the individual game notes for confirmed features.

---

[Browse the Arcade Collection](https://bazset.github.io/OpenFPGA_BAZSET/) · [Report a core bug](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

**Happy Gaming!**


## December 13, 2026 - curated ROM compatibility update

No new FPGA compilation. Every listed new ROM and existing builder entry has passed the Windows conversion hash check. Regional variants are intentionally limited to avoid menu clutter. Rally 1 excluded because it already has an independent Library core.

- **Asuka and Asuka 1.0.2**: Asuka & Asuka (Japan).
- **Bonze Adventure 1.0.1**: Jigoku Meguri (Japan).
- **Great 1000 Miles Rally 2 1.0.1**: Great 1000 Miles Rally 2 (USA).
- **Irem M62 1.0.1**: Spartan X (Japan), Spelunker (Japan), Lode Runner III (Japan).
- **Nintendo 8080 1.0.1**: Bandido.
- **Sega System E 1.0.1**: Astro Flash (Japan).
- **Seicross 1.0.2**: Radical Radial (Japan).
- **Taito F2 1.0.1**: Cameltry (Japan), Dino Rex (Japan), Don Doko Don (Japan), Drift Out (Japan), Euro Champ '92 (Japan), Final Blow (Japan), Hat Trick Hero (USA), Runark (Japan), Gun & Frontier (Japan), Mizubaku Daibouken (Japan), Mega Blast (Japan), Metal Black (Japan), PuLiRuLa (Japan), Majestic Twelve (Japan), The Ninja Kids (Japan), Thunder Fox (Japan).

- Sega System 1 / 2: 1.0.1 (P001), Ninja Princess (Japan) and Seishun Scandal (Japan); 59 game definitions verified.

- Blood Warrior 0.1.1: Oedo Fight (Japan) (oedfight.zip), verified native Windows ROM Builder; unchanged bitstream.

- Irem M62 1.0.2: Kaiketsu Yanchamaru (Japan) (yanchamr.zip), verified native Windows ROM Builder; unchanged bitstream.

- **Asuka Shoot 'em Up Collection 1.0.3**: adds Maze of Flott (Japan) as a bonus game; five verified ROM sets, unchanged P011 bitstream, core identity and approved marquee.
