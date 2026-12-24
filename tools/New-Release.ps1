<# Makes one release with both downloads in dist\, each tested. Uploads nothing.
     Level-Up-skill-<version>.zip   the Claude skill: this repo at the last commit
     Level-Up-mod-<version>.zip     the mod, for GitHub and Nexus Mods, with the level builder
     SHA256SUMS.txt                 to check a download
   Neither holds a level: they are built on the player's PC from their own game. The version is the one in tools\mod\manifest.json. #>
param([string]$Game,[string]$Out="$PSScriptRoot\..\dist",[string]$TestLevels='popstars,damage')
$ErrorActionPreference='Stop'; $root=(Resolve-Path "$PSScriptRoot\..").Path; $env:BS_GAME=$Game=& "$PSScriptRoot\Find-Game.ps1" $Game; $ps='-NoProfile','-ExecutionPolicy','Bypass','-File'
if(git -C $root status --porcelain){throw 'Commit first: a release is made from the last commit.'}
$v=([IO.File]::ReadAllText("$root\tools\mod\manifest.json")|ConvertFrom-Json).version; New-Item -ItemType Directory -Force $Out|Out-Null; $Out=(Resolve-Path $Out).Path; $w=Join-Path $env:TEMP "bs-release-$PID"; $mod="$w\mod"; $home1="$mod\UserData\LevelUp"; $b="$home1\builder"
Add-Type -AssemblyName System.IO.Compression.FileSystem
try{ New-Item -ItemType Directory -Force "$mod\Plugins","$b\ref","$w\bin"|Out-Null
  & powershell @ps "$root\tools\mod\build.ps1" -Out "$w\bin" -Game $Game; if($LASTEXITCODE){throw 'The mod did not build'}
  $null=dotnet build "$root\tools\levelkit" -c Release -o "$w\kit" -v q; if($LASTEXITCODE){throw 'The level tool did not build'}
  Copy-Item "$w\bin\LevelUp.dll" "$mod\Plugins"
  & "$root\tools\Copy-Builder.ps1" -Kit "$w\kit" -To $home1; Copy-Item "$root\publish\mod-readme.txt" "$mod\Read me first.txt"
  # Test what a player gets: this very folder builds levels, and the mod reads them.
  $r=@(& powershell @ps "$b\Build-Levels.ps1" -Game $Game -Levels $TestLevels -Out "$w\data"); if($LASTEXITCODE){$r;throw 'The packed builder failed'}
  $t=@(& powershell @ps "$root\tools\mod\test.ps1" -Bin "$w\bin" -Data "$w\data"); if($LASTEXITCODE -or $t -match '^FAIL'){$t -match 'FAIL';throw 'The mod failed its tests'}
  if(Get-ChildItem $mod -Recurse -File|Where-Object{$_.Extension -in '.dat','.egg','.ogg','.wav','.bundle' -or $_.Name -eq 'index.json'}){throw 'The mod folder holds a level'}
  # Nothing of the PC that made it: user and computer name, git name and address, folders. Read as plain and as wide text, so programs count too.
  $who=@($env:USERNAME,$env:COMPUTERNAME,(git config --global --get user.name),(git config --global --get user.email))|Where-Object{$_ -and $_.Length -gt 3}|ForEach-Object{"\b$([regex]::Escape($_))\b"}; $rx=@($who)+'[A-Z]:\\+(home|users|apps|tmp)\\' -join '|'
  $hit=@(Get-ChildItem $mod -Recurse -File|Where-Object{ $y=[IO.File]::ReadAllBytes($_.FullName); ([Text.Encoding]::GetEncoding(28591).GetString($y)+[Text.Encoding]::Unicode.GetString($y)) -match $(if($_.Name -in 'AssetsTools.NET.dll','NVorbis.dll' <# they hold their own makers' folders #>){$who -join '|'}else{$rx}) }|ForEach-Object Name); if($hit){throw "Personal details of this PC in: $($hit -join ', ')"}
  if(Get-ChildItem $mod -Recurse -Filter 'SKILL.md'){throw 'The mod must not hold the Claude skill'}
  $zip="$Out\Level-Up-mod-$v.zip"; $sk="$Out\Level-Up-skill-$v.zip"; Get-ChildItem $Out -File|Where-Object{$_.Name -match '^(OfficialHardPlus|beat-saber-level-skill|Level-Up-mod|Level-Up-skill)-[\d.]+\.zip$|^SHA256SUMS\.txt$'}|Remove-Item
  $z=[IO.Compression.ZipFile]::Open($zip,'Create'); foreach($f in Get-ChildItem $mod -Recurse -File){ [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($z,$f.FullName,($f.FullName.Substring($mod.Length+1) -replace '\\','/')) }; $z.Dispose()
  git -C $root archive --format=zip --prefix=beat-saber-level/ -o $sk HEAD; if($LASTEXITCODE){throw 'The skill was not packed'}
  $sum=foreach($f in $sk,$zip){"$((Get-FileHash $f -Algorithm SHA256).Hash.ToLower())  $(Split-Path $f -Leaf)"}; [IO.File]::WriteAllText("$Out\SHA256SUMS.txt",($sum -join "`n")+"`n")
  foreach($f in $sk,$zip){ $z=[IO.Compression.ZipFile]::OpenRead($f); "PACKED $(Split-Path $f -Leaf): $($z.Entries.Count) files, $([math]::Round((Get-Item $f).Length/1KB)) KB"; if($z.Entries|Where-Object{$_.FullName -match '\.(dat|egg|ogg|wav|bundle|zip)$'}){throw "$f holds a level"}; $z.Dispose() }
  "RELEASE v$v READY in $Out. $(@($t -match '^PASS').Count) mod tests passed. Nothing was sent." } finally { if($w -like '*bs-release-*'){Remove-Item -LiteralPath $w -Recurse -Force -EA SilentlyContinue} }
