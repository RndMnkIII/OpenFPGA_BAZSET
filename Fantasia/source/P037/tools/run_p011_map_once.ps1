# DRAFT: adopt only after reviewed P011 binding creation; MAP only.
[CmdletBinding()]
param([Parameter(Mandatory=$true)][ValidatePattern('^[0-9a-f]{64}$')][string]$SourceSHA256,
      [Parameter(Mandatory=$true)][ValidatePattern('^[0-9a-f]{64}$')][string]$BindingApprovalSHA256)
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
$root=(Resolve-Path (Join-Path $PSScriptRoot '..')).Path
if((Split-Path $root -Leaf) -cne 'P011'){throw 'This draft is not runnable outside P011/tools'}
Set-Location $root
$parent=(Resolve-Path (Join-Path $root '..\..')).Path
$gate=Join-Path $parent 'GLOBAL_SWARM_CONTROL\quartus_lease.ps1'
$profiler=Join-Path $parent '_BAZSET_STANDARDS\tools\measure_stage_resources.py'
$comp=Join-Path $parent 'EXPRO02_Pocket\P010\verification\postmap_p010_independent_profile_review.json'
$q='C:\intelFPGA_lite\17.0\quartus\bin64\quartus_map.exe'
$owner='EXPRO02_Pocket_P011'
$worker='EXPRO02_P011_MAP_ONCE'
$cmd='quartus_map ap_core -c ap_core --read_settings_files=on --write_settings_files=off'
$hash=$SourceSHA256
$budget=1.75
$run=Join-Path $root 'verification\map_once'
function Verify([string]$phase){
 if((Get-FileHash $q -Algorithm SHA256).Hash.ToLower() -cne '3dfb729af88e2ef6217ec6ea0dbad305485814b84b46610a1cfd41eff5dbcd45'){throw 'MAP compiler identity changed'}
 if((Get-FileHash $comp -Algorithm SHA256).Hash.ToLower() -cne '1eb3163a4b356bed86e97cd3467adcec4c399869f4ce8d0d3c2a8fcf424fbffd'){throw 'P010 independently reviewed comparator evidence changed'}
 & python.exe -B tools\verify_p011_map.py $hash $BindingApprovalSHA256 $phase
 if($LASTEXITCODE -ne 0){throw 'Source/authorization/evidence verification failed'}
}
Verify 'pre'
if(Test-Path $run){throw 'One-shot MAP attempt already recorded; no automatic retries'}
New-Item -ItemType Directory $run|Out-Null
$start=(Get-Date)
$receipt=[ordered]@{candidate='P011';stage='MAP';source_sha256=$hash;binding_approval_sha256=$BindingApprovalSHA256;project=$owner;command=$cmd;compiler_sha256=(Get-FileHash $q).Hash.ToLower();job_budget_gib=$budget;host_reserve_gib=8;comparator_profile_sha256=(Get-FileHash $comp).Hash.ToLower();started=$start.ToString('o');controller_pid=$PID;state='prepare';exit_code=$null;vendor_started=$false;vendor_exit_observed=$false;map_authorized=$true;fit_authorized=$false;sta_authorized=$false;assembly_authorized=$false;release_authorized=$false;hardware_verified=$false;profiler_problem=$false;resource_anomaly_observed=$false}
function Save([string]$state,[string]$detail){
 $receipt.state=$state
 $receipt.detail=$detail
 $receipt.updated=(Get-Date).ToString('o')
 $receipt.elapsed_seconds=((Get-Date)-$start).TotalSeconds
 $receipt|ConvertTo-Json -Depth 8|Set-Content (Join-Path $run 'receipt.tmp') -Encoding UTF8
 Move-Item -Force (Join-Path $run 'receipt.tmp') (Join-Path $run 'receipt.json')
 Write-Output "$state $detail"
}
function CheckGate($ResourceGate){
 if(!$ResourceGate.Allowed -or $ResourceGate.ReserveGiB -ne 8 -or $ResourceGate.JobBudgetGiB -ne $budget -or $ResourceGate.RequiredGiB -lt (8+$budget) -or $ResourceGate.PhysicalFreeGiB -lt $ResourceGate.RequiredGiB -or $ResourceGate.CommitFreeGiB -lt $ResourceGate.RequiredGiB){throw 'Official gate denied or reserve/budget mismatch'}
}
$lease=$null;$proc=$null;$prof=$null
try {
 Verify 'pre'
 $status=& $gate Status -Project $owner -Worker $worker -Cwd $root -SourceHash $hash -Command $cmd -JobType Fit -ResourceBudgetGiB $budget | ConvertFrom-Json
 $receipt.resource_gate=$status.ResourceGate
 CheckGate $status.ResourceGate
 $lease=& $gate Acquire -Project $owner -Worker $worker -Cwd $root -SourceHash $hash -Command $cmd -JobType Fit -ResourceBudgetGiB $budget | ConvertFrom-Json
 if(!$lease -or !$lease.SessionToken -or $lease.Project -cne $owner -or $lease.Worker -cne $worker -or $lease.JobType -cne 'Fit' -or $lease.SourceHash -cne $hash -or $lease.Command -cne $cmd -or $lease.ResourceBudgetGiB -ne $budget -or [IO.Path]::GetFullPath($lease.Cwd) -ine [IO.Path]::GetFullPath($root)){throw 'Official lease receipt not valid'}
 CheckGate $lease.ResourceGate
 $receipt.resource_gate=$lease.ResourceGate
 $receipt.lease_slot=$lease.Slot
 Save 'admitted' $lease.ResourceGate.Message
 Verify 'pre'
 $py=(Get-Command python.exe).Source
 $profileout=Join-Path $run 'profile'
 $trace=Join-Path $profileout 'memory.jsonl'
 $prof=Start-Process -FilePath $py -ArgumentList @('-B',$profiler,'--pid',"$PID",'--project',$owner,'--stage','MAP','--source-sha256',$hash,'--out',$profileout,'--interval','0.25') -WorkingDirectory $root -PassThru -WindowStyle Hidden -RedirectStandardOutput (Join-Path $run 'profile_stdout.log') -RedirectStandardError (Join-Path $run 'profile_stderr.log')
 $until=(Get-Date).AddSeconds(12)
 while(!(Test-Path $trace) -or (Get-Item $trace).Length -eq 0){if($prof.HasExited -or (Get-Date) -gt $until){throw 'Resource profiler did not start before MAP'};Start-Sleep -Milliseconds 100}
 # Only native MAP; no flow --compile, FIT, STA, ASM, CPF or launch chaining.
 $receipt.vendor_started_at=(Get-Date).ToString('o')
 $proc=Start-Process -FilePath $q -ArgumentList @('ap_core','-c','ap_core','--read_settings_files=on','--write_settings_files=off') -WorkingDirectory $root -RedirectStandardOutput (Join-Path $run 'map_stdout.log') -RedirectStandardError (Join-Path $run 'map_stderr.log') -PassThru -WindowStyle Hidden
 $null=$proc.Handle
 $receipt.vendor_started=$true;$receipt.vendor_pid=$proc.Id
 Save 'running' "MAP only; PID $($proc.Id)"
 function Beat {
  for($attempt=0;$attempt -lt 3;$attempt++){
   if($proc.HasExited){return}
   try {& $gate Heartbeat -Project $owner -Worker $worker -ExpectedEpoch $lease.Epoch -SessionToken $lease.SessionToken -QuartusPid $proc.Id -Command $cmd -Cwd $root -SourceHash $hash | Out-Null;return}
   catch {if($proc.HasExited){return}; if($_.Exception.Message -cne 'Quartus lease transaction busy; retry at next checkpoint.'){throw}; Start-Sleep -Milliseconds 250}
  }
  throw 'Transient lease heartbeat retry exhausted'
 }
 function Sample {
  if($prof.HasExited){$receipt.profiler_problem=$true;return}
  # Latest complete trace row, skipping a partially-written final line.
  $sample=$null
  $lines=@(Get-Content -LiteralPath $trace -Tail 4)
  for($i=$lines.Count-1;$i -ge 0;$i--){
   try{$sample=$lines[$i]|ConvertFrom-Json;if($sample){break}}catch{}
  }
  if(!$sample){$receipt.profiler_problem=$true;return}
  if(($sample.tree_rss/1GB) -gt $budget -or ($sample.tree_private/1GB) -gt $budget -or ($sample.physical_available/1GB) -lt 8 -or ($sample.commit_available/1GB) -lt 8){
   $receipt.resource_anomaly_observed=$true
  }
 }
 Beat
 while(!$proc.WaitForExit(5000)){
  Beat;Sample
  if($receipt.profiler_problem -or $receipt.resource_anomaly_observed){Save 'running_monitor_warning' 'Retain lease and actual vendor evidence; resource qualification not granted'}
 }
 $proc.WaitForExit()
 $receipt.exit_code=$proc.ExitCode
 $receipt.vendor_exit_observed=$true
 $receipt.vendor_stdout_sha256=(Get-FileHash (Join-Path $run 'map_stdout.log')).Hash.ToLower()
 Verify 'post'
 if($proc.ExitCode -eq 0){Save 'complete' 'MAP vendor exit 0 only; independent all-RAM/resource/applied constraints/clock/CDC review required, no FIT/STA/ASM'}
 else{Save 'failed' "Actual MAP exit $($proc.ExitCode); no unchanged retry"}
} catch {
 if($proc -and !$proc.HasExited){
  Save 'monitor_error_active_vendor' $_.Exception.Message
  # Preserve productive owned vendor stage, never kill unrelated jobs.
  $proc.WaitForExit();$receipt.exit_code=$proc.ExitCode;$receipt.vendor_exit_observed=$true
 }
 Save 'stopped' $_.Exception.Message
} finally {
 if($lease -and (!$proc -or $proc.HasExited)){
  try{& $gate Release -Project $owner -Worker $worker -ExpectedEpoch $lease.Epoch -SessionToken $lease.SessionToken|Out-Null}
  catch{Write-Warning ('Lease release: '+$_.Exception.Message)}
 }
}
