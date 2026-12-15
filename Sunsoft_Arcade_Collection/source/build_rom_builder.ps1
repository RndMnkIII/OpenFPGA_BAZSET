$ErrorActionPreference='Stop'
Push-Location "$PSScriptRoot\tools\rom_builder"
try{
 & "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /nologo /target:winexe /optimize+ /out:BAZSET_IkkiSunsoft_ROM_Builder.exe /win32icon:app.ico /resource:logo.jpg,logo.jpg /resource:manifest.json,manifest.json /reference:System.IO.Compression.dll /reference:System.IO.Compression.FileSystem.dll /reference:System.Web.Extensions.dll /reference:System.Xml.Linq.dll /reference:System.Drawing.dll /reference:System.Windows.Forms.dll Builder.cs
 if($LASTEXITCODE -ne 0){throw 'ROM builder compilation failed'}
} finally {Pop-Location}
