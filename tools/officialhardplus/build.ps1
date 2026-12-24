# Builds OfficialHardPlus.dll against the installed game. Usage: build.ps1 -Out <folder>
param([Parameter(Mandatory)][string]$Out,[string]$Game)
$Game=& "$PSScriptRoot\..\Find-Game.ps1" $Game; New-Item -ItemType Directory -Force $Out|Out-Null; $Out=(Resolve-Path $Out).Path
$csc=(Get-ChildItem "$(Split-Path (Get-Command dotnet).Source)\sdk\*\Roslyn\bincore\csc.dll"|Sort-Object FullName|Select-Object -Last 1).FullName
$m="$Game\Beat Saber_Data\Managed"
$refs=@(Get-ChildItem $m -Filter *.dll|ForEach-Object FullName)+"$Game\Libs\0Harmony.dll"|ForEach-Object{"-r:`"$_`""}
$rsp=Join-Path $Out 'build.rsp'
(@('-nostdlib','-noconfig','-target:library','-optimize','-deterministic','-langversion:9',"-out:`"$Out\OfficialHardPlus.dll`"","-resource:`"$PSScriptRoot\manifest.json`",OfficialHardPlus.manifest.json","-resource:`"$PSScriptRoot\tab-icon-N.png`",OfficialHardPlus.tab-icon-N.png","-resource:`"$PSScriptRoot\tab-icon-H.png`",OfficialHardPlus.tab-icon-H.png","-resource:`"$PSScriptRoot\tab-icon-E.png`",OfficialHardPlus.tab-icon-E.png","`"$PSScriptRoot\OfficialHardPlus.cs`"")+$refs)|Set-Content $rsp -Encoding utf8
dotnet $csc -noconfig "@$rsp"; $e=$LASTEXITCODE; Remove-Item $rsp; exit $e