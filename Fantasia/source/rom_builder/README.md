# BAZSET EXPRO-02 ROM Builder source

This folder contains the ROM-free source snapshot and embedded resources used by the standalone Windows ROM Builder distributed at the package root.

Files:
- Builder.cs ? WinForms GUI, ZIP/CRC verifier, B96 recipe assembler, EXP2 header writer, exact output SHA-256 check, safe output writer.
- manifest.json ? 34 variant definitions, MRA recipe XML, required ZIP names, chip CRCs, EXP2 metadata bytes and expected final hashes. It contains no game data.
- logo.jpg and app.ico ? BAZSET branding resources embedded in the executable.
- LICENSE ? GPL-3.0 source license.
- build.ps1 ? Windows build script using the .NET Framework C# compiler and the required embedded resource names.

Build on Windows PowerShell with the .NET Framework 4.5+ Developer Pack / C# compiler installed:

    powershell -ExecutionPolicy Bypass -File .\build.ps1

The source expects manifest.json and logo.jpg as embedded resources named exactly as shown in the source. The executable uses System.Windows.Forms, System.Drawing, System.Web.Extensions, System.IO.Compression and System.IO.Compression.FileSystem.

The shipping executable's SHA-256 is recorded in the parent RELEASE_SHA256.json. The source was rebuilt on the release workstation with .NET Framework C# compiler 14.8.10001.0. The rebuilt executable passed GUI smoke and 34/34 output hash/size checks; its SHA-256 is e587d4c1839bbfa9b7e35de06f416652953430bd24f4f121ed52aaedcb9fc9a. The shipped executable hash is 853aa50217ac860b9a21030407fa7bceee457a8853f50f3e7ee25a28fcc2cf80. The two binaries are not byte-identical under this compiler environment, so only functional parity is claimed. See SOURCE_REBUILD_PARITY.json. No ROMs, MAME ZIPs or extracted chips are included.
