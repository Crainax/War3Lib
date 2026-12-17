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
    # Exercise each schema and verify that the evidence copy is redacted.
    $plan.steps = @(
        @{slot=1;action='drag';x=0.2;y=0.3;toX=0.6;toY=0.4}
        @{slot=1;action='wheel';x=0.5;y=0.2;ticks=-3}
        @{slot=1;action='key';key='k'}
        @{slot=2;action='text';text='Sample 456'}
    )
    Write-MouseFixture
    $valid = Read-PoolMousePlan $path 2
    if ($valid.steps[0].segments -ne 8 -or $valid.steps[0].durationMs -ne 800 -or
        $valid.steps[1].intervalMs -ne 150 -or $valid.steps[2].holdMs -ne 100 -or
        $valid.steps[3].intervalMs -ne 70) { throw 'Unexpected input timing defaults' }
    $summary = Get-PoolInputSummary $valid | ConvertFrom-Json -AsHashtable
    if ($summary.steps[2].key -ne '[redacted]' -or $summary.steps[3].text -ne '[redacted: 10 chars]' -or
        $valid.steps[3].text -cne 'Sample 456' -or $valid.steps[2].key -cne 'k') { throw 'Redaction failure' }
    $cases = @(
        @{i=0;field='toY';value=0.61}, @{i=0;field='toX';value=-1},
        @{i=0;field='segments';value=0}, @{i=0;field='durationMs';value=50},
        @{i=0;field='toY';value=$null}, @{i=0;field='key';value='q'},
        @{i=1;field='ticks';value=0}, @{i=1;field='ticks';value=-21},
        @{i=1;field='ticks';value=1.5}, @{i=1;field='intervalMs';value=-1},
        @{i=2;field='key';value='Alt+F4'}, @{i=2;field='key';value=' '},
        @{i=2;field='key';value=65}, @{i=2;field='holdMs';value=2001},
        @{i=3;field='text';value=''}, @{i=3;field='text';value=('a'*129)},
        @{i=3;field='text';value="a$([char]13)b"}, @{i=3;field='text';value='中文'},
        @{i=3;field='intervalMs';value=0}, @{i=3;field='x';value=0.2}
    )
    foreach ($case in $cases) {
        $original = $plan.steps[$case.i]
        $plan.steps[$case.i] = $original.Clone()
        $plan.steps[$case.i][$case.field] = $case.value
        Write-MouseFixture
        Assert-Rejected { Read-PoolMousePlan $path 2 } 'Invalid'
        $plan.steps[$case.i] = $original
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
'PASS: private-only modes, input schemas, redaction, default timing and desktop name guards'
