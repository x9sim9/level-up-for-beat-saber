# Builds OfficialHardPlus.dll against the installed game. Usage: build.ps1 -Out <folder>
param([Parameter(Mandatory)][string]$Out,[string]$Game='C:\Program Files (x86)\Steam\steamapps\common\Beat Saber')
$csc=(Get-ChildItem 'C:\Program Files\dotnet\sdk\*\Roslyn\bincore\csc.dll'|Sort-Object FullName|Select-Object -Last 1).FullName
$m="$Game\Beat Saber_Data\Managed"
$refs=@(Get-ChildItem $m -Filter *.dll|ForEach-Object FullName)+"$Game\Libs\0Harmony.dll"|ForEach-Object{"-r:`"$_`""}
$rsp=Join-Path $Out 'build.rsp'
(@('-nostdlib','-noconfig','-target:library','-optimize','-deterministic','-langversion:9',"-out:`"$Out\OfficialHardPlus.dll`"","-resource:`"$PSScriptRoot\manifest.json`",OfficialHardPlus.manifest.json","-resource:`"$PSScriptRoot\tab-icon.png`",OfficialHardPlus.tab-icon.png","`"$PSScriptRoot\OfficialHardPlus.cs`"")+$refs)|Set-Content $rsp -Encoding utf8
dotnet $csc -noconfig "@$rsp"; $e=$LASTEXITCODE; Remove-Item $rsp; exit $e