param([string]$Root=$PSScriptRoot,[switch]$Analyze)
$ErrorActionPreference='Stop'
if([IO.Path]::GetFullPath($Root) -ine 'D:\War3LanTest' -or (Get-Item -LiteralPath $Root -Force).LinkType){throw 'Unexpected single runtime root'}
# Caller holds manual-startup.lock; defer while any game or launcher is present.
function Test-SingleRuntimeBusy {
    return @(Get-CimInstance Win32_Process -Filter "Name='war3.exe' OR Name='ydhost.exe' OR Name='YDWEConfig.exe'").Count -gt 0
}
if (Test-SingleRuntimeBusy) { if($Analyze){Write-Verbose 'Private WE cleanup deferred while a game or launcher is running.'};return }
$sessions = [IO.Path]::GetFullPath((Join-Path $Root 'sessions'))
if((Get-Item -LiteralPath $sessions -Force).LinkType){throw 'Linked sessions directory'}
foreach ($folder in Get-ChildItem -LiteralPath $sessions -Directory) {
    if(Test-Path -LiteralPath (Join-Path $folder.FullName '.keep')){continue}
    if ($folder.LinkType -or $folder.Name -notmatch '^\d{8}-\d{6}-[a-f0-9]{6}$') { continue }
    $we = Join-Path $folder.FullName 'WE'
    $map = Join-Path $folder.FullName 'single.w3x'
    if (!(Test-Path -LiteralPath $we) -and !(Test-Path -LiteralPath $map)) { continue }
    $record = Join-Path $folder.FullName 'session.json'
    if (!(Test-Path -LiteralPath $record)) { continue }
    $result=Join-Path $folder.FullName 'result.json'
    if(!(Test-Path -LiteralPath $result) -or (Get-Item -LiteralPath $record).LinkType -or (Get-Item -LiteralPath $result).LinkType){continue}
    try {
        $m = Get-Content -LiteralPath $record -Raw | ConvertFrom-Json -AsHashtable
        $status=(Get-Content -LiteralPath $result -Raw | ConvertFrom-Json).status
    }catch{continue}
    if($status -ne 'MANUAL' -or $m.automated -isnot [bool] -or $m.automated -or $m.clients -ne 1 -or
       @($m.clientProcesses).Count -ne 1 -or @($m.clientPids).Count -ne 1 -or
       $m.clientProcesses[0].pid -ne $m.clientPids[0] -or !$m.clientProcesses[0].creationUtcTicks){continue}
    if((Test-Path -LiteralPath $map) -and ((Get-Item -LiteralPath $map).LinkType -or (Get-FileHash -LiteralPath $map).Hash -ne $m.launchedMapSha256)){continue}
    if ($m['launchMode'] -ne 'single' -or $m.session -ine $folder.FullName -or $m['launchedMap'] -ine $map) { continue }
    [long]$bytes=0
    if (Test-Path -LiteralPath $we) {
        $item = Get-Item -LiteralPath $we -Force
        if (!$item.PSIsContainer -or $item.LinkType -or $item.FullName -ine (Join-Path $sessions ($folder.Name+'\WE'))) { continue }
        $children=@(Get-ChildItem -LiteralPath $we -Recurse -Force)
        if ($children | Where-Object { $_.LinkType -or $_.Name -eq '.keep' -or ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) }) { continue }
        $bytes+=($children | Where-Object { !$_.PSIsContainer } | Measure-Object Length -Sum).Sum
        if(!$Analyze){
            if((Test-SingleRuntimeBusy) -or (Test-Path -LiteralPath (Join-Path $folder.FullName '.keep'))){return}
            Remove-Item -LiteralPath $item.FullName -Recurse -Force
        }
    }
    if ((Test-Path -LiteralPath $map) -and !(Get-Item -LiteralPath $map).LinkType -and (Get-FileHash -LiteralPath $map).Hash -eq $m.launchedMapSha256) {
        $bytes+=(Get-Item -LiteralPath $map).Length
        if(!$Analyze){Remove-Item -LiteralPath $map}
    }
    [pscustomobject]@{session=$folder.FullName;bytes=$bytes}
}
