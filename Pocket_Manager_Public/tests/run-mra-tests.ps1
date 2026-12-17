$ErrorActionPreference="Stop"
Set-Location (Split-Path $PSScriptRoot -Parent)
& .\build_public.ps1
$csc=Join-Path $env:WINDIR "Microsoft.NET\Framework64\v4.0.30319\csc.exe"
try {
    & $csc /nologo /platform:x64 /target:exe /out:MraImportTests.exe /r:BAZSET_Pocket_Manager_Public.exe /r:System.Xml.dll /r:System.IO.Compression.dll /r:System.IO.Compression.FileSystem.dll ImportedMra.cs tests\MraImportTests.cs
    if($LASTEXITCODE -ne 0){throw "MRA test compilation failed"}
    & .\MraImportTests.exe
    if($LASTEXITCODE -ne 0){throw "MRA regression failed"}
} finally {
    if(Test-Path MraImportTests.exe){Remove-Item -LiteralPath MraImportTests.exe -Force}
}
