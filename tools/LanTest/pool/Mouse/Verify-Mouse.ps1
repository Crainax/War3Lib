# Offline guard tests. No desktop access, queue admission or game startup.
#requires -Version 7
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
. "$PSScriptRoot/Mouse.ps1"
if (!('LanTest.PrivateMouse' -as [type])) { Add-Type -Path "$PSScriptRoot/PrivateMouse.cs" }
function Assert-Rejected([scriptblock]$Case,[string]$Expected) {
    try { & $Case } catch {
        if ($_.Exception.Message -notmatch $Expected) { throw }
        return
    }
    throw "Not rejected: $Case"
}
$sample = "$PSScriptRoot/hover-gold.json"
$parsed = Read-PoolMousePlan $sample 1
if ($parsed.steps[0].action -ne 'move') { throw 'Bad sample' }
$path = [IO.Path]::GetTempFileName()
try {
    $plan = @{ units='war3'; readyPattern='\[READY\]'; steps=@(@{slot=2;action='right';x=0.32;y=0.33}) }
    function Write-MouseFixture { $plan | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $path }
    Write-MouseFixture
    $valid = Read-PoolMousePlan $path 2
    if ($valid.steps[0].waitMs -ne 250) { throw 'Missing default wait' }
    Assert-Rejected { Read-PoolMousePlan $path 1 } 'launch slot'
    foreach ($change in @(@{action='key'},@{action='drag'},@{x=-1},@{x='0.1'},@{x=0.81},@{y=0.61},@{waitMs=30001},@{hwnd=1},@{slot=0})) {
        $original = $plan.steps[0]
        $plan.steps[0] = $original.Clone()
        foreach ($key in $change.Keys) { $plan.steps[0][$key]=$change[$key] }
        Write-MouseFixture
        Assert-Rejected { Read-PoolMousePlan $path 2 } 'Invalid'
        $plan.steps[0]=$original
    }
    $plan.loadDelayMs = 2000
    Write-MouseFixture
    Assert-Rejected { Read-PoolMousePlan $path 2 } 'exactly one'
} finally { [IO.File]::Delete($path) }
Assert-Rejected { [LanTest.PrivateMouse]::new('Default',1) } 'Invalid private desktop'
# Always use a nonexistent map, even if a guard regresses.
$pool = "$PSScriptRoot/.."
$opts = @{ MapPath="$path.missing"; MousePlan=$sample; OwnerId='negative'; SmokeSeconds=1 }
Assert-Rejected { & "$pool/../Start-LanTest.ps1" @opts } 'MousePlan requires'
Assert-Rejected { & "$pool/../Start-LanTest.ps1" @opts -Automated -PrepareOnly } 'MousePlan requires'
Assert-Rejected { & "$pool/../Start-LanTest.ps1" @opts -Automated -ManualJoin } 'MousePlan requires'
Assert-Rejected { & "$pool/Start-PoolTest.ps1" @opts -InteractiveDesktop } 'MousePlan requires'
Assert-Rejected { & "$pool/Start-PoolTest.ps1" @opts -ManualJoin } 'MousePlan requires'
'PASS: private-only modes, plan validation, default timing and desktop name guards'
