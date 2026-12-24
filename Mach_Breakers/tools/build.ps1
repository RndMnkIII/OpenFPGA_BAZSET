$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
& "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /nologo /target:winexe /optimize+ /win32icon:app.ico /out:..\BAZSET_MachBreakers_ROM_Builder.exe /resource:manifest.json,manifest.json /resource:logo.jpg,logo.jpg /r:System.Windows.Forms.dll /r:System.Drawing.dll /r:System.IO.Compression.dll /r:System.IO.Compression.FileSystem.dll /r:System.Web.Extensions.dll /r:System.Xml.Linq.dll Builder.cs
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
