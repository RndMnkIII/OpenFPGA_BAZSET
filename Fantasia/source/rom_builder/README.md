# BAZSET EXPRO-02 ROM Builder source

This folder contains the ROM-free source snapshot and embedded resources used by the standalone Windows ROM Builder distributed at the package root.

Files:
- Builder.cs ? WinForms GUI, ZIP/CRC verifier, B96 recipe assembler, EXP2 header writer, exact output SHA-256 check, safe output writer.
- manifest.json ? 34 variant definitions, MRA recipe XML, required ZIP names, chip CRCs, EXP2 metadata bytes and expected final hashes. It contains no game data.
- logo.jpg and app.ico ? BAZSET branding resources embedded in the executable.
- LICENSE ? GPL-3.0 source license.
- build.ps1 ? reproducible build command using the Windows .NET Framework C# compiler and the required embedded resource names.

Build on Windows PowerShell with the .NET Framework 4.5+ Developer Pack / C# compiler installed:

    powershell -ExecutionPolicy Bypass -File .\build.ps1

The source expects manifest.json and logo.jpg as embedded resources named exactly as shown in the source. The executable uses System.Windows.Forms, System.Drawing, System.Web.Extensions, System.IO.Compression and System.IO.Compression.FileSystem.

The shipping executable's SHA-256 is recorded in the parent RELEASE_SHA256.json. The source build script is supplied for inspection and independent rebuild; the shipped executable is the validated runtime artifact. No ROMs, MAME ZIPs or extracted chips are included.
