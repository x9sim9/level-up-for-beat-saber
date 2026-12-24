<# Makes one release with both downloads in dist\, each tested. Uploads nothing.
     beat-saber-level-skill-<version>.zip   the Claude skill: this repo at the last commit
     OfficialHardPlus-<version>.zip         the mod, for GitHub and Nexus Mods, with the level builder
     SHA256SUMS.txt                         to check a download
   Neither holds a level: they are built on the player's PC from their own game. The version is the one in tools\officialhardplus\manifest.json. #>
param([string]$Game,[string]$Out="$PSScriptRoot\..\dist",[string]$TestLevels='popstars,damage')
$ErrorActionPreference='Stop'; $root=(Resolve-Path "$PSScriptRoot\..").Path; $env:BS_GAME=$Game=& "$PSScriptRoot\Find-Game.ps1" $Game; $ps='-NoProfile','-ExecutionPolicy','Bypass','-File'
if(git -C $root status --porcelain){throw 'Commit first: a release is made from the last commit.'}
$v=([IO.File]::ReadAllText("$root\tools\officialhardplus\manifest.json")|ConvertFrom-Json).version; New-Item -ItemType Directory -Force $Out|Out-Null; $Out=(Resolve-Path $Out).Path; $w=Join-Path $env:TEMP "bs-release-$PID"; $mod="$w\mod"; $home1="$mod\UserData\OfficialHardPlus"; $b="$home1\builder"
Add-Type -AssemblyName System.IO.Compression.FileSystem
try{ New-Item -ItemType Directory -Force "$mod\Plugins","$b\ref","$w\bin"|Out-Null
  & powershell @ps "$root\tools\officialhardplus\build.ps1" -Out "$w\bin" -Game $Game; if($LASTEXITCODE){throw 'The mod did not build'}
  $null=dotnet build "$root\tools\levelkit" -c Release -o "$w\kit" -v q; if($LASTEXITCODE){throw 'The level tool did not build'}
  Copy-Item "$w\bin\OfficialHardPlus.dll" "$mod\Plugins"
  Copy-Item "$w\kit\levelkit.dll","$w\kit\levelkit.deps.json","$w\kit\levelkit.runtimeconfig.json","$w\kit\AssetsTools.NET.dll","$w\kit\NVorbis.dll","$root\tools\Build-Levels.ps1","$root\tools\Find-Game.ps1" $b
  Copy-Item "$root\ref\*.json" "$b\ref"; Copy-Item "$root\LICENSE","$root\NOTICE","$root\THIRD-PARTY-NOTICES.md" $b; Copy-Item "$root\publish\mod-readme.txt" "$home1\readme.txt"
  [IO.File]::WriteAllText("$home1\Build levels.cmd","@echo off`r`npowershell -NoProfile -ExecutionPolicy Bypass -File `"%~dp0builder\Build-Levels.ps1`" %*`r`npause`r`n")
  # Test what a player gets: this very folder builds levels, and the mod reads them.
  $r=@(& powershell @ps "$b\Build-Levels.ps1" -Game $Game -Levels $TestLevels -Out "$w\data"); if($LASTEXITCODE){$r;throw 'The packed builder failed'}
  $t=@(& powershell @ps "$root\tools\officialhardplus\test.ps1" -Bin "$w\bin" -Data "$w\data"); if($LASTEXITCODE -or $t -match '^FAIL'){$t -match 'FAIL';throw 'The mod failed its tests'}
  if(Get-ChildItem $mod -Recurse -File|Where-Object{$_.Extension -in '.dat','.egg','.ogg','.wav','.bundle' -or $_.Name -eq 'index.json'}){throw 'The mod folder holds a level'}
  $zip="$Out\OfficialHardPlus-$v.zip"; $sk="$Out\beat-saber-level-skill-$v.zip"; Get-ChildItem $Out -File|Where-Object{$_.Name -match '^(OfficialHardPlus|beat-saber-level-skill)-[\d.]+\.zip$|^SHA256SUMS\.txt$'}|Remove-Item
  $z=[IO.Compression.ZipFile]::Open($zip,'Create'); foreach($f in Get-ChildItem $mod -Recurse -File){ [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($z,$f.FullName,($f.FullName.Substring($mod.Length+1) -replace '\\','/')) }; $z.Dispose()
  git -C $root archive --format=zip --prefix=beat-saber-level/ -o $sk HEAD; if($LASTEXITCODE){throw 'The skill was not packed'}
  $sum=foreach($f in $sk,$zip){"$((Get-FileHash $f -Algorithm SHA256).Hash.ToLower())  $(Split-Path $f -Leaf)"}; [IO.File]::WriteAllText("$Out\SHA256SUMS.txt",($sum -join "`n")+"`n")
  foreach($f in $sk,$zip){ $z=[IO.Compression.ZipFile]::OpenRead($f); "PACKED $(Split-Path $f -Leaf): $($z.Entries.Count) files, $([math]::Round((Get-Item $f).Length/1KB)) KB"; if($z.Entries|Where-Object{$_.FullName -match '\.(dat|egg|ogg|wav|bundle|zip)$'}){throw "$f holds a level"}; $z.Dispose() }
  "RELEASE v$v READY in $Out. $(@($t -match '^PASS').Count) mod tests passed. Nothing was sent." } finally { if($w -like '*bs-release-*'){Remove-Item -LiteralPath $w -Recurse -Force -EA SilentlyContinue} }
