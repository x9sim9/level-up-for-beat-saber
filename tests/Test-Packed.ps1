# What a player gets: the packed builder makes levels for two songs, and the packed mod reads them. Used by Test-Mod.ps1.
param([Parameter(Mandatory)][string]$Mod,[Parameter(Mandatory)][string]$Work,[string]$Levels='popstars,damage')
$ErrorActionPreference='Stop'; $root=(Resolve-Path "$PSScriptRoot\..").Path; $ps='-NoProfile','-ExecutionPolicy','Bypass','-File'; New-Item -ItemType Directory -Force "$Work\bin"|Out-Null
$o=@(& powershell @ps "$Mod\UserData\LevelUp\builder\Build-Levels.ps1" -Levels $Levels -Out "$Work\data"); if($LASTEXITCODE){"FAIL the packed builder makes levels: $($o|Select-Object -Last 3)";exit 1}
'PASS the packed builder makes levels'
Copy-Item "$Mod\Plugins\LevelUp.dll" "$Work\bin"; & powershell @ps "$root\tools\mod\test.ps1" -Bin "$Work\bin" -Data "$Work\data"; exit $LASTEXITCODE
