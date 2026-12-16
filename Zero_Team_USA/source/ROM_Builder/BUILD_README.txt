Native BAZSET Pocket builder (Windows 10/11, .NET Framework 4.5+)
Copy native/Builder.cs and approved logo.jpg/app.ico into a per-core source directory.
Generate manifest.json from shipping APF and known-good ROM recipe/hash.
From that directory compile using PowerShell:
$csc="$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
& $csc /nologo /optimize+ /target:winexe /platform:anycpu /out:BAZSET_GAME_ROM_Builder.exe /win32icon:app.ico /resource:manifest.json,manifest.json /resource:logo.jpg,logo.jpg /r:System.Windows.Forms.dll /r:System.Drawing.dll /r:System.Xml.Linq.dll /r:System.IO.Compression.dll /r:System.IO.Compression.FileSystem.dll /r:System.Web.Extensions.dll Builder.cs
Validate actual EXE --verify-folder <source> <receipt.txt> <zero-based variant index> for each variant and --gui-smoke <receipt.txt>. Verify exact resource allowlist and final ZIP contents. No ROMs embedded. Do not bundle the Python runtime.
