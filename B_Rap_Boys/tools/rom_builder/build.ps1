$ErrorActionPreference = 'Stop'
Push-Location $PSScriptRoot
try {
  $csc = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
  & $csc /nologo /target:winexe /optimize+ /win32icon:app.ico /resource:manifest.json,manifest.json /resource:logo.jpg,logo.jpg /reference:System.Windows.Forms.dll /reference:System.Drawing.dll /reference:System.Web.Extensions.dll /reference:System.Xml.Linq.dll /reference:System.IO.Compression.dll /reference:System.IO.Compression.FileSystem.dll /out:BAZSET_BRapBoys_Pocket_ROM_Builder.exe Builder.cs Calc3Runtime.cs
  if ($LASTEXITCODE -ne 0) { throw "ROM Builder compilation failed" }
} finally { Pop-Location }
