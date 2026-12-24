# Puts the level builder and what players click beside the mod's data: -To <...>\UserData\LevelUp. Used by New-Release.ps1 and Build-Levels.ps1 -WithMod.
param([Parameter(Mandatory)][string]$Kit,[Parameter(Mandatory)][string]$To)
$ErrorActionPreference='Stop'; $root=(Resolve-Path "$PSScriptRoot\..").Path; $b="$To\builder"; New-Item -ItemType Directory -Force "$b\ref","$b\icons"|Out-Null
Copy-Item "$Kit\levelkit.dll","$Kit\levelkit.deps.json","$Kit\levelkit.runtimeconfig.json","$Kit\AssetsTools.NET.dll","$Kit\NVorbis.dll" $b -Force
Copy-Item "$root\tools\Build-Levels.ps1","$root\tools\Find-Game.ps1","$root\tools\Test-Needs.ps1","$root\tools\Custom-Levels.ps1","$root\LICENSE","$root\NOTICE","$root\THIRD-PARTY-NOTICES.md" $b -Force
Copy-Item "$root\tools\levelkit\icons\tab-original.png" "$b\icons" -Force; Copy-Item "$root\ref\*.json" "$b\ref" -Force
[IO.File]::WriteAllText("$To\Build levels.cmd","@echo off`r`npowershell -NoProfile -ExecutionPolicy Bypass -File `"%~dp0builder\Build-Levels.ps1`" %*`r`npause`r`n")
[IO.File]::WriteAllText("$To\Custom levels.cmd","@echo off`r`npowershell -NoProfile -ExecutionPolicy Bypass -File `"%~dp0builder\Custom-Levels.ps1`" %*`r`nif errorlevel 1 pause`r`n")
