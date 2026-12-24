#requires -Version 7.0
[CmdletBinding(DefaultParameterSetName='Analyze')]
param(
 [Parameter(ParameterSetName='Analyze')][switch]$Analyze,
 [Parameter(Mandatory,ParameterSetName='Apply')][switch]$Apply,
 [Parameter(Mandatory,ParameterSetName='Daily')][switch]$Daily
)
$ErrorActionPreference='Stop'
$pool='D:\War3LanTest\pool'
$tool=Join-Path $PSScriptRoot 'pool/retention.py'
if(!(Test-Path -LiteralPath $tool -PathType Leaf)){throw 'Missing retention tool'}
if(!$Apply -and !$Daily){
 $report=& python -I -B -X utf8 $tool --analyze
 if($LASTEXITCODE){throw 'LanTest analysis failed'}
 $summary=$report|ConvertFrom-Json -AsHashtable
 $summary.single=@(& "$PSScriptRoot/Remove-ClosedSingleRuntime.ps1" -Root (Split-Path $pool -Parent) -Analyze)
 $summary.totalBytes=$summary.bytes+($summary.single|Measure-Object -Property bytes -Sum).Sum
 $summary|ConvertTo-Json -Depth 6
 return
}
if([IO.Path]::GetFullPath($PSScriptRoot) -ine (Split-Path $pool -Parent)){throw 'Run maintenance from the installed directory.'}
foreach($path in (Split-Path $pool -Parent),$pool,"$pool/maintenance.lock","$pool/maintenance.json","$PSScriptRoot/manual-startup.lock"){
 if((Test-Path -LiteralPath $path) -and (Get-Item -LiteralPath $path -Force).LinkType){throw 'Linked maintenance path refused'}
}
try{$lock=[IO.File]::Open("$pool/maintenance.lock",'OpenOrCreate','ReadWrite','None')}
catch [IO.IOException] {if($Daily){return};throw}
try {
 $state="$pool/maintenance.json"
 $date=[datetime]::Now.ToString('yyyy-MM-dd')
 if($Daily -and (Test-Path -LiteralPath $state)){
  $previous=Get-Content -LiteralPath $state -Raw | ConvertFrom-Json
  if($previous.date -eq $date){return}
 }
 $report=& python -I -B -X utf8 $tool --apply
 if($LASTEXITCODE){throw 'LanTest retention failed'}
 $entry=@{date=$date;history=($report|ConvertFrom-Json)}
 # Reuse the manual launcher guard only if no other game or startup owns it.
 try{
  $manual=[IO.File]::Open("$PSScriptRoot/manual-startup.lock",'OpenOrCreate','ReadWrite','None')
  try{$entry.single=@(& "$PSScriptRoot/Remove-ClosedSingleRuntime.ps1")}
  finally{$manual.Dispose()}
 }catch{
  $entry.singleDeferred=$true
  Write-Warning "Private WE cleanup deferred: $_"
 }
 $temp="$state.$([guid]::NewGuid().ToString('N')).tmp"
 $entry | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $temp -Encoding utf8
 [IO.File]::Move($temp,$state,$true)
 Write-Host "[LanTest] history $report"
}finally{$lock.Dispose()}
