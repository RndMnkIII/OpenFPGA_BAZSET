$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
$csc=Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
& $csc /nologo /target:winexe /optimize+ /win32icon:app.ico /resource:manifest.json,manifest.json /resource:logo.jpg,logo.jpg /r:System.Windows.Forms.dll /r:System.Drawing.dll /r:System.IO.Compression.dll /r:System.IO.Compression.FileSystem.dll /r:System.Web.Extensions.dll /r:System.Xml.Linq.dll /out:BAZSET_BonzeAdventure_ROM_Builder.exe Builder.cs
if($LASTEXITCODE -ne 0){throw 'ROM Builder compilation failed'}
