# Local deployment

These are versioned sources for the installed runner at `D:/War3LanTest`. Copy the .ps1 files and map_config.lua there after review; keep its sessions, bin and original DLL backup intact. The launcher uses D:/War3LanTest. The source checkout stays in War3Lib. No binary, map, session logs or DLL backups are committed.

Machine prerequisites: installed KKWE/YDWE runtime, tested loader timing patch and Codex-War3-StopTest scheduled task. See README.md for validated scope and rollback. The task installer and worker sources are in host-config/war3-test-control; installation still requires an administrator. Host rules/skills in host-config are snapshots to merge, not wholesale replacements of another machine configuration.

Parallel launch additionally requires native/Build.ps1 to build bin/lan_player_name.dll and Prepare-ParallelRuntime.ps1. Build artifacts and runtime/ are ignored.

For the optional visual test skill, run `host-config/war3-runtime-test/native/build.cmd` on the test host (x86 VS 2022 Build Tools and Python). Deploy the resulting `assets/opengl32.dll` with the skill scripts. Preview encoding uses Python with Pillow.

### Private desktop and optional mouse

Build with PowerShell 7 using `pool/Build-PrivateInput.ps1` and x86 VS 2022
Build Tools. With A and B idle, deploy `pool/PrivateDesktop/Desktop.cs`,
`pool/PrivateDesktop/bin/pool_desktop.exe`, `pool/bin/LanTestMouse.dll` and
the `pool/Mouse` directory under the installed LanTest tree before updating
the two entry scripts. Run `pool/Mouse/Verify-Mouse.ps1` for offline checks.
Keep the plugin in pool/bin. The runner stages it only while holding an
environment lease and restores the private configuration at cleanup.
Do not install it into a manual game or a shared WE. For rollback, restore
the previous launch scripts and skill scripts while the queue is idle.

Deploy the matching `host-config/war3-runtime-test` scripts and SKILL.md
to the local skill and merge only the Warcraft exception into the host rules.
Use the existing OpenGL capture asset. The entry scripts, plan validation,
private sender and skill must agree on plan and capture order.

## Runtime migration and retention

Deploy `Clean-LanTest.ps1` and `pool/retention.py` together with the runner
and the visual skill scripts. Use Python 3.11+ and Pillow for visual tests.
Run `python -B pool/verify_retention.py` and the pool verification scripts
before using the new root. Use `Clean-LanTest.ps1 -Analyze` to inspect history.

A path change requires an idle queue and coordinated updates to environment
manifests, private WE paths, private registry InstallPath, launcher clients,
native desktop and input binaries, the screenshot allowlist, and the S4U
worker. Keep absolute executable checks in trusted code. Reinstall the reviewed
worker once elevated and move existing application-specific firewall paths
without changing their network scope. Verify isolation, gameplay, concurrent
rooms, screenshots, input and owned shutdown before retiring the original.
