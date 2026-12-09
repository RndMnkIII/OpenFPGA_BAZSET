$ErrorActionPreference='Stop'
Set-Location -LiteralPath (Join-Path $PSScriptRoot 'rom_builder')
$csc=Join-Path $env:windir 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
$refs=@('System.dll','System.Core.dll','System.Drawing.dll','System.Windows.Forms.dll','System.IO.Compression.dll','System.IO.Compression.FileSystem.dll','System.Web.Extensions.dll','System.Xml.dll','System.Xml.Linq.dll') | ForEach-Object { '/reference:'+$_ }
& $csc /nologo /target:winexe /optimize+ /out:BAZSET_PackNBangBang_Pocket_ROM_Builder.exe /win32icon:app.ico /resource:manifest.json,manifest.json /resource:logo.jpg,logo.jpg @refs Builder.cs
if($LASTEXITCODE -ne 0){exit $LASTEXITCODE}
