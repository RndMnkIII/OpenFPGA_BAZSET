param([Parameter(Mandatory=$true)][string]$Root)
$ErrorActionPreference = 'Stop'
$Root = (Resolve-Path -LiteralPath $Root).Path
$instances = Join-Path $Root 'Assets\segasys12\bazset.SegaSystem12'
$common = Join-Path $Root 'Assets\segasys12\common'
$bad = 0
$total = 0
if (-not (Test-Path -LiteralPath $instances -PathType Container)) { Write-Host 'Game definitions not found: select the Pocket SD root, not Assets.'; exit 2 }
foreach ($f in Get-ChildItem -LiteralPath $instances -Filter '*.json' -File) {
    $d = Get-Content -LiteralPath $f.FullName -Raw | ConvertFrom-Json
    foreach ($slot in $d.instance.data_slots) {
        if ($slot.id -ne 1) { continue }
        $total++
        $path = Join-Path $common $slot.filename
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { Write-Host "MISSING: $($slot.filename)"; $bad++; continue }
        $hash = (Get-FileHash -LiteralPath $path -Algorithm MD5).Hash
        if ($hash -ne $slot.md5) { Write-Host "CHECKSUM MISMATCH: $($slot.filename)"; $bad++ }
    }
}
Write-Host ("ROM files verified: {0}/{1}; missing or mismatched: {2}" -f ($total-$bad),$total,$bad)
if ($total -ne 59 -or $bad) { exit 1 }
Write-Host 'All 59 ROM files match their game definitions. Gameplay still requires Pocket testing.'
exit 0
