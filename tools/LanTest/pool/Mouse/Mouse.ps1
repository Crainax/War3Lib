# Loaded only for explicit, automated private-desktop runs. Plans are data, never code.
function Read-PoolMousePlan([string]$Path,[int]$Count) {
    $file = Get-Item -LiteralPath $Path
    if ($file.Length -gt 256KB) { throw 'Mouse plan exceeds 256 KiB' }
    $plan = Get-Content -LiteralPath $file.FullName -Raw | ConvertFrom-Json -AsHashtable -Depth 6 -NoEnumerate
    if ($plan -isnot [Collections.IDictionary] -or
        @($plan.Keys | Where-Object { $_ -cnotin 'units','readyPattern','loadDelayMs','steps' }).Count -or
        $plan.units -isnot [string] -or $plan.units -cnotin 'pixel','ratio','war3' -or
        $plan.steps -isnot [array] -or $plan.steps.Count -notin (1..256)) { throw 'Invalid mouse plan structure or units' }
    if ($plan.Contains('readyPattern') -eq $plan.Contains('loadDelayMs')) {
        throw 'Set exactly one of readyPattern or loadDelayMs'
    }
    if ($plan.Contains('readyPattern')) {
        if ($plan.readyPattern -isnot [string] -or [string]::IsNullOrWhiteSpace($plan.readyPattern)) { throw 'Empty readiness pattern' }
        $null = [regex]::new($plan.readyPattern,0,[timespan]::FromSeconds(1))
    } elseif ($plan.loadDelayMs -isnot [long] -or $plan.loadDelayMs -lt 0 -or $plan.loadDelayMs -gt 120000) {
        throw 'Invalid delay after host loading'
    }
    foreach ($s in $plan.steps) {
        if ($s -isnot [Collections.IDictionary] -or
            @($s.Keys | Where-Object { $_ -cnotin 'action','slot','x','y','waitMs' }).Count -or
            $s.action -isnot [string] -or $s.action -cnotin 'move','left','right' -or
            $s.slot -isnot [long] -or $s.slot -lt 1 -or $s.slot -gt $Count) { throw 'Invalid mouse action or launch slot' }
        foreach ($axis in 'x','y') {
            $v = $s[$axis]
            if (($v -isnot [double] -and $v -isnot [long]) -or ![double]::IsFinite($v) -or $v -lt 0 -or
                ($plan.units -eq 'pixel' -and ($v -isnot [long] -or $v -gt 32766)) -or
                ($plan.units -eq 'ratio' -and $v -gt 1) -or
                ($plan.units -eq 'war3' -and $v -gt @{x=0.8;y=0.6}[$axis])) { throw "Invalid $axis coordinate" }
        }
        if (!$s.Contains('waitMs')) { $s.waitMs = 250 }
        if (($s.waitMs -isnot [long] -and $s.waitMs -isnot [int]) -or $s.waitMs -lt 0 -or $s.waitMs -gt 30000) {
            throw 'Invalid post-action waitMs'
        }
    }
    return $plan
}

function Install-PoolMouse($State,$Manifest,$Plan) {
    $session = $Manifest.session
    $root = "D:\War3\tools\LanTest\pool\$($Manifest.environment)"
    if ($Manifest.environment -cnotin 'A','B' -or $Manifest.wePath -ine "$root\WE" -or
        $Manifest.gamePath -ine "$root\Game" -or (Split-Path $session -Parent) -ine "$root\sessions" -or
        !$Manifest.automated -or !$Manifest.autoJoin) { throw 'Unexpected mouse environment' }
    $folder = "$root\WE\plugin\warcraft3"
    foreach ($path in $root,"$root\WE","$root\WE\plugin",$folder,"$folder\config.cfg") {
        if ((Get-Item -LiteralPath $path).Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Linked private path: $path" }
    }
    $cfg = "$folder\config.cfg"
    $dest = "$folder\LanTestMouse.dll"
    $binary = Join-Path $PSScriptRoot '../bin/LanTestMouse.dll'
    $before = [IO.File]::ReadAllBytes($cfg)
    $text = [Text.Encoding]::UTF8.GetString($before)
    if ((Test-Path -LiteralPath $dest) -or $text -match 'LanTestMouse\.dll' -or $text -notmatch '(?im)^\[Enable\]') {
        throw 'Existing or unknown mouse plugin configuration. Preserved.'
    }
    $Plan | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath "$session/mouse-plan.json"
    [IO.File]::WriteAllBytes("$session/mouse-before.cfg",$before)
    $State.original = $before
    $State.binaryHash = (Get-FileHash -LiteralPath $binary).Hash
    [IO.File]::Copy($binary,$dest,$false)
    $State.dll = $dest
    $State.config = $cfg
    $State.temporary = $text + [Environment]::NewLine + 'LanTestMouse.dll = 1' + [Environment]::NewLine
    [IO.File]::WriteAllText($cfg,$State.temporary)
}

function Restore-PoolMouse($State,[string]$Session) {
    if (!$State.dll) { return }
    try {
        if ([IO.File]::ReadAllText($State.config) -cne $State.temporary) { throw 'Mouse configuration changed externally. Preserved.' }
        [IO.File]::WriteAllBytes($State.config,$State.original)
        if ((Get-FileHash -LiteralPath $State.config).Hash -ne (Get-FileHash -LiteralPath "$Session/mouse-before.cfg").Hash) {
            throw 'Mouse configuration restore failed'
        }
    } finally {
        if ((Get-FileHash -LiteralPath $State.dll).Hash -ne $State.binaryHash) { throw 'Mouse plugin changed externally. Preserved.' }
        [IO.File]::Delete($State.dll)
    }
    'Configuration restored and owned plugin removed' | Set-Content "$Session/mouse-cleanup.log"
}

function Invoke-PoolMouse($Manifest,$Plan,[int]$Limit,[string]$Owner) {
    $session = $Manifest.session
    if ($Manifest.ownerId -cne $Owner -or $Manifest.privateDesktops.Count -ne $Manifest.clients -or
        $Manifest.clientProcesses.Count -ne $Manifest.clients) { throw 'Incomplete private mouse session' }
    $clock = [Diagnostics.Stopwatch]::StartNew()
    $loaded = $null
    if ($Plan.Contains('readyPattern')) { $ready = [regex]::new($Plan.readyPattern,0,[timespan]::FromSeconds(1)) }
    do {
        if ($clock.Elapsed.TotalSeconds -ge $Limit) { throw 'Timed out waiting for mouse readiness' }
        $hostLog = Get-Content "$session/host-stdout.log" -Raw
        if ($hostLog -match 'desync detected|deleting player|has left the game|disconnected') { throw 'Room failed before mouse input' }
        if ($null -eq $loaded -and $hostLog -match "started loading with $($Manifest.clients) players") {
            $loaded = $clock.ElapsedMilliseconds
        }
        if ($null -ne $loaded) {
            if ($Plan.Contains('loadDelayMs')) {
                if ($clock.ElapsedMilliseconds - $loaded -ge $Plan.loadDelayMs) { break }
            } else {
                $seen = @{}
                foreach ($log in Get-ChildItem -LiteralPath $Manifest.clientLogDirectory -Recurse -File -Filter '*.log') {
                    if ($log.CreationTimeUtc -lt ([datetime]$Manifest.startedUtc).ToUniversalTime() -or $log.BaseName -notmatch '-P([1-6])$') { continue }
                    $index = [int]$Matches[1]
                    if ($index -gt $Manifest.clients) { continue }
                    $body = [IO.File]::ReadAllText($log.FullName)
                    if ($body -match 'FAIL:|\[UT_FAIL\]|RUNTIME_ERROR|stack traceback|\[error\]') { throw 'Client failure before mouse input' }
                    if ($ready.IsMatch($body)) { $seen[$index] = $true }
                }
                if ($seen.Count -eq $Manifest.clients) { break }
            }
        }
        Start-Sleep -Milliseconds 150
    } while ($true)

    $targets = @{}
    foreach ($step in $Plan.steps) {
        if ($clock.Elapsed.TotalSeconds -ge $Limit) { throw 'Mouse plan timed out' }
        $slot = [int]$step.slot
        $name = "LanP$slot"
        $desktop = $Manifest.privateDesktops[$slot-1]
        $client = @($Manifest.clientProcesses | Where-Object expectedName -ceq $name)
        $launcher = $Manifest.launchers[$slot-1]
        if ($client.Count -ne 1 -or $launcher.name -cne $name) { throw 'Ambiguous private launch slot' }
        $client = $client[0]
        $proc = Get-CimInstance Win32_Process -Filter "ProcessId=$($client.pid)"
        if (!$proc -or $proc.CreationDate.ToUniversalTime().Ticks -ne [long]$client.creationUtcTicks -or
            !(Test-PoolClientIdentity $proc $launcher $session "$($Manifest.gamePath)\war3.exe")) { throw 'Mouse target identity mismatch' }
        if (!$targets.Contains($slot)) {
            $proof = [IO.File]::ReadAllText("$session/mouse-$name.log").Trim()
            if ($proof -cne "$($client.pid) $desktop") { throw 'Mouse plugin identity mismatch' }
            $targets[$slot] = [LanTest.PrivateMouse]::new($desktop,$client.pid)
        }
        $result = $targets[$slot].Execute($step.action,$Plan.units,$step.x,$step.y)
        "$($clock.ElapsedMilliseconds)ms $name pid=$($client.pid) $($step.action) $result" | Add-Content "$session/mouse.log"
        Start-Sleep -Milliseconds $step.waitMs
    }
}
