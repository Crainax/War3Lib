if($PSVersionTable.PSVersion.Major -lt 7){& pwsh.exe -NoProfile -File $PSCommandPath;exit $LASTEXITCODE}
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'LocalTestProfile.ps1')
function Get-RunningProfileGame {}
$testRoot=Join-Path $env:TEMP ('war3-profile-test-'+[char]0x6D4B+[guid]::NewGuid().ToString('N'))
$game=Join-Path $testRoot 'game'; $we=Join-Path $testRoot 'we'
New-Item -ItemType Directory -Path $game,(Join-Path $we 'bin') -Force | Out-Null
$cfg=Join-Path $we 'bin/EverConfig.cfg'
Write-ProfileText $cfg "[Other]`r`nKeep=1`r`n[MapTest]`r`nEnableMlScript=0`r`nMlScriptFolder=old`r`nWindow=1`r`n"
$state=@{version=1;owners=@{};hashes=@{}}
$originalHashes=@{}
foreach($name in $script:ProfileIniNames){
 $active=Join-Path $game ($name+'.ini')
 Write-ProfileText $active ("[DzAPI]`r`nOriginal=42`r`nChinese="+[char]0x6676+[char]0x77F3+"`r`nLong="+('z'*20000)+"`r`n")
 Copy-Item $active (Join-Path $game ($name+'_War3Lib.ini'))
 $state.owners[$name]='War3Lib';$state.hashes[$name]=Get-ProfileHash $active
 $originalHashes[$name]=Get-ProfileHash $active
}
Write-ProfileText (Join-Path $game 'local_test_profile.json') ($state|ConvertTo-Json)
$x=Join-Path $testRoot 'Xlimon';$w=Join-Path $testRoot 'War3Lib';$lh=Join-Path $testRoot 'LH'
Switch-LocalTestProfile $x $game $we
foreach($name in $script:ProfileIniNames){
 $active=Join-Path $game ($name+'.ini')
 if((Get-Content $active -Raw) -match 'Original'){throw 'Leaked old archive'}
 Add-Content $active 'GameWrite=189'
}
Switch-LocalTestProfile $w $game $we
foreach($name in $script:ProfileIniNames){
 if((Get-Content (Join-Path $game ($name+'_Xlimon.ini')) -Raw) -notmatch 'GameWrite=189'){throw 'Lost game write'}
 if((Get-ProfileHash (Join-Path $game ($name+'.ini'))) -ne $originalHashes[$name]){throw 'Lost original bytes (including Unicode and long content)'}
}
# Project file edits survive when active file did not change.
Add-Content (Join-Path $game 'dz_w3_plugin_War3Lib.ini') 'ManualEdit=1'
Switch-LocalTestProfile $w $game $we
if((Get-Content (Join-Path $game 'dz_w3_plugin.ini') -Raw) -notmatch 'ManualEdit=1'){throw 'Lost project edit'}
$stamp=[datetime]::UtcNow.AddDays(-1)
foreach($name in $script:ProfileIniNames){
 $active=Join-Path $game ($name+'.ini')
 $saved=Join-Path $game ($name+'_War3Lib.ini')
 Write-ProfileText $active 'game edit'
 Write-ProfileText $saved 'project edit'
 [IO.File]::SetLastWriteTimeUtc($active,$stamp)
 $offset=if($name -eq 'dz_w3_plugin'){-5}else{5}
 [IO.File]::SetLastWriteTimeUtc($saved,$stamp.AddMinutes($offset))
}
Switch-LocalTestProfile $lh $game $we
foreach($name in $script:ProfileIniNames){
 $expected=if($name -eq 'dz_w3_plugin'){'game edit'}else{'project edit'}
 if([IO.File]::ReadAllText((Join-Path $game ($name+'_War3Lib.ini'))) -ne $expected){throw "Wrong outgoing winner: $name"}
 if([IO.File]::ReadAllText((Join-Path $game ($name+'.ini'))) -match 'edit'){throw 'Outgoing edit leaked into LH'}
}
$active=Join-Path $game 'dz_w3_plugin.ini'
$saved=Join-Path $game 'dz_w3_plugin_LH.ini'
foreach($offset in 5,0){
 Write-ProfileText $active "game $offset"
 Write-ProfileText $saved "project $offset"
 [IO.File]::SetLastWriteTimeUtc($active,$stamp)
 [IO.File]::SetLastWriteTimeUtc($saved,$stamp.AddMinutes($offset))
 Switch-LocalTestProfile $lh $game $we
 $expected=if($offset){"project $offset"}else{"game $offset"}
 if([IO.File]::ReadAllText($active) -ne $expected -or [IO.File]::ReadAllText($saved) -ne $expected){throw "Wrong same-project winner: $offset"}
}
if(!(Test-Path (Join-Path $lh 'CloudScripts/main.lua'))){throw 'Missing empty entry'}
if((Get-Content $cfg -Raw) -notmatch 'Keep=1' -or (Get-Content $cfg -Raw) -notmatch 'Window=1'){throw 'Other config lost'}
if(Test-Path (Join-Path $game 'local_test_profile.transaction.json')){throw 'Journal leaked'}
# Deterministic interrupted-transaction recovery.
$active=Join-Path $game 'dz_w3_plugin.ini';$bytes=[IO.File]::ReadAllBytes($active)
$journal=Join-Path $game 'local_test_profile.transaction.json'
Write-ProfileText $journal (ConvertTo-Json -InputObject @(@{path=$active;existed=$true;data=[Convert]::ToBase64String($bytes);afterHash=(Get-ProfileBytesHash ([Text.Encoding]::UTF8.GetBytes('partial write')))}))
Write-ProfileText $active 'partial write'
Switch-LocalTestProfile $lh $game $we
if([Convert]::ToBase64String([IO.File]::ReadAllBytes($active)) -ne [Convert]::ToBase64String($bytes)){throw 'Recovery failed'}
# Newer data must block recovery before ANY record is restored.
$other=Join-Path $game 'kkapi_local_plugin.ini'
$oldOther=[IO.File]::ReadAllBytes($other)
Write-ProfileText $active 'newer-player-data'
Write-ProfileText $other 'transaction-write'
$records=@(
 @{path=$other;existed=$true;data=[Convert]::ToBase64String($oldOther);afterHash=(Get-ProfileHash $other)},
 @{path=$active;existed=$true;data=[Convert]::ToBase64String($bytes);afterHash=(Get-ProfileBytesHash ([Text.Encoding]::UTF8.GetBytes('transaction-write')))}
)
Write-ProfileText $journal (ConvertTo-Json -InputObject $records)
$blocked=$false
try { Restore-ProfileTransaction $journal } catch { if($_ -match 'Recovery conflict'){$blocked=$true}else{throw} }
if(!$blocked -or [IO.File]::ReadAllText($active) -ne 'newer-player-data' -or [IO.File]::ReadAllText($other) -ne 'transaction-write' -or !(Test-Path $journal)){throw 'Recovery overwrote newer data or partially restored'}
# Legacy journals lack an after-image: uncertain data must also remain untouched.
$records[1].Remove('afterHash')
Write-ProfileText $journal (ConvertTo-Json -InputObject $records)
$blocked=$false
try { Restore-ProfileTransaction $journal } catch { if($_ -match 'Recovery conflict'){$blocked=$true}else{throw} }
if(!$blocked -or [IO.File]::ReadAllText($active) -ne 'newer-player-data'){throw 'Unsafe legacy recovery'}
Remove-Item -LiteralPath $journal
Write-ProfileBytes $active $bytes
Write-ProfileBytes $other $oldOther
# Interrupted recovery is idempotent: one record already restored, another at after-image.
Write-ProfileText $other 'transaction-write'
$records[1].afterHash=Get-ProfileBytesHash ([Text.Encoding]::UTF8.GetBytes('transaction-write'))
Write-ProfileText $journal (ConvertTo-Json -InputObject $records)
Restore-ProfileTransaction $journal
if((Get-ProfileHash $other) -ne (Get-ProfileBytesHash $oldOther)){throw 'Interrupted recovery failed'}
# Missing outgoing copy is reconstructed from the latest active data, not treated as conflict.
Remove-Item -LiteralPath (Join-Path $game 'dz_w3_plugin_LH.ini')
Add-Content $active 'LastSession=999'
Switch-LocalTestProfile $w $game $we
if([IO.File]::ReadAllText((Join-Path $game 'dz_w3_plugin_LH.ini')) -notmatch 'LastSession=999'){throw 'Missing outgoing profile lost latest data'}
# Fail after one INI replacement: all transaction-owned changes must roll back exactly.
$beforeFiles=@{}
Get-ChildItem -LiteralPath $game -File | ForEach-Object {$beforeFiles[$_.FullName]=Get-ProfileHash $_.FullName}
$beforeFiles[$cfg]=Get-ProfileHash $cfg
$script:OriginalProfileWriter=${function:Write-ProfileBytes}
$script:IniWrites=0
function Write-ProfileBytes([string]$File, [byte[]]$Bytes) {
    if($File.EndsWith('.ini')) {
        $script:IniWrites++
        if($script:IniWrites -eq 2){throw 'Injected write failure'}
    }
    & $script:OriginalProfileWriter $File $Bytes
}
$blocked=$false
try { Switch-LocalTestProfile $lh $game $we } catch { if($_ -match 'Injected write failure'){$blocked=$true}else{throw} }
finally { Set-Item Function:Write-ProfileBytes $script:OriginalProfileWriter }
if(!$blocked){throw 'Failure was not injected'}
foreach($file in $beforeFiles.Keys){if((Get-ProfileHash $file) -ne $beforeFiles[$file]){throw "Rollback lost bytes: $file"}}
if(Test-Path $journal){throw 'Successful rollback left a journal'}
# A pending launch must prevent switching even when no game process is visible yet.
$pending=Join-Path $game 'local_test_profile.launching.json'
Write-ProfileText $pending '{}'
$before=Get-ProfileHash $active
$blocked=$false
try { Switch-LocalTestProfile $lh $game $we } catch { if($_ -match 'launch is unresolved'){$blocked=$true}else{throw} }
if(!$blocked -or (Get-ProfileHash $active) -ne $before){throw 'Pending launch allowed a switch'}
function Get-RunningProfileGame {}
$blocked=$false
try { Wait-ProfileGameLaunch $pending 123 ([datetime]::UtcNow.AddSeconds(-1)) 1 } catch { if($_ -match 'startup unconfirmed'){$blocked=$true}else{throw} }
if(!$blocked -or !(Test-Path $pending)){throw 'Timed out launch became switchable'}
function Get-RunningProfileGame { [pscustomobject]@{Name='war3.exe';ProcessId=124;ParentProcessId=123;CreationDate=[datetime]::UtcNow;ExecutablePath='D:\human\war3.exe'} }
Wait-ProfileGameLaunch $pending 123 ([datetime]::UtcNow.AddSeconds(-1)) 1
if(Test-Path $pending){throw 'Observed launch did not clear marker'}
$blocked=$false
try { Switch-LocalTestProfile $lh $game $we } catch { if($_ -match 'environment is busy'){$blocked=$true}else{throw} }
if(!$blocked -or (Get-ProfileHash $active) -ne $before){throw 'Running game allowed a switch'}
function Get-RunningProfileGame { foreach($name in 'A','B'){[pscustomobject]@{Name='war3.exe';ProcessId=10;ParentProcessId=20;CreationDate=[datetime]::UtcNow;ExecutablePath="D:\War3LanTest\pool\$name\Game\war3.exe"}} }
Switch-LocalTestProfile $lh $game $we
Write-ProfileText $pending '{}'
$blocked=$false
try { Wait-ProfileGameLaunch $pending 20 ([datetime]::UtcNow.AddSeconds(-1)) 1 } catch { $blocked=$true }
if(!$blocked -or !(Test-Path $pending)){throw 'Pool client mistaken for human launch'}
function Get-RunningProfileGame { [pscustomobject]@{Name='war3.exe';ProcessId=999999;ParentProcessId=0;CreationDate=[datetime]::UtcNow;ExecutablePath=$null} }
$blocked=$false
try { Assert-GameStopped } catch {$blocked=$true}
if(!$blocked){throw 'Unknown game bypassed profile protection'}
Write-Host 'PASS: A/B coexistence classification, unknown preservation and exact new-child confirmation'
$pool=Join-Path $testRoot 'pool';$session=Join-Path $pool 'A/sessions/fixture'
$null=New-Item -ItemType Directory -Force $session
$created=[datetime]::UtcNow
$hidden=[pscustomobject]@{Name='war3.exe';ProcessId=42;ParentProcessId=41;CreationDate=$created;ExecutablePath=$null}
$ticks=$created.ToUniversalTime().Ticks.ToString()
@{clientProcesses=@(@{pid=42;creationUtcTicks=$ticks;expectedName='LanP1'});launchers=@(@{pid=41;name='LanP1'})}|ConvertTo-Json -Depth 5|Set-Content (Join-Path $session 'session.json')
"42 123 POOL_IDENTITY_V1 $ticks $([IO.Path]::GetFullPath((Join-Path $pool 'A/Game/war3.exe')))"|Set-Content (Join-Path $session 'context-LanP1.log') -Encoding utf8
if(!(Test-IsolatedProfileGame $hidden $pool)){throw 'Exact hidden pool identity rejected'}
$hidden.CreationDate=$created.AddSeconds(1)
if(Test-IsolatedProfileGame $hidden $pool){throw 'Reused PID accepted'}
Write-Host 'PASS: hidden-path pool identity evidence and PID reuse rejection'
Write-Host "PASS switching, persistence, manual edits, conflicts, initialization, atomic recovery, newer-data preservation, missing outgoing copy, pending/running launch. Fixtures: $testRoot"

# A1 uses only synthetic identities and isolated files below the fixture root.
. 'D:\War3LanTest\manual\Session.ps1'
. 'D:\War3LanTest\manual\SessionLog.ps1'
. 'D:\War3LanTest\pool\PoolConfiguration.ps1'
function Assert-PlainPath([string]$Path) {if(!(Test-Path -LiteralPath $Path)){throw 'Missing fixture path'}}
function Assert-Rejected([scriptblock]$Action,[string]$Why){
    $rejected=$false
    try{& $Action|Out-Null}catch{$rejected=$true}
    if(!$rejected){throw "Expected rejection: $Why"}
}
foreach($case in @(
    @{items=@();target='ManualPrimary'},
    @{items=@('ManualPrimary');target='ManualSecondary'},
    @{items=@('ManualSecondary');target='ManualPrimary'},
    @{items=@('PoolA','PoolB');target='ManualPrimary'}
)){
    if((Select-ManualSlot $case.items) -ne $case.target){throw 'Wrong allocation'}
}
Assert-Rejected {Select-ManualSlot @('ManualPrimary','ManualSecondary')} 'two clients'
Assert-Rejected {Select-ManualSlot @('Unknown')} 'unknown identity'
Assert-Rejected {Select-ManualSlot @('ManualPrimary','PoolA')} 'A1 blocks secondary with pool'
Assert-Rejected {Select-ManualSlot @('ManualSecondary','ManualSecondary')} 'duplicates'
function Get-ManualProcesses {}
Assert-Rejected {Get-ManualAllocation $game} 'pending launch'
Remove-Item -LiteralPath $pending
Write-ProfileText $journal '[]'
Assert-Rejected {Get-ManualAllocation $game} 'unresolved transaction'
Remove-Item -LiteralPath $journal
$dst=Join-Path $testRoot 'secondary'
$run=Join-Path $testRoot 'session'
$null=New-Item -ItemType Directory -Path $dst,$run
$plan=Get-ManualSeedPlan $game 'LH'
$before=Get-ProfileHash $active
$copied=Copy-ManualSeeds $plan $game $dst
if($copied.dz_w3_plugin -ne $before){throw 'Live snapshot mismatch'}
foreach($name in 'dz_w3_plugin','kkapi_local_plugin'){
    $savedBytes=[IO.File]::ReadAllBytes($plan.inputs[$name])
    Write-ProfileText $plan.inputs[$name] 'racing change'
    Assert-Rejected {Copy-ManualSeeds $plan $game $dst} 'INI pair changed'
    Write-ProfileBytes $plan.inputs[$name] $savedBytes
}
$otherPlan=Get-ManualSeedPlan $game 'War3Lib'
$otherCopy=Copy-ManualSeeds $otherPlan $game $dst
if($otherCopy.kkapi_local_plugin -ne (Get-ProfileHash "$game\kkapi_local_plugin_War3Lib.ini")){throw 'Cross-project seed mismatch'}
Write-ProfileText "$dst\kkapi_local_plugin.ini" 'secondary write'
Confirm-ManualSeedPlan $otherPlan $game
$cloudFiles=Copy-ManualCloud $lh $run
if($cloudFiles['main.lua'] -ne (Get-ProfileHash "$lh\CloudScripts\main.lua")){throw 'Cloud snapshot mismatch'}
$source="$testRoot\output.w3x"
Write-ProfileText $source 'V1'
$hash=Copy-ManualMap $source "$run\single.w3x"
$lease=[IO.File]::Open("$run\single.w3x",'Open','Read','Read')
try{
    [IO.File]::WriteAllText($source,'V2')
    if($hash -ne (Get-ProfileHash "$run\single.w3x") -or (Get-ProfileHash $source) -eq $hash){throw 'Shared map lock'}
}finally{$lease.Dispose()}
$meta=@{gamePath=$dst;launchedMap="$run\single.w3x";launchedMapSha256=$hash}
$null=New-Item -ItemType Directory -Path "$dst\Maps\Test" -Force
Copy-Item "$run\single.w3x" "$dst\Maps\Test\WorldEditTestMap.w3x"
$cmd='"war3.exe" -loadfile "Maps\Test\WorldEditTestMap.w3x"'
Confirm-ManualLoadedMap $meta @($cmd)
Write-ProfileText $meta.loadedMap 'stale transfer'
Assert-Rejected {Confirm-ManualLoadedMap $meta @($cmd)} 'wrong KKWE map'
Write-ProfileText "$game\primary.log" 'primary alive'
Write-ProfileText "$dst\old.log" 'old file updated'
$m=@{logDir=$dst;logBaseline=@('old.log')}
if(Get-ManualLogCandidate $m){throw 'Reused old log'}
Write-ProfileText "$dst\secondary.log" 'secondary'
if((Get-ManualLogCandidate $m) -ne "$dst\secondary.log"){throw 'Wrong log'}
Write-ProfileText "$dst\ambiguous.log" 'unexpected'
Assert-Rejected {Get-ManualLogCandidate $m} 'ambiguous new logs'
Assert-Rejected {Get-ManualLogDirectory $lh $dst '..\foreign'} 'log traversal'
$lockPath=Join-Path $testRoot 'startup.lock'
$first=Enter-ManualStartup $lockPath
try{
    $rejected=$false
    try{$null=Enter-ManualStartup $lockPath 0}catch{if($_.Exception.Message -notlike '*交接*'){throw};$rejected=$true}
    if(!$rejected){throw 'Simultaneous launch entered twice'}
}finally{$first.Dispose()}
$second=Enter-ManualStartup $lockPath 1
$second.Dispose()
foreach($id in 'War3Lib','Xlimon','LH','PhantomOrbit'){
    $mock=Join-Path $testRoot $id
    $null=New-Item -ItemType Directory -Force "$mock\script"
    [IO.File]::WriteAllText("$mock\script\init.lua","package.log_dir = '$id\\logs\\'")
    if((Get-ManualLogDirectory $mock $dst '') -ne "$dst\$id\logs"){throw "Wrong relative log path $id"}
}
if((Get-ManualLogDirectory $lh $dst 'logs/LuaLib') -ne "$dst\logs\LuaLib"){throw 'Explicit log root ignored'}
$empty=Get-ManualSeedPlan $game 'PhantomOrbit'
$null=Copy-ManualSeeds $empty $game $dst
if((Get-Content "$dst\kkapi_local_plugin.ini" -Raw) -notmatch 'MLS-MsGetEnvType=-1' -or
   (Test-Path "$game\kkapi_local_plugin_PhantomOrbit.ini")){throw 'New profile must stay private'}
Write-Host 'PASS: overlapping handoff blocked and lock released, five project path fixtures and new profile isolation'
Write-Host 'PASS: A1 allocation, markers, both INI races, cross-project snapshot, physical map, KKWE transfer and session-specific log selection'
# 日志等待只使用本局身份和游戏目录。局部 mock 不能影响其他用例。
& {
    $root=Join-Path $testRoot 'manual-log'
    $dst=Join-Path $root 'secondary'
    $other=Join-Path $root 'primary'
    $null=New-Item -ItemType Directory -Path "$dst\Errors","$dst\logs","$other\Errors"
    $start=[datetime]::UtcNow.AddMinutes(-2)
    $m=@{sessionId='20261230-085100-abc123';slot='ManualSecondary';sessionPath="$root\session"
         gamePath=$dst;logDir="$dst\logs";logBaseline=@();startedUtc=$start.ToString('o')
         pid=90000021;creationUtcTicks=$start.Ticks.ToString();launcher=@{pid=90000020}}
    $logFixtureOwner=@{alive=$false;current=$m}
    function Test-ManualLogOwner($Manifest){return $logFixtureOwner.alive}
    function Get-ManualSlotManifest($Slot){return $logFixtureOwner.current}
    function Start-Sleep {throw 'UNEXPECTED_LOG_POLL'}
    function Get-ImmediateLogFailure {
        $timer=[Diagnostics.Stopwatch]::StartNew()
        $message=$null
        try{$null=Wait-ManualLog $m 60}catch{$message=$_.Exception.Message}
        if(!$message -or $message -match 'UNEXPECTED_LOG_POLL' -or $timer.Elapsed.TotalSeconds -ge 3){
            throw "Expected immediate log failure: $message"
        }
        return $message
    }
    function Write-CrashFixture($Dir,$Name,[datetime]$When){
        $file=Join-Path $Dir "Errors\$Name Crash.txt"
        $body=@(
            "Program:`t$Dir\war3.exe"
            "Exception:`t0xC0000005 (ACCESS_VIOLATION) at 0023:762CA295"
            '    Stack Trace (Manual)'
            'Address  Frame    Logical addr  Module'
            '762CA295 00DDEF88 0001:00029295 C:\Windows\System32\MSCTF.dll'
            '7101B255 00DDF3F0 0001:0003A255 C:\Windows\SYSTEM32\OPENGL32.dll'
        )
        [IO.File]::WriteAllLines($file,[string[]]$body)
        [IO.File]::SetCreationTimeUtc($file,$When)
        [IO.File]::SetLastWriteTimeUtc($file,$When)
        return $file
    }
    $null=Write-CrashFixture $dst 'expired' $start.AddSeconds(-1)
    $null=Write-CrashFixture $dst 'equal' $start
    $null=Write-CrashFixture $other 'foreign' $start.AddSeconds(30)
    [IO.File]::WriteAllText("$dst\Errors\current.txt",'0xC0000005')
    [IO.File]::WriteAllText("$dst\logs\later-session.log",'other session')
    $msg=Get-ImmediateLogFailure
    if($msg -notmatch '退出|身份|PID' -or $msg -match 'Crash\.txt|C0000005|MSCTF|OpenGL'){
        throw "Expired, unrelated or other-slot crash claimed: $msg"
    }
    $crash=Write-CrashFixture $dst 'current' $start.AddSeconds(10)
    foreach($alive in $false,$true){
        $logFixtureOwner.alive=$alive
        $msg=Get-ImmediateLogFailure
        foreach($token in '0xC0000005','MSCTF.dll','OpenGL',$crash){
            if(!$msg.Contains($token,[StringComparison]::OrdinalIgnoreCase)){throw "Missing $token in crash summary: $msg"}
        }
    }
    # 旧会话未等到日志时，槽位已被另一局复用，不能接管新局日志或崩溃。
    $logFixtureOwner.alive=$false
    $logFixtureOwner.current=$m.Clone()
    $logFixtureOwner.current.sessionId='20261230-085200-bcd234'
    $logFixtureOwner.current.sessionPath="$root\later-session"
    $logFixtureOwner.current.pid=90000022
    $msg=Get-ImmediateLogFailure
    if($msg -notmatch '退出|身份|PID|槽位|会话' -or $msg -match 'Crash\.txt|C0000005|MSCTF|OpenGL'){
        throw "Claimed another session's crash: $msg"
    }
    Write-Host 'PASS: immediate exit, current crash summary, stale and foreign session rejection'
}
