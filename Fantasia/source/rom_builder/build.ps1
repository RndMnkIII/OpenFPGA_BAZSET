$ErrorActionPreference = "Stop"
$compilerCandidates = @(
  "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe",
  "$env:WINDIR\Microsoft.NET\Framework\v4.0.30319\csc.exe"
)
$csc = $compilerCandidates | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $csc) {
  throw "C# compiler not found. Install the .NET Framework 4.5+ Developer Pack / targeting tools."
}
$required = @("Builder.cs", "manifest.json", "logo.jpg", "app.ico")
foreach ($f in $required) { if (-not (Test-Path (Join-Path $PSScriptRoot $f))) { throw "Missing source input: $f" } }
Push-Location $PSScriptRoot
try {
  $args = @(
    "/nologo", "/target:winexe", "/out:BAZSET_EXPRO02_ROM_Builder.exe",
    "/win32icon:app.ico",
    "/reference:System.Windows.Forms.dll",
    "/reference:System.Drawing.dll",
    "/reference:System.Web.Extensions.dll",
    "/reference:System.IO.Compression.dll",
    "/reference:System.IO.Compression.FileSystem.dll",
    "/resource:manifest.json,manifest.json",
    "/resource:logo.jpg,logo.jpg",
    "Builder.cs"
  )
  & $csc @args
  if ($LASTEXITCODE -ne 0) { throw "C# compilation failed with exit code $LASTEXITCODE" }
  Get-FileHash -Algorithm SHA256 .\BAZSET_EXPRO02_ROM_Builder.exe
} finally { Pop-Location }
