param([switch]$Apply,[string]$ReportPath,[string]$KnownManualMap,[int]$KnownManualPid,[string]$KnownManualCreationTicks)
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest

function Get-OutputManualState([string]$Primary,[string]$Root) {
    $state=@{reason='';sessions=@{}}
    try {
        foreach($marker in 'local_test_profile.transaction.json','local_test_profile.launching.json'){
            if(Test-Path -LiteralPath (Join-Path $Primary $marker)){
                $state.reason='unresolved manual profile or launch'
                return $state
            }
        }
        $filter="Name='war3.exe' OR Name LIKE 'Warcraft%' OR Name='ydhost.exe' OR Name='YDWEConfig.exe'"
        foreach($p in @(Get-CimInstance Win32_Process -Filter $filter -ErrorAction Stop)){
            $slot=Get-ManualProcessClass $p -Root $Root
            if($slot -in 'PoolA','PoolB'){continue} # Pool sessions and tickets are checked separately.
            if($slot -notin 'ManualPrimary','ManualSecondary' -or $state.sessions.ContainsKey($slot)){
                $state.reason='unknown game identity preserved'
                return $state
            }
            $ticks=$p.CreationDate.ToUniversalTime().Ticks.ToString()
            $m=Get-ManualSlotManifest $slot -Root $Root
            if(!$m -or $m.slot -ne $slot -or $m.pid -ne $p.ProcessId -or $m.creationUtcTicks -ne $ticks){
                # An explicitly confirmed legacy primary can have no managed session.
                if($slot -eq 'ManualPrimary' -and $KnownManualMap -and $KnownManualPid -eq $p.ProcessId -and $KnownManualCreationTicks -eq $ticks){
                    $paths=@($KnownManualMap)
                }else{
                    $state.reason='unverified manual session preserved'
                    return $state
                }
            }else{
                $paths=@($m.sourceMap,$m.launchedMap,$m.session,$m.runtimeWE,$m.logDir)
            }
            $references=@(foreach($path in $paths){
                if(!$path -or ![IO.Path]::IsPathFullyQualified($path)){throw 'Incomplete manual session paths'}
                [IO.Path]::GetFullPath($path).TrimEnd('\')
            })
            $state.sessions[$slot]=@{pid=$p.ProcessId;creationUtcTicks=$ticks;references=$references}
        }
    }catch{$state.reason='manual identity or session unreadable'}
    return $state
}

function Get-OutputManualReason($State,[string]$Target){
    if($State.reason){return $State.reason}
    foreach($slot in $State.sessions.Keys){
        $references=$State.sessions[$slot].references
        # Preserve the source map's working directory, including companion files.
        foreach($reference in @($references)+@([IO.Path]::GetDirectoryName($references[0]))){
            if($Target -ieq $reference -or $reference.StartsWith($Target+'\',[StringComparison]::OrdinalIgnoreCase) -or
                $Target.StartsWith($reference+'\',[StringComparison]::OrdinalIgnoreCase)){
                return "$slot session reference preserved"
            }
        }
    }
    return ''
}

function Invoke-OutputGuard([string]$Target,[scriptblock]$OnSafe,
        [string]$Root='D:\War3LanTest',[string]$Primary='D:\Program Files (x86)\Warcraft III Frozen Throne'){
    # Keep the startup lock only across the last identity check and this removal.
    # A racing launch, inaccessible guard or unresolved profile always defers deletion.
    try{$lease=[IO.File]::Open((Join-Path $Root 'manual-startup.lock'),'Open','Read','Read')}
    catch{
        $busy='manual launch lock busy or unavailable'
        if(!$Target){return @{reason=$busy;sessions=@{}}}
        return $busy
    }
    try{
        $state=Get-OutputManualState $Primary $Root
        if(!$Target){return $state}
        $reason=Get-OutputManualReason $state $Target
        if(!$reason){& $OnSafe}
        return $reason
    }finally{$lease.Dispose()}
}

if($MyInvocation.InvocationName -eq '.'){return} # Isolated guard tests.
. 'D:\War3LanTest\manual\Identity.ps1'
$project=Split-Path $PSScriptRoot -Parent
$output=[IO.Path]::GetFullPath((Join-Path $project 'Output'))
if($KnownManualMap){
    $KnownManualMap=[IO.Path]::GetFullPath($KnownManualMap)
    if(!$KnownManualMap.StartsWith($output+'\',[StringComparison]::OrdinalIgnoreCase) -or [IO.Path]::GetExtension($KnownManualMap) -notin '.w3x','.w3m' -or !$KnownManualPid -or !$KnownManualCreationTicks -or !(Test-Path -LiteralPath $KnownManualMap)){
        throw 'Manual identity requires an existing Output map and exact PID/creation time'
    }
}
$locks=@();$records=@();$manifestCache=@{}
try {
    $mode=if($Apply){'OpenOrCreate'}else{'Open'}
    $locks+=[IO.File]::Open((Join-Path $output 'agent_compile.lock'),$mode,'ReadWrite','None')
    $lock=[IO.File]::Open((Join-Path $output 'launcher/.build.lock'),$mode,'ReadWrite','ReadWrite')
    $locks+=$lock;$lock.Lock(0,1)
    $manual=Invoke-OutputGuard
    if($manual.reason){Write-Host "[Cleanup] $($manual.reason)"}
    foreach($slot in $manual.sessions.Keys){Write-Host "[Cleanup] preserving $slot PID=$($manual.sessions[$slot].pid)"}
    $candidates=@()
    foreach($engine in 'ydlua','innerjapi-1.49-9'){
        $path=Join-Path $output "launcher/engines/$engine"
        if(Test-Path $path){
            $candidates+=Get-ChildItem $path -Force | Where-Object Name -ne tests
            $candidates+=Get-ChildItem (Join-Path $path 'tests') -Directory -ErrorAction SilentlyContinue
        }
    }
    foreach($relative in 'launcher/incremental','font-native/WE','inner-font/WE'){
        $path=Join-Path $output $relative
        if(Test-Path -LiteralPath $path){$candidates+=Get-Item -LiteralPath $path}
    }
    foreach($relative in 'dz-font-memory','font-native','font-style','inner-font'){
        $path=Join-Path $output $relative
        if(Test-Path $path){$candidates+=Get-ChildItem $path -File | Where-Object Extension -in '.w3x','.obj','.o','.elf','.exp','.lib','.dll'}
    }
    $oldMap=Join-Path $output 'UITextFontUnlock-InnerJAPI.w3x'
    if(Test-Path $oldMap){$candidates+=Get-Item $oldMap}
    $tracked=@(& git -C $project -c core.quotepath=false ls-files -- Output output)
    if($LASTEXITCODE){throw 'Cannot verify tracked content'}
    foreach($candidate in $candidates){
        $target=[IO.Path]::GetFullPath($candidate.FullName)
        if(!$target.StartsWith($output+'\',[StringComparison]::OrdinalIgnoreCase)){throw 'Cleanup target outside Output'}
        $relative=[IO.Path]::GetRelativePath($project,$target).Replace('\','/')
        $reason=Get-OutputManualReason $manual $target
        $files=@()
        if($KnownManualMap -and ([IO.Path]::GetFullPath($KnownManualMap).StartsWith($target+'\',[StringComparison]::OrdinalIgnoreCase) -or [IO.Path]::GetFullPath($KnownManualMap) -ieq $target)){$reason='confirmed manual map preserved'}
        if($candidate.PSIsContainer){$items=@(Get-ChildItem -LiteralPath $target -Recurse -Force);$files=@($items|Where-Object {!$_.PSIsContainer})}else{$items=@();$files=@($candidate)}
        if(@(@($candidate)+$items|Where-Object {$_.Attributes -band [IO.FileAttributes]::ReparsePoint}).Count){$reason='link preserved'}
        if(@($tracked|Where-Object {$_ -ieq $relative -or $_.StartsWith($relative+'/',[StringComparison]::OrdinalIgnoreCase)}).Count){$reason='tracked content preserved'}
        # Keep checking ordinary process references, build workers and pool leases.
        $processes=@(Get-CimInstance Win32_Process | Where-Object ProcessId -ne $PID)
        foreach($p in $processes){
            if(($p.ExecutablePath -and $p.ExecutablePath.StartsWith($target,[StringComparison]::OrdinalIgnoreCase)) -or ($p.CommandLine -and $p.CommandLine.Replace('/','\').IndexOf($target,[StringComparison]::OrdinalIgnoreCase) -ge 0)){$reason='live process reference'}
            if($p.Name -in 'lua.exe','w3x2lni-lua.exe','w2l.exe','vjassc.exe' -and $p.CommandLine -and $p.CommandLine.Replace('/','\').IndexOf($project,[StringComparison]::OrdinalIgnoreCase) -ge 0){$reason='project build active'}
        }
        foreach($environment in 'A','B'){
            foreach($manifestFile in Get-ChildItem "D:/War3LanTest/pool/$environment/sessions" -Filter session.json -Recurse){
                try{
                    $cached=$manifestCache[$manifestFile.FullName]
                    if(!$cached -or $cached.stamp -ne $manifestFile.LastWriteTimeUtc.Ticks){
                        $cached=@{stamp=$manifestFile.LastWriteTimeUtc.Ticks;data=(Get-Content $manifestFile.FullName -Raw|ConvertFrom-Json)}
                        $manifestCache[$manifestFile.FullName]=$cached
                    }
                    $manifest=$cached.data
                }catch{$reason='unreadable session manifest';continue}
                if($manifest.PSObject.Properties['runnerPid'] -and $processes.ProcessId -contains $manifest.runnerPid){
                    if($manifest.sourceMap -and [IO.Path]::GetFullPath($manifest.sourceMap).StartsWith($target,[StringComparison]::OrdinalIgnoreCase)){$reason='active session source preserved'}
                }
            }
        }
        foreach($queue in 'D:/War3LanTest/pool/queue','D:/War3LanTest/queue'){
            foreach($ticket in Get-ChildItem $queue -Filter '*.json' -ErrorAction SilentlyContinue){
                try{$r=Get-Content $ticket.FullName -Raw|ConvertFrom-Json}catch{$reason='unreadable queue ticket';continue}
                if($r.state -notin 'WAITING','RUNNING'){continue}
                if($processes.ProcessId -contains $r.runnerPid){
                    $json=($r|ConvertTo-Json -Depth 8).Replace('\\','\').Replace('/','\')
                    if($json.IndexOf($target,[StringComparison]::OrdinalIgnoreCase) -ge 0){$reason='live queue reference'}
                }
            }
        }
        if(!$reason){foreach($file in $files){try{$probe=[IO.File]::Open($file.FullName,'Open','Read','None');$probe.Dispose()}catch{$reason='file in use';break}}}
        $bytes=0L;foreach($file in $files){$bytes+=$file.Length}
        if(!$reason -and $Apply){
            $reason=Invoke-OutputGuard $target {Remove-Item -LiteralPath $target -Recurse -Force}
        }
        $status=if($reason){'PRESERVED'}elseif($Apply){'REMOVED'}else{'CANDIDATE'}
        $records+=@{path=$target;bytes=$bytes;status=$status;reason=$reason}
    }
    if($Apply -and !$manual.reason){
        foreach($relative in 'launcher/engines/ydlua/tests','launcher/engines/ydlua','launcher/engines/innerjapi-1.49-9/tests','launcher/engines/innerjapi-1.49-9'){
            $empty=[IO.Path]::GetFullPath((Join-Path $output $relative))
            if(!$empty.StartsWith($output+'\',[StringComparison]::OrdinalIgnoreCase)){throw 'Empty directory outside Output'}
            if((Test-Path -LiteralPath $empty) -and !((Get-Item -LiteralPath $empty).Attributes -band [IO.FileAttributes]::ReparsePoint)){
                $null=Invoke-OutputGuard $empty {
                    try{[IO.Directory]::Delete($empty,$false)}catch [IO.IOException]{} # A nonempty/newly used directory stays intact.
                }
            }
        }
    }
}finally{foreach($item in $locks){$item.Dispose()}}
$removedBytes=0L;foreach($record in $records){if($record.status -eq 'REMOVED'){$removedBytes+=$record.bytes}}
$result=@{utc=[datetime]::UtcNow.ToString('o');apply=[bool]$Apply;manual=$manual;items=$records;removedBytes=$removedBytes}
if($ReportPath){$result|ConvertTo-Json -Depth 8|Set-Content -LiteralPath $ReportPath -Encoding utf8}
$records|Select-Object status,path,@{n='MiB';e={[math]::Round($_.bytes/1MB,1)}},reason|Format-Table -AutoSize
Write-Host ('Removed MiB: '+[math]::Round($result.removedBytes/1MB,1))
