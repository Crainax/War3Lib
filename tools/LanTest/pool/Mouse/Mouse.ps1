# Loaded only for explicit, automated private-desktop runs. Plans are data, never code.
function Read-PoolMousePlan([string]$Path,[int]$Count) {
    $file = Get-Item -LiteralPath $Path
    if ($file.Length -gt 256KB) { throw 'Mouse plan exceeds 256 KiB' }
    try { $plan = Get-Content -LiteralPath $file.FullName -Raw | ConvertFrom-Json -AsHashtable -Depth 6 -NoEnumerate -ErrorAction Stop }
    catch { throw 'Invalid input plan JSON' }
    if ($plan -isnot [Collections.IDictionary] -or
        @($plan.psbase.Keys | Where-Object { $_ -cnotin 'units','readyPattern','loadDelayMs','steps' }).Count -or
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
    $fields = @{
        move  = 'x','y'
        left  = 'x','y'
        right = 'x','y'
        drag  = 'x','y','toX','toY','segments','durationMs'
        wheel = 'x','y','ticks','intervalMs'
        key   = 'key','holdMs'
        text  = 'text','intervalMs'
    }
    foreach ($s in $plan.steps) {
        if ($s -isnot [Collections.IDictionary] -or $s['action'] -isnot [string] -or
            $s.action -cnotin $fields.Keys -or $s['slot'] -isnot [long] -or $s.slot -lt 1 -or $s.slot -gt $Count) {
            throw 'Invalid input action or launch slot'
        }
        $argsForAction = $fields[$s.action]
        $allowed = @('action','slot','waitMs') + $argsForAction
        if (@($s.psbase.Keys | Where-Object { $_ -cnotin $allowed }).Count) { throw 'Invalid field for input action' }
        foreach ($axis in 'x','y','toX','toY') {
            if ($axis -cnotin $argsForAction) { continue }
            $v = $s[$axis]
            $max = if ($axis -match 'x$') { 0.8 } else { 0.6 }
            if (($v -isnot [double] -and $v -isnot [long]) -or ![double]::IsFinite($v) -or $v -lt 0 -or
                ($plan.units -eq 'pixel' -and ($v -isnot [long] -or $v -gt 32766)) -or
                ($plan.units -eq 'ratio' -and $v -gt 1) -or
                ($plan.units -eq 'war3' -and $v -gt $max)) { throw "Invalid $axis coordinate" }
        }
        switch ($s.action) {
            drag {
                Set-PlanInteger $s segments 8 1 100
                Set-PlanInteger $s durationMs 800 40 10000
                if ($s.durationMs -lt 20*$s.segments) { throw 'Invalid drag duration. Allow at least 20 ms per segment.' }
            }
            wheel {
                if ($s['ticks'] -isnot [long] -or !$s.ticks -or $s.ticks -lt -20 -or $s.ticks -gt 20) {
                    throw 'Invalid wheel ticks'
                }
                Set-PlanInteger $s intervalMs 150 30 1000
            }
            key {
                if ($s['key'] -isnot [string] -or $s.key -cnotmatch '\A[A-Za-z0-9]\z') { throw 'Invalid key. Use one ASCII letter or digit.' }
                Set-PlanInteger $s holdMs 100 20 2000
            }
            text {
                if ($s['text'] -isnot [string] -or $s.text -cnotmatch '\A[ -~]{1,128}\z') { throw 'Invalid text. Use 1-128 printable ASCII characters.' }
                Set-PlanInteger $s intervalMs 70 10 500
            }
        }
        Set-PlanInteger $s waitMs 250 0 30000
    }
    return $plan
}

function Set-PlanInteger($Step,[string]$Field,[int]$Default,[int]$Minimum,[int]$Maximum) {
    if (!$Step.Contains($Field)) { $Step[$Field] = $Default; return }
    $value = $Step[$Field]
    if ($value -isnot [long] -or $value -lt $Minimum -or $value -gt $Maximum) { throw "Invalid $Field" }
}

function Get-PoolInputSummary($Plan) {
    # Only the caller's in-memory plan needs the test string and key values.
    $copy = $Plan | ConvertTo-Json -Depth 6 | ConvertFrom-Json -AsHashtable
    foreach ($step in $copy.steps) {
        if ($step.action -eq 'text') { $step.text = "[redacted: $($step.text.Length) chars]" }
        if ($step.action -eq 'key') { $step.key = '[redacted]' }
    }
    $copy | ConvertTo-Json -Depth 6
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
    Get-PoolInputSummary $Plan | Set-Content -LiteralPath "$session/mouse-plan.json"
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
        $remaining = $Limit*1000L - $clock.ElapsedMilliseconds - $step.waitMs
        if ($remaining -le 0) { throw 'Input plan timed out' }
        $result = $targets[$slot].Execute($step,$Plan.units,$remaining)
        "$($clock.ElapsedMilliseconds)ms $name pid=$($client.pid) $($step.action) $result" | Add-Content "$session/mouse.log"
        Start-Sleep -Milliseconds $step.waitMs
        if ($clock.Elapsed.TotalSeconds -ge $Limit) { throw 'Input plan timed out' }
    }
}
