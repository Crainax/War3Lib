param([string]$ScratchRoot=[IO.Path]::GetTempPath())
# Only fixtures and a counter callback. Never invoke cleanup or enumerate real processes.
. (Join-Path $PSScriptRoot 'CleanupWar3Output.ps1')
. 'D:\War3LanTest\manual\Identity.ps1'
$fixture=(New-Item -ItemType Directory -Path (Join-Path $ScratchRoot ('output-guard-'+[guid]::NewGuid().ToString('N')))).FullName
$game=Join-Path $fixture 'Game'
$null=New-Item -ItemType Directory $game
$gate=Join-Path $fixture 'manual-startup.lock'
[IO.File]::WriteAllText($gate,'')
$out=Join-Path $fixture 'Output'
$script:rows=@()
$script:manifests=@{}
$script:checks=0
$script:callbacks=0
function Get-CimInstance([string]$ClassName,[string]$Filter,[string]$ErrorAction){$script:rows}
function New-GameRow($Id,$Slot){
    $directory=switch($Slot){
        ManualPrimary {'D:\Program Files (x86)\Warcraft III Frozen Throne'}
        ManualSecondary {"$fixture\runtime\ManualSecondary\Game"}
        PoolA {"$fixture\pool\A\Game"}
        PoolB {"$fixture\pool\B\Game"}
        default {"$fixture\Other"}
    }
    [pscustomobject]@{ProcessId=$Id;ParentProcessId=$Id-1;CreationDate=[datetime]::UtcNow;class=$Slot;ExecutablePath="$directory\war3.exe";Name='war3.exe'}
}
function Assert-Guard([string]$Path,[string]$Expected=''){
    $before=$script:callbacks
    $actual=Invoke-OutputGuard $Path {$script:callbacks++} $fixture $game
    if(($Expected -and $actual -notlike "$Expected*") -or (!$Expected -and $actual) -or
        $script:callbacks -ne ($before+[int](!$Expected))){throw "Guard mismatch for $Path. Expected '$Expected', got '$actual'."}
    $script:checks++
}

$first=New-GameRow 310 'ManualPrimary'
$second=New-GameRow 320 'ManualSecondary'
$script:rows=@($first,$second,(New-GameRow 330 'PoolA'),(New-GameRow 340 'PoolB'))
$null=New-Item -ItemType Directory -Path "$fixture\runtime"
foreach($row in $first,$second){
    $id='20260101-000000-'+$row.ProcessId.ToString('x6')
    $dir="$fixture\sessions\$id"
    $null=New-Item -ItemType Directory -Force $dir
    $gameRoot=Split-Path $row.ExecutablePath -Parent
    $ticks=$row.CreationDate.Ticks.ToString()
    $client=@{pid=$row.ProcessId;creationUtcTicks=$ticks}
    $script:manifests[$row.class]=@{
        slot=$row.class;pid=$row.ProcessId;creationUtcTicks=$ticks;manualSchema=1;sessionId=$id;sessionPath=$dir
        clientPids=@($row.ProcessId);clientProcesses=@($client);clients=1;hostPid=$null;hostCreationUtcTicks=$null
        launcher=@{pid=$row.ParentProcessId;creationUtcTicks=($row.CreationDate.Ticks-10).ToString()}
        linkedMap=$false;launchedMapSha256='1'*64;automated=$false;launchMode='single'
        gamePath=$gameRoot;project='OutputGuardFixture';projectPath=$fixture
        sourceMap="$out\$($row.class)\map.w3x";launchedMap="$dir\single.w3x";session=$dir
        runtimeWE="$out\private\$($row.class)";logDir="$gameRoot\Logs"
    }
    $script:manifests[$row.class]|ConvertTo-Json -Depth 5|Set-Content "$dir\session.json"
    @{sessionId=$id}|ConvertTo-Json|Set-Content "$fixture\runtime\$($row.class).json"
    "$($row.ProcessId) 123 POOL_IDENTITY_V1 $ticks $($row.ExecutablePath)"|Set-Content "$dir\manual-context.log"
}
$second.ExecutablePath=$null # KKWE can hide the path. Require exact native evidence.
$state=Invoke-OutputGuard -Root $fixture -Primary $game
if($state.reason -or $state.sessions.Count -ne 2){throw 'Expected two manual sessions'}
Assert-Guard "$out\ManualPrimary\map.w3x" ManualPrimary
Assert-Guard "$out\ManualSecondary" ManualSecondary
Assert-Guard "$out\ManualSecondary\companion.dll" ManualSecondary
Assert-Guard "$out\private\ManualSecondary" ManualSecondary
Assert-Guard "$($script:manifests.ManualSecondary.logDir)\one.log" ManualSecondary
Assert-Guard $script:manifests.ManualSecondary.session ManualSecondary
Assert-Guard "$out\ManualSecondary-other"
Assert-Guard "$out\unrelated"

# A stale primary record cannot claim a reused PID. The secondary never changes slots.
$other="$out\unrelated"
$script:rows=@($second)
Assert-Guard "$out\ManualPrimary"
Assert-Guard "$out\ManualSecondary" ManualSecondary
$script:rows=@($first,$second)
$first.CreationDate=$first.CreationDate.AddSeconds(1)
Assert-Guard $other 'unverified manual session'
$KnownManualMap="$out\confirmed\old.w3x"
$KnownManualPid=$first.ProcessId
$KnownManualCreationTicks=$first.CreationDate.Ticks.ToString()
Assert-Guard "$out\confirmed" ManualPrimary
Assert-Guard $other
$script:rows=@($second,(New-GameRow 321 'ManualSecondary'))
Assert-Guard $other 'unknown game identity'
$script:rows=@((New-GameRow 355 'Unknown'))
$script:rows[0].ExecutablePath='D:\Other\war3.exe'
Assert-Guard $other 'unknown game identity'
$script:rows=@($second)
$m=$script:manifests.ManualSecondary
$m.runtimeWE='relative'
$m|ConvertTo-Json -Depth 5|Set-Content "$($m.session)\session.json"
Assert-Guard $other 'manual identity or session unreadable'
'stale proof'|Set-Content "$($m.session)\manual-context.log"
$second.ExecutablePath="$fixture\runtime\ManualSecondary\Game\war3.exe"
Assert-Guard $other 'unknown game identity'
'malformed json'|Set-Content "$($m.session)\session.json"
Assert-Guard $other 'unknown game identity'
$script:rows=@()
Assert-Guard $other
$lock=[IO.File]::Open($gate,'Open','ReadWrite','None')
try{Assert-Guard $other 'manual launch lock busy'}finally{$lock.Dispose()}
foreach($name in 'local_test_profile.launching.json','local_test_profile.transaction.json'){
    $game=(New-Item -ItemType Directory -Path (Join-Path $fixture $name)).FullName
    [IO.File]::WriteAllText((Join-Path $game $name),'{}')
    Assert-Guard $other 'unresolved manual profile or launch'
}
Write-Host "PASS $script:checks manual output guards. No cleanup performed."
