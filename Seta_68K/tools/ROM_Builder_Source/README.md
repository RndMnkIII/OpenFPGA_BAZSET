# BAZSET Seta 68K ROM Builder source (P024)

The included executable is a portable Windows GUI (.NET Framework 4.x), adapted from the existing BAZSET Dooyong builder. It contains recipes and checksum metadata only. No ROM chip content is embedded; no ROM archives or assembled binaries are included.

The ROM source selection accepts a local ZIP or collection folder, including child folders. Select the title in the GUI and a private destination folder. Verify & Build assembles source chips with the embedded MRA recipe, checks chip CRCs and the independently recorded P011 SHA-256 of the fully prepacked ROM payload, adds the ST69 header, checks sizes/alignment and writes the private result. Existing mismatched destination files are not silently overwritten. Do not treat the resulting file as proof of Pocket compatibility.

## Build GUI from source

In PowerShell (from P024 root):

```powershell
powershell -NoProfile -File .\ROM_Builder_Source\build_builder.ps1
```

Requires .NET Framework 4.x compiler on Windows (Framework64 or Framework fallback). It embeds manifest.json, logo.jpg, and app.ico from this directory. The included binary and rebuild test are 109,056 bytes. It does not require Python to run. The current executable was tested with the all-title verification mode and constructor smoke mode on Windows.

## In-memory verification (no ROM file written)

Choose your own legally obtained local ROM archive folder. From P024 root:

```powershell
$exe = (Resolve-Path .\BAZSET_Seta_68K_ROM_Builder.exe).Path
$src = "C:\path\to\your\legal\MAME\roms"
$log = Join-Path (Get-Location) "verify_all.log"
$p = Start-Process -FilePath $exe -ArgumentList @('--verify-all',('"'+$src+'"'),('"'+$log+'"')) -Wait -PassThru
$p.ExitCode
Get-Content $log
```

This writes a textual audit only. Failure returns nonzero. Tested 27 PASS / 0 FAIL against P011 independent payload baselines. The included manifest records header fields, exact sizes, source checksums, SHA-256 and MRA recipes for 27 primary games; clones are not presumed compatible.

## Python reference

`reference/prepack.py`, `predecode_pens.py`, `mra.py` and `profiles.csv` plus the 27 MRA recipes are the reference conversion implementation. Only path adjustments were made for folder portability. On Python 3:

```powershell
python .\ROM_Builder_Source\reference\predecode_pens.py
python .\ROM_Builder_Source\reference\mra.py
```

Both commands are synthetic self-tests; no game ROM payload is written. A single private output can be created by invoking prepack.py with three arguments: a recipe .mra path, your own corresponding source .zip path, and a private output .rom path. Output is the ST69 12-byte container plus packed payload. Use the GUI for strict embedded baseline validation.

Attribution: existing BAZSET builder workflow, P022 conversion code, upstream ppriest/Arcade-Seta_MiSTer MRA recipe/conversion tools. See root README and GPL v3 license.
