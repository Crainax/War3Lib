param([string]$OutputDirectory = $PSScriptRoot)
$ErrorActionPreference = 'Stop'
$null = New-Item -ItemType Directory -Force "$OutputDirectory/bin","$OutputDirectory/PrivateDesktop/bin"
$out = (Resolve-Path -LiteralPath $OutputDirectory).Path
$batch = Join-Path $out 'bin/build-private.cmd'
@"
@echo off
call "C:/Program Files (x86)/Microsoft Visual Studio/2022/BuildTools/VC/Auxiliary/Build/vcvars32.bat" >nul
if errorlevel 1 exit /b 1
cl /nologo /MT /O2 /EHsc /DLANTEST_PRIVATE_DESKTOP "$PSScriptRoot/native/pool_spawn.cpp" /Fo"$out/bin/desktop.obj" /link /OUT:"$out/PrivateDesktop/bin/pool_desktop.exe"
if errorlevel 1 exit /b 1
cl /nologo /MT /O2 /EHsc /LD "$PSScriptRoot/native/pool_mouse.cpp" /Fo"$out/bin/mouse.obj" /link user32.lib /OUT:"$out/bin/LanTestMouse.dll" /IMPLIB:"$out/bin/mouse.lib"
"@ | Set-Content -LiteralPath $batch -Encoding ascii
& cmd.exe /d /c $batch
if ($LASTEXITCODE) { throw 'Private input build failed' }
