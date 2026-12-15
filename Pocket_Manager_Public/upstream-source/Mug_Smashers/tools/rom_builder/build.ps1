$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
$csc=Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
& $csc /nologo /target:winexe /optimize+ /out:BAZSET_MugSmashers_Pocket_ROM_Builder.exe /win32icon:app.ico /resource:logo.jpg,logo.jpg /resource:manifest.json,manifest.json /r:System.Windows.Forms.dll /r:System.Drawing.dll /r:System.IO.Compression.dll /r:System.IO.Compression.FileSystem.dll /r:System.Web.Extensions.dll /r:System.Xml.Linq.dll Builder.cs
if($LASTEXITCODE -ne 0){exit $LASTEXITCODE}
