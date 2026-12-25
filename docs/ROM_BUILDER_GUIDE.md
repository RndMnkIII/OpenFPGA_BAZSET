<div align="center">

<img src="assets/bazset-logo-transparent.png" alt="BAZSET" width="210">

# Pocket ROM Builder — Quick Start Guide

**From your own arcade ROM ZIP to playing on Analogue Pocket.**

[![Arcade catalogue](https://img.shields.io/badge/BACK-Arcade_catalogue-395f9f?style=for-the-badge)](../README.md)

</div>

---

## 🕹️ What you'll need

- An Analogue Pocket set up for openFPGA.
- A compatible SD card and a way to read it on your computer.
- The BAZSET Pocket core ZIP for the game you want to play.
- Your own lawfully obtained, complete arcade ROM ZIP for that game.
- A Windows PC for the included Windows ROM Builder. B.Rap Boys also has a portable Python option for macOS and Linux (native macOS GUI testing is outstanding).

> **You do not need Quartus, an FPGA development toolkit, or an installation of MAME to use a precompiled core.** The BAZSET ROM Builder checks and prepares your own ROMs; it does not provide or download arcade game ROMs.

## 1️⃣ Download the game core

Check the [compatibility dashboard](COMPATIBILITY.md) for your game’s build and original display. A project marked **Awaiting permission** has no public package yet.

Open the [arcade catalogue](../README.md) and choose an available game. Click its **Download** button to obtain the compiled Pocket ZIP.

Extract the ZIP on your computer. Copy the `Cores`, `Platforms` and `Assets` folders to the **root of your Pocket SD card**, merging folders where necessary. Preserve any existing ROMs and saves. Copy other included installation folders (such as `Presets`) if present.

Keep the ROM Builder program on your computer. It is not an Analogue Pocket app.

### Pocket menu artwork

A fresh install includes the menu picture when you copy the full `Platforms` folder. To refresh just the picture on an existing installation, open the new ZIP and copy the file below to the same path at the root of your SD card. Back up any custom picture first.

| Core | File inside the ZIP | 521 × 165 preview |
| --- | --- | --- |
| [Wizard of Wor](../Wizard_of_Wor/) | `Platforms/_images/wizardofwor.bin` | [View](assets/marquees/wizardofwor.png) |
| [Locked 'n Loaded](../Locked_n_Loaded/) | `Platforms/_images/lockloadu.bin` | [View](assets/marquees/lockloadu.png) |
| [Zero Team USA](../Zero_Team_USA/) | `Platforms/_images/zeroteamusa.bin` | [View](assets/marquees/zeroteamusa.png) |
| [Taito F2 Arcade Collection](../Taito_F2/) | `Platforms/_images/taitof2.bin` | [View](assets/marquees/taitof2.png) |
| [Galaxian Hardware](../Galaxian_Hardware/) | `Platforms/_images/galaxianhw.bin` | [View](assets/marquees/galaxianhw.png) |
| [Puckman Multi](../Puckman_Multi/) | `Platforms/_images/pacman_bf.bin` | [View](assets/marquees/pacman_bf.png) |
| [Chase H.Q.](../Chase_HQ/) | `Platforms/_images/chasehq.bin` | [View](assets/marquees/chasehq.png) |
| [Space Gun](../Space_Gun/) | `Platforms/_images/spacegun.bin` | [View](assets/marquees/spacegun.png) |
| [The Outfoxies](../The_Outfoxies/) | `Platforms/_images/outfoxies.bin` | [View](assets/marquees/outfoxies.png) |
| [Mach Breakers](../Mach_Breakers/) | `Platforms/_images/machbreakers.bin` | [View](assets/marquees/machbreakers.png) |
| [Diver Boy](../Diver_Boy/) | `Platforms/_images/diverboy.bin` | [View](assets/marquees/diverboy.png) |
| [Qix](../Qix/) | `Platforms/_images/qix.bin` | [View](assets/marquees/qix.png) |
| [Namco System 1 Multicore](../NamcoSystem1/) | `Platforms/_images/namcos1.bin` | [View](assets/marquees/namcos1.png) |
| [Sega System 16](../Sega_System_16/) | `Platforms/_images/segas16.bin` | [View](assets/marquees/segas16.png) |
| [Toaplan 68k Multicore](../Toaplan68K/) | `Platforms/_images/toaplan68k.bin` | [View](assets/marquees/toaplan68k.png) |
| [Nintendo VS. System](../NintendoVS/) | `Platforms/_images/nintendovs.bin` | [View](assets/marquees/nintendovs.png) |
| [Irem M72](../IremM72/) | `Platforms/_images/irem_m72.bin` | [View](assets/marquees/irem_m72.png) |
| [Technos 6809](../Technos6809/) | `Platforms/_images/technos6809.bin` | [View](assets/marquees/technos6809.png) |
| [Kyugo Arcade Collection](../Kyugo_Arcade_Collection/) | `Platforms/_images/kyugo.bin` | [View](assets/marquees/kyugo.png) |
| [UPL Arcade Collection](../UPL_Arcade_Collection/) | `Platforms/_images/uplarcade.bin` | [View](assets/marquees/uplarcade.png) |
| [Diamond Run](../Diamond_Run/) | `Platforms/_images/diamrun.bin` | [View](assets/marquees/diamrun.png) |
| [Dooyong Arcade](../Dooyong_Arcade/) | `Platforms/_images/dooyong.bin` | [View](assets/marquees/dooyong.png) |
| [Irem M62](../Irem_M62/) | `Platforms/_images/iremm62.bin` | [View](assets/marquees/iremm62.png) |
| [Meikyū Jima](../Meikyu_Jima/) | <code>Platforms/_images/meikyujima.bin</code> | [View](assets/marquees/meikyujima.png) |
| [Mr. Do!](../Mr_Do/) | `Platforms/_images/mrdo.bin` | [View](assets/marquees/mrdo.png) |
| [Nintendo 8080 Arcade Collection](../Nintendo_8080/) | `Platforms/_images/nintendo8080.bin` | [View](assets/marquees/nintendo8080.png) |
| [Sega System E Arcade Multi](../Sega_System_E/) | `Platforms/_images/segasysteme.bin` | [View](assets/marquees/segasysteme.png) |
| [Sunsoft Arcade Collection](../Sunsoft_Arcade_Collection/) | `Platforms/_images/ikkisunsoft.bin` | [View](assets/marquees/ikkisunsoft.png) |
| [Taito L System](../Taito_L_System/) | `Platforms/_images/taitol.bin` | [View](assets/marquees/taitol.png) |

Pocket reads the grayscale `.bin` file. The colour banners and PNG previews are for browsing. You can leave your installed cores, game files and saves in place.

## Alternative: offline MRA conversion

For releases with a `mra/` folder, an independent standalone MRA converter can assemble your own ROM archives without using the Windows GUI. Start at the [MRA coverage and compatibility index](MRA_COVERAGE.md), then follow the core-specific instructions for exact input ZIPs, output filename, asset path and checksum. Some custom Pocket ROM formats require the existing BAZSET builder; each exception is explained in the core's MRA README. Synthetic-tested recipes are review candidates until real local ROM parity is recorded. The normal GUI installation method below remains supported.

## 2️⃣ Run the BAZSET ROM Builder

Find the included ROM Builder executable in the extracted package and double-click it.

<img src="assets/rom-builder-quickstart.svg" alt="Illustrated guide showing the game version, ZIP selector, SD root, and verify button" width="900">

*Illustration of the shared BAZSET workflow, not an exact screenshot. The number of fields varies by game and builder version.*

- **Choose your game version** (when offered). Select the variant matching your arcade archive.
- Click **Choose ZIP** (or **Find in folder** where available) and select your original arcade MAME-format ZIP, such as `chaknpop.zip`.
- Under **Choose an output / Pocket SD root**, click **Browse** and select the root of your SD card, such as `E:\`. Your drive letter may be different.
- Click **VERIFY & BUILD ROM**.

> Select the arcade ROM ZIP as the input — **not** the downloaded BAZSET core ZIP. The builder handles the game-specific file arrangement automatically. Don't rename an archive or unzip its contents to try to bypass verification.

## 3️⃣ For Blood Warrior and B.Rap Boys: one extra step

These games need two compatible MAME C++ source references to generate their special runtime initialization data from your own ROM.

On the first run, the builder asks permission to download the references from the official pinned MAME GitHub repository.

1. Review the request and choose **Yes** if you want the automatic process.
2. The builder checks each reference before caching it. The reference paths should populate automatically.
3. Select your own game ZIP and the SD root, then click **VERIFY & BUILD ROM**.

If you choose **No**, nothing is downloaded. You can use **Browse** on the reference fields and select compatible local files instead. A verified cache can be reused offline. Neither builder downloads or uploads your arcade ROM archive.

- [B.Rap Boys detailed ROM Builder instructions](../B_Rap_Boys/tools/rom_builder/README.txt)
- [Blood Warrior detailed ROM Builder instructions](../Blood_Warrior/tools/rom_builder/START_HERE.txt)

## 4️⃣ Check the result

Wait for the verification/build process to finish without errors. Look for the success message and the generated `.rom` path; use **Open output** if available.

For example, Chack'n Pop should look like this on a Windows SD card mounted as `E:\`:

```text
E:\
├── Assets
│   └── chaknpop
│       └── common
│           └── chaknpop.rom
├── Cores
│   └── bazset.ChacknPop
└── Platforms
```

Notice that `Assets`, `Cores`, and `Platforms` are at the same level. Do **not** choose the `Assets` or `common` folder as the builder's destination — choose the SD root. The builder creates the correct subfolders.

You can also build to an empty staging folder on your PC first, then copy the generated `Assets` folder to the SD root.

## 5️⃣ Play!

1. Safely eject the SD card from the computer.
2. Insert it into your Pocket.
3. Open the **openFPGA** menu, navigate to the arcade core, and select the matching game asset/variant when prompted.
4. Enjoy!

---

## 📋 Which ROM file do I need?

These are the confirmed asset paths for the regular public BAZSET Pocket packages. Use the exact builder supplied with the matching core version.

| Core / current package | Your original ZIP(s) | Generated asset (relative to SD root) |
| --- | --- | --- |
| [Asuka Shoot ’em Up Collection](../Asuka_and_Asuka/) — 1.0.3 | `asuka.zip`<br>`earthjkr.zip`<br>`galmedes.zip`<br>`asukaj.zip` + `asuka.zip`<br>`mofflott.zip` | `Assets/asuka/common/Asuka & Asuka (World).rom`<br>`Assets/asuka/common/Earth Joker.rom`<br>`Assets/asuka/common/Galmedes.rom`<br>`Assets/asuka/common/Asuka & Asuka (Japan).rom`<br>`Assets/asuka/common/Maze of Flott.rom` |
| [B.Rap Boys](../B_Rap_Boys/) — 0.1.0-m15 | `brapboys.zip` | `Assets/brapboys/common/brapboys.rom` |
| [Blood Warrior](../Blood_Warrior/) — 0.1.1 | `bloodwar.zip`<br>`oedfight.zip` + `bloodwar.zip` | `Assets/bloodwar/common/Blood Warrior (World).rom`<br>`Assets/bloodwar/common/Oedo Fight (Japan).rom` |
| [Bonk's Adventure](../Bonks_Adventure/) — 1.0.0 | `bonkadv.zip` | `Assets/bonkadv/common/bonkadv.rom` |
| [Bonze Adventure](../Bonze_Adventure/) — 1.0.1 | `bonzeadv.zip` + `cchip.zip`<br>`jigkmgri.zip` + `bonzeadv.zip` + `cchip.zip` | `Assets/bonzeadv/common/Bonze Adventure (World).rom`<br>`Assets/bonzeadv/common/Jigoku Meguri (Japan).rom` |
| [Chack'n Pop](../Chack_n_Pop/) — B01 | `chaknpop.zip` | `Assets/chaknpop/common/chaknpop.rom` |
| [Chase H.Q.](../Chase_HQ/) — 1.0.0 | `chasehq.zip` | `Assets/chasehq/common/chasehq.rom` |
| [Diamond Run](../Diamond_Run/) — 1.0.0 | `diamrun.zip` | `Assets/diamrun/common/diamrun.rom` |
| [Dooyong Arcade](../Dooyong_Arcade/) — 1.0.0 | [25 selectable sets — matching archives](../Dooyong_Arcade/README.md) | `Assets/dooyong/bazset.Dooyong/roms/` — use the builder’s exact generated filenames |
| [Dragon Gun](../Dragon_Gun/) - 1.0.0 | [US and Japan DGR2 builder](../Dragon_Gun/ROM_BUILDER_GUIDE.md) | Assets/dragngun/bazset.DragonGun/ - exact .rom files |
| [Locked 'n Loaded](../Locked_n_Loaded/) - 1.0.0 | `lockloadu.zip` / merged `lockload.zip` | `Assets/lockloadu/bazset.LockedNLoaded/LNL1_Locked_n_Loaded_US_Conversion.rom` |
| [Dyger](../Dyger/) — 1.0.0 | `dyger.zip` + `turtship.zip` | `Assets/dyger/common/dyger.rom` |
| [Galaxian Hardware](../Galaxian_Hardware/) — 1.0.1 | [23 selectable sets — matching archives](../Galaxian_Hardware/README.md) | `Assets/galaxianhw/common/` — use the builder’s exact generated filenames |
| [Gorf](../Gorf/) — 1.1.0 | `gorf.zip` + `votrsc01.zip` | `Assets/gorf/common/gorf.rom` |
| [Great 1000 Miles Rally 2](../Great_1000_Miles_Rally_2/) — 1.0.1 | `gtmr2.zip`<br>`gtmr2u.zip` + `gtmr2.zip` | `Assets/gtmr2/common/Great 1000 Miles Rally 2.rom`<br>`Assets/gtmr2/common/Great 1000 Miles Rally 2 (USA).rom` |
| [Irem M62](../Irem_M62/) — 1.0.2 | [15 selectable sets — matching archives](../Irem_M62/README.md) | `Assets/iremm62/bazset.IremM62/roms/` — use the builder’s exact generated filenames |
| [Krull](../Krull/) — 1.0.0 | `krull.zip` | `Assets/krull/common/krull.rom` |
| [Meikyū Jima](../Meikyu_Jima/) — 1.0.0 | `kikcubic.zip` | `Assets/meikyujima/bazset.MeikyuJima/roms/kikcubic.rom` |
| [Mr. Do!](../Mr_Do/) — 1.0.0 | `mrdo.zip` | `Assets/mrdo/common/mrdo.rom` |
| [Mug Smashers](../Mug_Smashers/) — 1.0.0 | `mugsmash.zip` | `Assets/mugsmash/common/mugsmash.rom` |
| [Mysterious Stones](../Mysterious_Stones/) — 1.0.0 | `mystston.zip`<br>`myststono.zip` + `mystston.zip`<br>`myststonoi.zip` + `mystston.zip` | `Assets/mystston/common/mystston.rom`<br>`Assets/mystston/common/myststono.rom`<br>`Assets/mystston/common/myststonoi.rom` |
| [Nintendo 8080 Arcade Collection](../Nintendo_8080/) — 1.0.1 | `sheriff.zip`<br>`spacefev.zip`<br>`highsplt.zip`<br>`spacelnc.zip`<br>`helifire.zip`<br>`bandido.zip` + `sheriff.zip` | `Assets/nintendo8080/common/sheriff.rom`<br>`Assets/nintendo8080/common/spacefev.rom`<br>`Assets/nintendo8080/common/highsplt.rom`<br>`Assets/nintendo8080/common/spacelnc.rom`<br>`Assets/nintendo8080/common/helifire.rom`<br>`Assets/nintendo8080/common/Bandido.rom` |
| [Puckman Multi](../Puckman_Multi/) — 1.1.0 | Your MAME sets; use **BUILD ALL GAMES** | `Assets/pacman_bf/common/roms/<set>.rom` |
| [The Outfoxies](../The_Outfoxies/) — 1.0.0 | `outfxies.zip` + `namcoc75.zip` | `Assets/outfoxies/common/outfoxies.rom` |
| [Mach Breakers](../Mach_Breakers/) — 1.0.0 | `machbrkr.zip` + `namcoc75.zip` | `Assets/machbreakers/common/machbreakers.rom` |
| [Diver Boy](../Diver_Boy/) — 1.0.0 | `diverboy.zip` | `Assets/diverboy/common/diverboy.rom` |
| [Pack 'n Bang Bang](../Pack_n_Bang_Bang/) — 1.0.1 | `packbang.zip` | `Assets/packbang/common/packbang.rom` |
| [Sega System 16](../Sega_System_16/) — 1.0.0 | Your game's MAME ZIP (plus parent for split sets) | `Assets/segas16/common/<set>.rom` |
| [Toaplan 68k Multicore](../Toaplan68K/) — 1.0.0 | Your game's MAME ZIP (plus parent for split sets) | `Assets/toaplan68k/common/<set>.rom` |
| [Nintendo VS. System](../NintendoVS/) — 1.0.0 | Your game's MAME ZIP (plus parent for split sets) | `Assets/nintendovs/common/<set>.rom` |
| [Irem M72](../IremM72/) — 1.0.0 | Your game's MAME ZIP (plus parent for split sets) | `Assets/irem_m72/common/<set>.rom` |
| [Technos 6809](../Technos6809/) — 1.0.0 | Your game's MAME ZIP (plus parent for split sets) | `Assets/technos6809/common/<set>.rom` |
| [Namco System 1 Multicore](../NamcoSystem1/) — 1.0.0 | Your game's MAME ZIP (plus parent for split sets) | `Assets/namcos1/common/<set>.rom` |
| [Sega System 1 / System 2](../Sega_System_1_2/) — 1.0.1 | [59 selectable sets — matching archives](../Sega_System_1_2/README.md) | `Assets/segasys12/common/` — use the builder’s exact generated filenames |
| [Sega System E Arcade Multi](../Sega_System_E/) — 1.0.1 | [9 selectable sets — matching archives](../Sega_System_E/README.md) | `Assets/segasysteme/bazset.SegaSystemE/roms/` — use the builder’s exact generated filenames |
| [Seicross Arcade Multi](../Seicross/) — 1.0.2 | `seicross.zip`<br>`friskyt.zip`<br>`radrad.zip`<br>`sectrzon.zip` + `seicross.zip`<br>`radradj.zip` + `radrad.zip` | `Assets/seicross/bazset.Seicross/roms/seicross.rom`<br>`Assets/seicross/bazset.Seicross/roms/friskyt.rom`<br>`Assets/seicross/bazset.Seicross/roms/radrad.rom`<br>`Assets/seicross/bazset.Seicross/roms/sectrzon.rom`<br>`Assets/seicross/bazset.Seicross/roms/Radical Radial (Japan).rom` |
| [Solomon's Key](../Solomons_Key/) — 1.0.0 | `solomon.zip` | `Assets/solomon/common/solomon.rom` |
| [Space Gun](../Space_Gun/) — 1.0.0 | `spacegun.zip` | `Assets/spacegun/common/spacegun.rom` |
| [Sunsoft Arcade Collection](../Sunsoft_Arcade_Collection/) — 1.0.1 | `ikki.zip`<br>`markham.zip`<br>`strnskil.zip`<br>`banbam.zip`<br>`farmer.zip` + `ikki.zip`<br>`guiness.zip` + `strnskil.zip`<br>`pettanp.zip` + `banbam.zip` | `Assets/ikkisunsoft/common/ikki.rom`<br>`Assets/ikkisunsoft/common/markham.rom`<br>`Assets/ikkisunsoft/common/strnskil.rom`<br>`Assets/ikkisunsoft/common/banbam.rom`<br>`Assets/ikkisunsoft/common/farmer.rom`<br>`Assets/ikkisunsoft/common/guiness.rom`<br>`Assets/ikkisunsoft/common/pettanp.rom` |
| [Taito F2 Arcade Collection](../Taito_F2/) — 1.0.1 | [42 selectable sets — matching archives](../Taito_F2/README.md) | `Assets/taitof2/common/roms/` — use the builder’s exact generated filenames |
| [Taito L System](../Taito_L_System/) — 1.0.0 | [35 selectable sets — matching archives](../Taito_L_System/README.md) | `Assets/taitol/bazset.TaitoLSystem/roms/` — use the builder’s exact generated filenames |
| [The Berlin Wall](../The_Berlin_Wall/) — 1.0.0 | `berlwall.zip` | `Assets/berlwall/common/berlwall.rom` |
| [Toki](../Toki/) — 0.24.4 | `toki.zip`<br>`juju.zip` + `toki.zip` | `Assets/toki/common/Toki (World).rom`<br>`Assets/toki/common/JuJu Densetsu (Japan).rom` |
| [Turtle Ship](../Turtle_Ship/) — B01 | `turtship.zip`<br>`turtshipj.zip` + `turtship.zip`<br>`turtshipk.zip` + `turtship.zip`<br>`turtshipkn.zip` + `turtship.zip`<br>`turtshipko.zip` + `turtship.zip` | `Assets/turtship/common/turtship.rom`<br>`Assets/turtship/common/turtshipj.rom`<br>`Assets/turtship/common/turtshipk.rom`<br>`Assets/turtship/common/turtshipkn.rom`<br>`Assets/turtship/common/turtshipko.rom` |
| [Universal Do! Castle Family](../Mr_Do_Castle_Family/) — 1.0.0 | [9 selectable sets — matching archives](../Mr_Do_Castle_Family/README.md) | `Assets/docastlefamily/common/` — use the builder’s exact generated filenames |
| [UPL Arcade Collection](../UPL_Arcade_Collection/) — 1.0.0 | [16 selectable sets — matching archives](../UPL_Arcade_Collection/README.md) | `Assets/uplarcade/common/roms/` — use the builder’s exact generated filenames |
| [Wizard of Wor](../Wizard_of_Wor/) — 1.0.0 | `wow.zip` + `votrsc01.zip` | `Assets/wizardofwor/common/Wizard of Wor.rom` |
| [Zero Team USA](../Zero_Team_USA/) — 0.1.0 | `zeroteam.zip` | `Assets/zeroteamusa/common/zeroteamusa.rom` |

**Special requirements:** Bonze Adventure needs `cchip.zip` (`cchip_upd78c11.bin`, CRC32 43021521); Gorf needs the eight-chip World `gorf.zip` and `votrsc01.zip` (`sc01.bin`), and B01 assets must be rebuilt using the [native Windows builder](../Gorf/BAZSET_Gorf_ROM_Builder.exe). Dyger uses substituted PROMs from `turtship.zip` if required.

Regional sets may also need their parent ZIP (shown with `+`); merged sets may contain the corresponding data already. For multi-core collections, open the individual game's guide for all matching archives. The table records the public conversion catalogue's generated paths; preserve the builder's filenames and instance metadata rather than renaming assets manually.

**Bonze Adventure:** Select both ZIPs separately. The C-chip ZIP must contain `cchip_upd78c11.bin` (4,096 bytes, CRC32 `43021521`).

**Version notes:** B.Rap Boys M14 and M15 use different ROM formats. Rebuild the asset with the matching M15 builder; keep your previous asset backed up. Blood Warrior R14 and R16 use the same verified ROM format. Turtle Ship variants have separate output names.

**Primal Rage II experimental (0.83.0-experimental):** Put primrag2.zip, coh1000w.zip and primrag2.vhd in one folder, run the included builder and choose your SD card. See [what you need and known issues](../Primal_Rage_II/README.md).

**Gals Panic II experimental (P029):** Use the matching included ROM Builder with your own regional MAME archives. Build to a normal folder, leave direct installation unchecked, and copy the generated .rom to Assets/gp2_bazset/common/. See [known issues and installation](../Gals_Panic_II/).

**[Capcom CPS III 1.0.0](../CPS3/)** covers all six games. Use the public Pocket Manager, or `PC Tools/BAZSET_CPS3_ROM_Builder.exe` inside the download, with your own MAME 0.289 ZIPs. If you built 2nd Impact for the 0.1240.0 preview, build it again. The builder replaces that older file for you and leaves any other different file alone.

**Galaxian Hardware (released 1.0.1):** [23 selectable sets](../Galaxian_Hardware/#games). Run the supplied Windows GUI, select your own MAME ZIP directory and write output into `Assets/galaxianhw/common/`. See the [complete setup and list](../Galaxian_Hardware/).

## 🛠️ Troubleshooting

| Problem | What to check |
| --- | --- |
| The builder can't find my ROM | Select the original arcade ZIP, not the BAZSET release ZIP. Make sure your set is complete and matches the desired variant. |
| CRC or checksum error | The selected ROM contains missing or different data. Use the matching lawful ROM set. Don't ignore the verification warning. |
| Cannot download MAME references | Check Internet connectivity, approve the download if you choose to, or use compatible local references via **Browse**. Verified caches work offline. |
| ROM built, but the game isn't listed | Check that the package's `Cores` and `Platforms` folders are at the SD root, not inside an extra ZIP folder. |
| Core opens, but can't find the ROM | Check the exact `.rom` filename and relative `Assets/.../common` path from the table. |
| Already have an older ROM | Check the version notes first. If the format changed, keep a backup, then use the new matching builder. |
| Builder doesn't start | Extract the whole ZIP before running the executable. Use the game-specific builder and the supported platform. Check the supplied instructions. |
| Need help | [Open an issue](https://github.com/bazset/OpenFPGA_BAZSET/issues) if you have a reproducible issue. Include the game/core version, your Pocket firmware and the exact error message. Never attach ROMs or private data. |

## ❓ FAQ

**Do I need MAME installed?** No. You need your own compatible MAME-format ROM archive, not the emulator itself. The special builders may download the verified source references described above.

**Does this include game ROMs?** No. You must supply your own lawful game files.

**Does the builder upload my ROMs?** No. It locally verifies and prepares the ROM files.

**Can I just copy an existing ROM from another core?** Only if its format is verified to be compatible with this core/version. When in doubt, use the matching builder.

**Do I need to compile the FPGA?** Not for a downloadable precompiled release; the ROM Builder prepares game data, not the FPGA core.

---

<div align="center">

[![Browse games](https://img.shields.io/badge/BROWSE-OpenFPGA_COLLECTION-395f9f?style=for-the-badge)](../README.md)

[Follow BAZSET on Patreon](https://www.patreon.com/c/bazset) • [Follow on X](https://x.com/bazset_)

**Happy Gaming!**

</div>

## December 13 expansion

Asuka Shoot ’em Up Collection includes five selectable sets: Asuka & Asuka (World/Japan), Earth Joker, Galmedes and Maze of Flott. Use `asuka.zip`, `asukaj.zip` (parent `asuka.zip` if needed), `earthjkr.zip`, `galmedes.zip` or `mofflott.zip`; the core retains `Assets/asuka/common/`. Dyger uses dyger.zip plus turtship.zip (substitute PROMs) and outputs Assets/dyger/common/dyger.rom.

### Wizard of Wor: speech-chip archive

Choose both `wow.zip` and `votrsc01.zip` (SC-01, not SC-01A) in the [Wizard of Wor native builder](../Wizard_of_Wor/BAZSET_Wizard_of_Wor_ROM_Builder.exe). It writes `Assets/wizardofwor/common/Wizard of Wor.rom` to the SD root and verifies the complete output hash. No ROMs are distributed.

## Seta 68K Arcade Collection
The [ROM-free ZIP](../Seta_68K/Seta_68K_Arcade_Collection_Pocket.zip) includes the Windows ROM builder and 27 MRA reference recipes. The Pocket Manager builds and installs the same ST69 prepacked format using your own MAME sets.

## Locked 'n Loaded

The [Windows ROM Builder](../Locked_n_Loaded/BAZSET_Locked_n_Loaded_ROM_Builder.exe) creates the verified LNL1 profile from your own local archives; the [game-specific guide](../Locked_n_Loaded/ROM_BUILDER_GUIDE.md) documents the exact internal filename and expected hash. The MRA is a raw reference only: use the qualified builder, not a generic MRA converter, for final Pocket assets.
