$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
$csc="$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
& $csc /nologo /optimize+ /target:winexe /platform:anycpu /out:BAZSET_Rally2_ROM_Builder.exe /win32icon:app.ico /resource:manifest.json,manifest.json /resource:logo.jpg,logo.jpg /r:System.Windows.Forms.dll /r:System.Drawing.dll /r:System.Xml.Linq.dll /r:System.IO.Compression.dll /r:System.IO.Compression.FileSystem.dll /r:System.Web.Extensions.dll Builder.cs
if($LASTEXITCODE -ne 0){throw "ROM builder compilation failed"}
