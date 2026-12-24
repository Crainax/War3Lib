param(
    [Parameter(Mandatory)][string]$MapPath,
    [Parameter(Mandatory)][string]$ProjectPath,
    [Parameter(Mandatory)][string]$Scene,
    [string]$ReadyPattern,
    [string]$CompletionPattern = $ReadyPattern,
    [string]$OwnerId = $env:CODEX_THREAD_ID,
    [string]$ClientLogDirectory,
    [ValidateRange(10,1800)][int]$TimeoutSeconds = 120,
    [switch]$UseScriptSlots,
    [switch]$LegacySizeCap,
    [string]$MousePlan,
    [switch]$KeepRawFrame,
    [ValidateRange(0,120)][int]$SmokeSeconds = 0
)
#requires -Version 7.0
$ErrorActionPreference = 'Stop'
if (!$OwnerId) { $OwnerId = "ui-capture-$PID" }
if ($SmokeSeconds) {
    if (!$MousePlan -or $ReadyPattern -or $CompletionPattern) { throw 'Visual smoke mode requires MousePlan without assertion patterns.' }
} elseif (!$ReadyPattern) { throw 'Visual assertion runs require ReadyPattern.' }
if ($Scene -notmatch '^[\p{L}\p{N}_-]+$') { throw 'Use letters, numbers, underscores or hyphens for Scene.' }
$project = Get-Item -LiteralPath $ProjectPath
$options = @{
    Scene = $Scene
    KeepRawFrame = [bool]$KeepRawFrame
    Project = $project.Name
    ReadyPattern = [regex]::new([string]$ReadyPattern)
    CaptureAfterPlan = [bool]$SmokeSeconds
    TimeoutSeconds = $TimeoutSeconds
}
$run = @{
    Environment = 'Auto'
    Renderer = 'OpenGL'
    Clients = 1
    OwnerId = $OwnerId
    MapPath = $MapPath
    ProjectPath = $project.FullName
    ClientLogDirectory = $ClientLogDirectory
    CompletionPattern = $CompletionPattern
    SmokeSeconds = $SmokeSeconds
    TimeoutSeconds = $TimeoutSeconds
    UseScriptSlots = $UseScriptSlots
    LegacySizeCap = $LegacySizeCap
    RuntimeAdapter = Join-Path $PSScriptRoot 'Capture-Frame.ps1'
    AdapterOptions = $options
}
if ($PSBoundParameters.ContainsKey('MousePlan')) {
    if (!$MousePlan) { throw 'Specify a mouse plan file.' }
    $run.MousePlan = (Resolve-Path -LiteralPath $MousePlan).Path
}
$visualMap = Join-Path ([IO.Path]::GetTempPath()) ("war3-visual-" + [guid]::NewGuid() + [IO.Path]::GetExtension($MapPath))
$previous = $env:WAR3_FRAME_DIRECTORY
try {
    if ($SmokeSeconds) {
        # Use the packaged map as-is, without modifying even a temporary copy.
        & 'D:/War3LanTest/pool/Start-PoolTest.ps1' @run
        return
    }
    [IO.File]::Copy((Resolve-Path -LiteralPath $MapPath).Path, $visualMap, $false)
    & 'D:/War3/tools/w3x2lni/bin/w3x2lni-lua.exe' (Join-Path $PSScriptRoot 'quiet_test_output.lua') $visualMap
    if ($LASTEXITCODE -ne 0) { throw 'Visual test map preparation failed.' }
    $run.MapPath = $visualMap
    & 'D:/War3LanTest/pool/Start-PoolTest.ps1' @run
} finally {
    $env:WAR3_FRAME_DIRECTORY = $previous
    if (Test-Path -LiteralPath $visualMap) { Remove-Item -LiteralPath $visualMap }
}
