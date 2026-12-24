# LAN test runner

The installed runtime lives at `D:/War3LanTest`. Keep source under War3Lib's
`tools/LanTest`. For retention, raw capture options and the read-only storage
estimate see [Storage and evidence](pool/README.md#storage-and-evidence).

## Default automatic entry (2026-11-16)

`Start-LanTest.ps1 -Automated -OwnerId <task-id>` now selects an idle A/B
environment automatically. When both are busy, it waits in `pool/queue` and
starts after an environment finishes cleanup. `-PoolEnvironment A|B` pins a slot.
Manual and PrepareOnly calls retain the legacy path. Windows PowerShell callers
are automatically bridged to PowerShell 7.

Pass ProjectPath to snapshot project CloudScripts and local INI baseline into
the selected environment. Local archive and configuration writes stay private.
ClientLogDirectory defaults to the project log directory (fallback `War3Lib/日志`); relative paths and old
absolute paths beneath the original game directory are mapped to the assigned
game. Completion and OOS rules remain unchanged. See [pool/README.md](pool/README.md)
for isolation limits, queue behavior, evidence, and supported parameters.

Automatic session manifests/results/cleanup are now under `pool/A/sessions` or
`pool/B/sessions`. The old `sessions/` and queue sections below describe the legacy
runner and historical evidence. FINISHED is not a test pass; read result.json and
cleanup.json. Automatic private desktops can coexist with one confirmed game
at `D:\Program Files (x86)\Warcraft III Frozen Throne\war3.exe`. Unknown games,
extra manual clients, external hosts and launchers still cause waiting.
See [manual game coexistence](pool/README.md#manual-game-coexistence).

## Earlier validation

2026-11-10: integrated shared launcher and verified single/two-client smoke sessions, plus a six-client in-game assertion run. Six-client evidence: `sessions/20261110-214752-fbc560/result.json` (PASS; six fresh P1..P6 logs) and `cleanup.json`. Assertions in the disposable Runtime-Six map check six playing human slots and timer execution, not business correctness of Xlimon/LH. Source maps and active test selection remain unchanged. Automatic timeout cleanup was also exercised twice when joining failed.

The installed KKWE yd_loader auto-enter loop repeated its L shortcut every 300 ms and entered the multiplayer load-save menu. A controlled 3000 ms delay succeeded for 1, 2 and 6 clients. `Set-AutoJoinDelay.ps1` installs this exact-build compatibility adjustment and `-Restore` restores the original. It refuses unknown bytes/hash and running game sessions. Original backup: `probes/yd_loader-before-delay.dll`; original SHA256 `0F7368DC7367ECB0CBC98468A9F04C5BE92C5778FF56535F3794D1F32A5AA16A`; patched SHA256 `552518BDB908DA90E6C22A2E8F0ACAA14697F620DD8046C600B57F5578D94871`. This modifies only the installed loader's timing, not external keyboard control. After a WE update, revalidate instead of applying offsets to another binary.

OOS failure control also passed: `sessions/20261110-215012-eef794/result.json` reports FAIL with `OOS detected by ydhost`, and cleanup.json reports success. This was deliberately induced in a disposable map; expected nonzero exit is a successful detector test. Parser regressions cover completion, OOS, failed assertions, zero assertions and timeout. War3Lib current InstantAttackFacing UNITTEST compiled with vjassc; Xlimon/LH business gameplay and 11-platform online behavior were not tested by this harness.

## Launch

Shared War3Lib TaskLaunch supports inline selection `network=single|lan,players=1..6` with the existing selection syntax. The GUI always initializes single-player/1; neither is saved to history. Xlimon/LH multiplayer shortcuts now use the shared chooser instead of Python desktop automation. Manual launches leave clients running.

```powershell
& D:/War3LanTest/Start-LanTest.ps1 -MapPath 'D:/path/test.w3x' -Clients 2 -LegacySizeCap -UseScriptSlots -Automated -OwnerId 'task-id' -ClientLogDirectory 'D:/game/War3Lib/logs' -CompletionPattern '\[UT_DONE\]' -TimeoutSeconds 120
```

Completion logs must be fresh and uniquely identify players with `-P1.log` etc. Each requested player must finish. FAIL:/[UT_FAIL]/desync messages fail the run; tests must actually write assertions to these logs. `-SmokeSeconds 10` replaces assertion completion only for a clearly labelled SMOKE run, observing from host loading, not proving full map initialization.

`-PrepareOnly` writes configuration without launch. Human slots must cover Clients. The Lua adapter rejects unsupported conditional slot setup. LegacySizeCap and UseScriptSlots are compatibility options, not universal defaults for other engines. Only installed Warcraft 1.27 is validated.

## Session and cleanup

Sessions are under `sessions/<timestamp-id>`, with source hash, host/client identities, host logs, result.json and cleanup.json. Start-LanTest holds an exclusive lock through automatic testing and cleanup. Automated runs queue while existing games/hosts remain; manual launches refuse existing games/hosts. Clients now start concurrently with per-process WAR3_LAN_PLAYER/WAR3_LAN_EVIDENCE environment values. The native name plugin intercepts only Warcraft userlocal reads/writes in this process and stays pinned until exit. All names and host joins are validated together. Arrival order does not imply slot order; manifests record expectedName separately from P1..P6 game log suffixes. Manual launches retain games; automated/failed launches clean owned clients and host.

To stop a manually launched owned session:

```powershell
& D:/War3LanTest/Stop-LanTest.ps1 -SessionPath 'D:/War3LanTest/sessions/SESSION'
```

Both stop helpers call `C:/Users/41399/.codex/tools/war3-test-control/Stop-Test.ps1` in script scope without spawning a console. The on-demand `Codex-War3-StopTest` task runs its embedded worker under S4U on a non-interactive desktop. Keep `-WindowStyle Hidden` off the scheduled PowerShell action because it previously failed before script execution on this machine. Keep the host executable at the fixed bin/ydhost.exe path to preserve firewall identity.

## Parallel deployment (2026-11-11)

Build `native/Build.ps1 -OutputDirectory D:/War3LanTest/bin` with x86 MSVC.
Deploy Start-LanTest.ps1 and Prepare-ParallelRuntime.ps1 beside the existing helpers.
No original KKWE DLL/config is patched by parallel launching. Runtime files are
refreshed into managed runtime/WE (only obsolete files inside that managed copy
are removed). Original WE configuration is copied for each launch; only the copy's
UserName is blanked. Thus the original launcher never races over player names.
Do not edit runtime/WE; it is generated.

The shared TaskLaunch passes ProjectPath. Under local_test_profile.lock the runner
uses the existing Switch-LocalTestProfile transaction before copying configuration,
so cloud scripts and active project INIs follow War3Lib/Xlimon/LH. Standalone CLI
without ProjectPath retains the currently active profile. Session lock remains held
through automated cleanup; the profile lock blocks single-player profile switching
while LAN startup/testing is in progress. Automated LAN admission now waits for
preexisting games as described below; manual paths retain their refusal behavior.

The process-local isolation covers player names, not independent save files.
Runtime tests of unique names/six humans are harness coverage, not business OOS
certification. Existing 3000 ms loader timing remains required for this KKWE build.

Integrated validation: sessions/20261111-022300-d26ebb passed six independent
name/count assertions (spawn span 0.058711 s, session-to-all-markers 45.67 s)
and cleanup. sessions/20261111-022423-997235 intentionally lacked a completion
marker, correctly timed out, and cleaned both clients and host. Historical serial
comparison 20261110-214752-fbc560 was 112.46 s to all markers; not a controlled
A/B benchmark. Profile filesystem regressions and all five log parser cases pass.

## FIFO automatic admission and ownership (2026-11-15)

Use `-Automated -OwnerId <chat-or-task-id> -QueueTimeoutSeconds 3600`.
Automated runs wait in FIFO order before acquiring the shared session lock.
Active tests finish and clean up before the next admission. Existing manual or
unknown games are never terminated: the queue waits until they exit naturally.
The queue deadline is independent of TimeoutSeconds. On expiry, the ticket under
queue/ records DEFERRED and the command exits nonzero with LAN_DEFERRED; no game
was launched by that waiter. Do not ask the user to close a game or bypass the lock.

Tickets record runner PID and creation time, owner, heartbeat, reason and state.
Dead waiters are skipped, but their surviving games remain protected. This version
does not automatically recover orphaned game sessions. Heartbeat is refreshed while
waiting; running ownership is checked by process identity and the live lock.
Manual mode keeps its existing non-queued behavior and leaves successful games open.

session.json records ownerId, automated and queueTicket. Automatic finally cleanup
passes OwnerId to Stop-LanTest.ps1; mismatch refuses all cleanup. PID/creation-time
checks still apply. The scheduled cleanup request channel now waits up to 60 seconds
for its exclusive lock and rechecks the target identity after waiting. No worker/task
installation or administrator change is required. Explicit manual Stop-LanTest calls
remain available; agents must never use them to evict unrelated games.

Validation: Verify-Queue.ps1 exercises competing PowerShell runners, manual/unknown
occupancy timeout, stale PID identity, and foreign-owner refusal without launching
or stopping Warcraft. Verify-Runner.ps1 covers completion/OOS/assertion/timeout parsing.
FINISHED queue state means reservation released; use result.json and cleanup.json
for test and cleanup outcomes.

2026-11-16 live validation: `Verify-QueueLive.ps1` launched two independent queued
tasks, each with two clients using the existing Runtime-Two probe. Evidence:
`sessions/queue-live-20261116-000126/verification.json` and `timeline.jsonl`.
A (`20261116-000128-7bdb60`) and B (`20261116-000216-bba332`) both automatically
joined, passed fresh per-client assertions/completion, and cleaned their two clients
and host with no owned processes remaining. B waited while A ran and was admitted
about 0.6 seconds after A cleanup. A live cleanup request using B's owner ID against
A was refused and both A clients remained alive. No manual game was present during
these two successful runs, so preservation of a simultaneous manual game was not
live-tested. Use the current PowerShell executable for the verification runners:
the initial Windows PowerShell attempt failed before launch because Get-FileHash
was unavailable in that inherited module environment.

## Terminal victory evidence

For an automated pool session using `-VictoryPattern`, each client checks all expected native victory results and completes its assertions and cleanup. At that point it reads the byte length of the assigned room’s append-only `host-stdout.log`. Append ` host_room=<gameName> host_bytes=<length>` to the same newline-terminated completion record. The completion regex should end immediately before these fields.

The waiter checks the victory assertions before that record in the same client log. Each recorded length must include the loading marker and end at or before the start of the first departure line. An equal offset means that line was the next append. This permits a delayed client log flush without accepting assertions actually completed after a departure. The final decision uses the closed host log, one verified completion per requested slot, and explicit voluntary departures for all expected players. Errors, OOS and unexpected disconnects still fail. Successful results include `completionBytes` in slot order and `firstDepartureByte`.

Coexistence and MousePlan runs keep logs inside the private session. Other pool runs normally publish client logs to the project log directory after owned cleanup. Read result.json logs for the final filenames. Failed sessions also publish host diagnostics under LanTest故障/<session>. Project configuration supplies the default log directory; an explicit ClientLogDirectory takes precedence.

For automated private UI input, pass -MousePlan <JSON path>. See [plan format and visual checks](pool/README.md#virtual-mouse-and-visual-checks).
