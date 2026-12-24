# Builds and tests the mod for official songs, and packs it for Nexus Mods and GitHub releases.
# Result: dist\OfficialHardPlus-<version>.zip, to be unpacked into the Beat Saber folder. Uploads nothing.
param([string]$Game,[string]$Out="$PSScriptRoot\..\dist")
$ErrorActionPreference='Stop'; $root=(Resolve-Path "$PSScriptRoot\..").Path; $env:BS_GAME=& "$PSScriptRoot\Find-Game.ps1" $Game
New-Item -ItemType Directory -Force $Out|Out-Null; $Out=(Resolve-Path $Out).Path; $w=Join-Path $env:TEMP "bs-package-$PID"; $data="$w\UserData\OfficialHardPlus"; $bin="$w\build"
Add-Type -AssemblyName System.IO.Compression.FileSystem
try{ New-Item -ItemType Directory -Force "$w\Plugins",$data,$bin|Out-Null
  [IO.Compression.ZipFile]::ExtractToDirectory("$root\levels\official-steps.zip",$data)
  & powershell -NoProfile -ExecutionPolicy Bypass -File "$root\tools\officialhardplus\build.ps1" -Out $bin -Game $env:BS_GAME; if($LASTEXITCODE){throw 'The mod did not build'}
  $t=& powershell -NoProfile -ExecutionPolicy Bypass -File "$root\tools\officialhardplus\test.ps1" -Bin $bin -Data $data; if($LASTEXITCODE -or $t -match '^FAIL'){$t -match 'FAIL';throw 'The mod failed its tests'}
  Copy-Item "$bin\OfficialHardPlus.dll" "$w\Plugins"; Copy-Item "$root\publish\mod-readme.txt" "$data\readme.txt"; Remove-Item -LiteralPath $bin -Recurse -Force
  $v=([IO.File]::ReadAllText("$root\tools\officialhardplus\manifest.json")|ConvertFrom-Json).version; $zip="$Out\OfficialHardPlus-$v.zip"; if(Test-Path $zip){Remove-Item $zip}
  $z=[IO.Compression.ZipFile]::Open($zip,'Create'); foreach($f in Get-ChildItem $w -Recurse -File){ [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($z,$f.FullName,($f.FullName.Substring($w.Length+1) -replace '\\','/')) }; $z.Dispose(); $z=[IO.Compression.ZipFile]::OpenRead($zip); $n=$z.Entries.Count; $z.Dispose(); if($n -ne @(Get-ChildItem $w -Recurse -File).Count){throw "The zip holds $n files"}
  "PACKED $zip ($n files, $([math]::Round((Get-Item $zip).Length/1MB,1)) MB); mod tests: $(@($t -match '^PASS').Count) passed" } finally { if($w -like '*bs-package-*'){Remove-Item -LiteralPath $w -Recurse -Force -EA SilentlyContinue} }
