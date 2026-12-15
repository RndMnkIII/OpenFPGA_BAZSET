$ErrorActionPreference='Stop'
$Quartus='C:\intelFPGA_lite\17.0\quartus\bin64'
Push-Location "$PSScriptRoot\apf_build"
try {
foreach($stage in 'map','fit','sta'){
 & "$Quartus\quartus_$stage.exe" ap_core
 if($LASTEXITCODE -ne 0){throw "Quartus $stage failed"}
}
$summary=Get-Content output_files\ap_core.sta.summary -Raw
$slacks=[regex]::Matches($summary,'Slack\s*:\s*(-?[\d.]+)') | ForEach-Object {[double]$_.Groups[1].Value}
if($slacks.Count -lt 60 -or ($slacks | Measure-Object -Minimum).Minimum -le 0){throw 'Timing gate failed'}
if(@(Get-Process quartus_asm,quartus_cpf -ErrorAction SilentlyContinue).Count -ge 2){throw 'Two existing assembly/compression processes; try again later'}
& "$Quartus\quartus_asm.exe" ap_core
if($LASTEXITCODE -ne 0){throw 'Assembly failed'}
$raw=[IO.File]::ReadAllBytes((Join-Path (Get-Location) 'output_files\ap_core.rbf'))
if($raw.Length -lt 500000 -or $raw.Length -gt 3000000){throw 'Compressed RBF size gate failed'}
$table=New-Object byte[] 256
for($i=0;$i -lt 256;$i++){$x=0;for($j=0;$j -lt 8;$j++){$x=($x -shl 1) -bor (($i -shr $j) -band 1)};$table[$i]=$x}
for($i=0;$i -lt $raw.Length;$i++){$raw[$i]=$table[$raw[$i]]}
[IO.File]::WriteAllBytes((Join-Path (Get-Location) 'output_files\bitstream.rbf_r'),$raw)
Write-Output 'Timing-gated compressed Pocket bitstream generated; no ROMs.'
} finally {Pop-Location}
