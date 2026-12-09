param([string]$QuartusBin='C:\intelFPGA_lite\17.0\quartus\bin64')
$ErrorActionPreference='Stop'
Set-Location -LiteralPath (Join-Path $PSScriptRoot '..\source')
foreach($stage in @('map','fit','sta','asm')) {
 & (Join-Path $QuartusBin "quartus_$stage.exe") ap_core -c ap_core
 if($LASTEXITCODE -ne 0){throw "$stage failed"}
}
& (Join-Path $QuartusBin 'quartus_cpf.exe') -c -o bitstream_compression=on output_files/ap_core.sof output_files/ap_core_compressed.rbf
if($LASTEXITCODE -ne 0){throw 'Compressed bitstream generation failed'}
