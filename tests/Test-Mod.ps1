# Tests both packages as somebody gets them (-Packages: one folder for each), and runs the level tests. The slow parts run side by side.
# PASS, FAIL or SKIP lines; exit 1 when something failed.
param([Parameter(Mandatory)][string]$Packages)
$script:bad=0; function T($n,$ok,$why){ if($ok){"PASS $n"}else{"FAIL $n$(if($why){": $why"})";$script:bad++} }
$root=(Resolve-Path "$PSScriptRoot\..").Path; $Packages=(Resolve-Path $Packages).Path; $m="$Packages\Level-Up-mod"; $s="$Packages\Level-Up-skill\beat-saber-level"; $b="$m\UserData\LevelUp\builder"

$expected=@{
  'Level-Up-mod'='Plugins\LevelUp.dll','Read me first.txt','UserData\LevelUp\Build levels.cmd','UserData\LevelUp\Custom levels.cmd','UserData\LevelUp\builder\Build-Levels.ps1','UserData\LevelUp\builder\Custom-Levels.ps1','UserData\LevelUp\builder\Find-Game.ps1','UserData\LevelUp\builder\Test-Needs.ps1','UserData\LevelUp\builder\levelkit.dll','UserData\LevelUp\builder\levelkit.runtimeconfig.json','UserData\LevelUp\builder\AssetsTools.NET.dll','UserData\LevelUp\builder\NVorbis.dll','UserData\LevelUp\builder\ref\official-style.json','UserData\LevelUp\builder\LICENSE','UserData\LevelUp\builder\THIRD-PARTY-NOTICES.md'
  'Level-Up-skill'='SKILL.md','README.md','LICENSE','NOTICE','TRADEMARK.md','SECURITY.md','THIRD-PARTY-NOTICES.md','docs\skill-guide.md','ref\official-style.json','tools\Optimise-Level.ps1','tools\Check-Safety.ps1','tools\levelkit\levelkit.csproj','tests\Test-Levels.ps1'|ForEach-Object{"beat-saber-level\$_"}
}
foreach($p in $expected.Keys){ $gone=@($expected[$p]|Where-Object{-not(Test-Path -LiteralPath "$Packages\$p\$_")}); T "${p}: every file it needs is there" (-not $gone) ($gone -join ', ') }
T 'the mod does not hold the Claude skill' (-not(Get-ChildItem $m -Recurse -File|Where-Object{$_.Name -eq 'SKILL.md'}))
T 'the Nexus page and the text for players do not advertise the skill' (-not(([IO.File]::ReadAllText("$root\publish\nexus-page.txt")+[IO.File]::ReadAllText("$root\publish\mod-readme.txt")) -match '(?i)level-up-skill|claude skill|skill for claude|claude\.com'))
T 'neither package holds built levels' (-not(Get-ChildItem $Packages -Recurse -File|Where-Object{$_.Extension -in '.dat','.egg','.ogg','.wav','.bundle','.polish' -or $_.Name -eq 'index.json'}))

# Side by side: none of these needs another.
$w=Join-Path $env:TEMP "lu-test-$PID"; New-Item -ItemType Directory $w|Out-Null; $ps='-NoProfile -ExecutionPolicy Bypass -File'
$jobs=[ordered]@{
  'packed mod'="$ps `"$root\tests\Test-Packed.ps1`" -Mod `"$m`" -Work `"$w\packed`""
  'custom levels'="$ps `"$root\tests\Test-Levels.ps1`" -Part custom"
  'official levels'="$ps `"$root\tests\Test-Levels.ps1`" -Part official"
  'safety'="$ps `"$root\tests\Test-Levels.ps1`" -Part safety"
  'safety of the skill download'="$ps `"$s\tools\Check-Safety.ps1`" -Root `"$s`""
}
try{ $i=0; $run=foreach($k in $jobs.Keys){ $i++; $p=Start-Process powershell -PassThru -WindowStyle Minimized -ArgumentList $jobs[$k] -RedirectStandardOutput "$w\$i.txt" -RedirectStandardError "$w\$i.err"; $null=$p.Handle; [pscustomobject]@{N=$k;P=$p;F="$w\$i"} }
  foreach($r in $run){ if(-not $r.P.WaitForExit(1500000)){ $r.P.Kill(); $r.P.WaitForExit() }
    $o=@(Get-Content "$($r.F).txt"); $o -match '^(PASS|FAIL|SKIP)'; $script:bad+=@($o -match '^FAIL').Count
    T "$($r.N): ran to its end" ($r.P.ExitCode -eq 0 -or $o -match '^FAIL') (@($o|Select-Object -Last 3)+@(Get-Content "$($r.F).err"|Select-Object -First 3) -join ' / ') }
}finally{ if($w -like '*lu-test-*'){Remove-Item -LiteralPath $w -Recurse -Force -EA SilentlyContinue} }
if($script:bad){"$($script:bad) FAILED";exit 1}else{'ALL PASS';exit 0}
