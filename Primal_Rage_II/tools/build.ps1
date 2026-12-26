Set-Location $PSScriptRoot
$csc="$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
$r=@('/nologo','/optimize+','/platform:anycpu','/resource:manifest.json,manifest.json','/resource:fastload_extents.txt,fastload_extents.txt','/r:System.Windows.Forms.dll','/r:System.Drawing.dll','/r:System.Xml.Linq.dll','/r:System.IO.Compression.dll','/r:System.IO.Compression.FileSystem.dll','/r:System.Web.Extensions.dll')
& $csc @r /target:winexe /out:BAZSET_PrimalRageII_ROM_Builder.exe /win32icon:app.ico /resource:logo.jpg,logo.jpg /main:Program Builder.cs
if($LASTEXITCODE){"csc failed";exit 1}
& $csc @r /target:exe /out:primal_rage_ii.exe /main:ManagerAdapter Builder.cs ManagerAdapter.cs
if($LASTEXITCODE){"csc failed";exit 1}
