param([string]$Output = "")
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
if (-not $Output) { $Output = Join-Path (Split-Path -Parent $here) 'BAZSET_Seta_68K_ROM_Builder.exe' }
$compiler = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
if (-not (Test-Path $compiler)) { $compiler = Join-Path $env:WINDIR 'Microsoft.NET\Framework\v4.0.30319\csc.exe' }
if (-not (Test-Path $compiler)) { throw '.NET Framework 4.x C# compiler unavailable.' }
& $compiler /nologo /target:winexe /optimize+ /platform:anycpu "/out:$Output" "/win32icon:$here\app.ico" "/resource:$here\manifest.json,manifest.json" "/resource:$here\logo.jpg,logo.jpg" /reference:System.Windows.Forms.dll /reference:System.Drawing.dll /reference:System.Xml.Linq.dll /reference:System.Web.Extensions.dll /reference:System.IO.Compression.dll /reference:System.IO.Compression.FileSystem.dll "$here\Builder.cs"
if ($LASTEXITCODE -ne 0) { throw "Build failed with exit code $LASTEXITCODE" }
Write-Output "Build successful: $Output"
