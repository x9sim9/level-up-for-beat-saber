# Builds LevelUp.dll against the installed game (with BSML and SongCore in its Plugins folder). Usage: build.ps1 -Out <folder>
param([Parameter(Mandatory)][string]$Out,[string]$Game)
$Game=& "$PSScriptRoot\..\Find-Game.ps1" $Game; New-Item -ItemType Directory -Force $Out|Out-Null; $Out=(Resolve-Path $Out).Path
$csc=(Get-ChildItem "$(Split-Path (Get-Command dotnet).Source)\sdk\*\Roslyn\bincore\csc.dll"|Sort-Object FullName|Select-Object -Last 1).FullName
$m="$Game\Beat Saber_Data\Managed"
$refs=@(Get-ChildItem $m -Filter *.dll|ForEach-Object FullName)+"$Game\Libs\0Harmony.dll"+"$Game\Plugins\BSML.dll"|ForEach-Object{"-r:`"$_`""}
$pics=Get-ChildItem $PSScriptRoot -Filter *.png|ForEach-Object{"-resource:`"$($_.FullName)`",LevelUp.$($_.Name)"}
$code=Get-ChildItem $PSScriptRoot -Filter *.cs|ForEach-Object{"`"$($_.FullName)`""}
$rsp=Join-Path $Out 'build.rsp'
(@('-nostdlib','-noconfig','-target:library','-optimize','-deterministic','-langversion:9',"-out:`"$Out\LevelUp.dll`"","-resource:`"$PSScriptRoot\manifest.json`",LevelUp.manifest.json")+$pics+$code+$refs)|Set-Content $rsp -Encoding utf8
dotnet $csc -noconfig "@$rsp"; $e=$LASTEXITCODE; Remove-Item $rsp; exit $e
