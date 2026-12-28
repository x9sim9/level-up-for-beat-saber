# Takes the newest shared tools from the skill publish-mod, when it is on this PC. Without the skill nothing happens: the tools here work by themselves.
# Exit 0 nothing to do, 10 renewed, 1 stopped.
param([switch]$Stage)
$root=(Resolve-Path "$PSScriptRoot\..").Path; $at=git -C $root config --local --get publish.skill; if(-not $at){$at=Join-Path ([Environment]::GetFolderPath('UserProfile')) '.claude\skills\publish-mod'}
$up="$at\tools\Update-Mod.ps1"; if(-not(Test-Path $up)){exit 0}
$more=@(); if($Stage){$more+='-Stage'}; & powershell -NoProfile -ExecutionPolicy Bypass -File $up -To $root @more; exit $LASTEXITCODE
