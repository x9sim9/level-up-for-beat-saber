# Runs in a throwaway game folder. Checks the promises SKILL.md makes, on small made-up levels.
$ErrorActionPreference='Stop'; $fail=0; function T($n,$ok){ if($ok){"PASS $n"}else{"FAIL $n";$script:fail++} }
$root=Split-Path (Split-Path $PSCommandPath); $tool="$root\tools\Optimise-Level.ps1"; $w=Join-Path $env:TEMP "bslevel-test-$PID"; $cl="$w\Beat Saber_Data\CustomLevels"
$real="$(& "$root\tools\Find-Game.ps1")\Beat Saber_Data\CustomLevels"; $egg=Get-ChildItem -LiteralPath $real -Recurse -File|Where-Object{$_.Extension -eq ".egg" -and $_.Length -gt 1MB}|Sort-Object Length|Select-Object -First 1
function New-Level($name,$notes,$mode='Standard',$stage='DefaultEnvironment'){ $d="$cl\$name"; New-Item -ItemType Directory -Force $d|Out-Null; Copy-Item -LiteralPath $egg.FullName "$d\song.egg"
  [IO.File]::WriteAllText("$d\Info.dat",(@{_version='2.0.0';_songName=$name;_songSubName='';_songAuthorName='t';_levelAuthorName='t';_beatsPerMinute=120;_songTimeOffset=0;_shuffle=0;_shufflePeriod=0.5;_previewStartTime=1;_previewDuration=5;_songFilename='song.egg';_coverImageFilename='c.jpg';_environmentName=$stage;_difficultyBeatmapSets=@(@{_beatmapCharacteristicName=$mode;_difficultyBeatmaps=@(@{_difficulty='Expert';_difficultyRank=7;_beatmapFilename='Expert.dat';_noteJumpMovementSpeed=12;_noteJumpStartBeatOffset=-1})})}|ConvertTo-Json -Depth 9))
  [IO.File]::WriteAllText("$d\Expert.dat",(@{_version='2.0.0';_notes=$notes;_obstacles=@();_events=@()}|ConvertTo-Json -Depth 5 -Compress)) }
function N($b,$x,$h,$dir,$y=0){@{_time=$b;_lineIndex=$x;_lineLayer=$y;_type=$h;_cutDirection=$dir}}
try{
  $beat=0,.5,1,2,2.5,3,4,4.5,5,6,7,7.5; function At($i){4+8*[math]::Floor($i/12)+$beat[$i%12]}
  $good=0..279|ForEach-Object{ $h=$_%2; N (At $_) (1+$h) $h ([int]([math]::Floor($_/2)%2 -eq 0)) }
  $bad=0..279|ForEach-Object{ $h=$_%2; N (At $_) (1+$h) $h 1 }
  New-Level 'aaa1 (good)' $good; New-Level 'aaa2 (repeats)' $bad 'Standard' 'KaleidoscopeEnvironment'; New-Level 'aaa3 (onesaber)' $good 'OneSaber'; New-Level 'aaa4 (broken song)' $good; New-Level 'aaa5 (no room)' (0..279|ForEach-Object{ $h=$_%2; N (4+$_*0.5) (1+$h) $h ([int]([math]::Floor($_/2)%2 -eq 0)) }); [IO.File]::WriteAllText("$cl\aaa4 (broken song)\song.egg",'not a song')
  $h0=(Get-ChildItem -LiteralPath $cl -Recurse -File|Get-FileHash).Hash -join ''
  $o=& powershell -NoProfile -ExecutionPolicy Bypass -File $tool -All -Install -Game $w -Out "$w\out"
  T 'one song each: polished originals are packed away, the rest stay' (((Get-ChildItem -LiteralPath $cl -Directory).Name -join '|') -eq 'aaa1 (good) (Polished)|aaa2 (repeats) (Polished)|aaa3 (onesaber) (Polished)|aaa4 (broken song)|aaa5 (no room)')
  $hp="$cl\aaa1 (good) (Polished)\StepH1Polished.dat"; $i1=(Get-FileHash -LiteralPath $hp).Hash; $null=& powershell -NoProfile -ExecutionPolicy Bypass -File $tool -Level aaa1 -Install -Game $w -Out "$w\out"
  T 'polishing again starts from the packed original' ($i1 -eq (Get-FileHash -LiteralPath $hp).Hash -and @(Get-ChildItem -LiteralPath $cl -Directory).Count -eq 5)
  $s3=(Get-Content -LiteralPath "$cl\aaa3 (onesaber) (Polished)\Info.dat" -Raw|ConvertFrom-Json)._difficultyBeatmapSets; T 'a one-saber level gets five two-handed difficulties and keeps its own' ((@($s3|%{"$($_._beatmapCharacteristicName):$(@($_._difficultyBeatmaps).Count)"}|Sort-Object) -join ' ') -match '^(ExpertBothHandsSteps:5 )?HardToExpertSteps:5 (NormalToHardSteps:5 )?OneSaber:1 Standard:5$')
  T 'a broken song is skipped and the rest go on' (($o -match 'SKIPPED aaa4') -and -not(Test-Path -LiteralPath "$cl\aaa4 (broken song) (Polished)"))
  T 'a copy that fails its checks is not installed' (($o -match 'NOT INSTALLED aaa5') -and -not(Test-Path -LiteralPath "$cl\aaa5 (no room) (Polished)"))
  foreach($k in 'aaa1 (good)','aaa2 (repeats)'){ $p="$cl\$k (Polished)"; T "$k installed" (Test-Path -LiteralPath $p); if(-not(Test-Path -LiteralPath $p)){$o;continue}
    $i=Get-Content -LiteralPath "$p\Info.dat" -Raw|ConvertFrom-Json; $m=$i._difficultyBeatmapSets[0]._difficultyBeatmaps; T "$k has five difficulties in order" (($m._difficulty -join ',') -eq 'Easy,Normal,Hard,Expert,ExpertPlus')
    $all=foreach($x in $m){Get-Content -LiteralPath "$p\$($x._beatmapFilename)" -Raw|ConvertFrom-Json}; T "$k every file parses with blocks and lights" (@($all|Where-Object{$_._notes.Count -gt 50 -and $_._events.Count -gt 100}).Count -eq 5)
    T "$k busier each step" (-not(1..4|Where-Object{$all[$_]._notes.Count -le $all[$_-1]._notes.Count})) }
  $e=(Get-Content -LiteralPath "$cl\aaa1 (good) (Polished)\Expert.dat" -Raw|ConvertFrom-Json)._notes; $same=0; for($q=0;$q -lt $e.Count;$q++){if($e[$q]._time -eq $good[$q]._time -and $e[$q]._lineIndex -eq $good[$q]._lineIndex -and $e[$q]._cutDirection -eq $good[$q]._cutDirection){$same++}}
  T 'the original blocks are kept exactly' ($e.Count -eq $good.Count -and $same -eq $good.Count)
  $r=(Get-Content -LiteralPath "$cl\aaa2 (repeats) (Polished)\ExpertStandardPolished.dat" -Raw|ConvertFrom-Json)._notes; $rep=0; foreach($h in 0,1){$z=@($r|Where-Object _type -eq $h); for($q=1;$q -lt $z.Count;$q++){if($z[$q]._cutDirection -eq $z[$q-1]._cutDirection -and $z[$q]._time-$z[$q-1]._time -lt 1.99){$rep++}}}; T "repeated swings under a second apart are fixed (left: $rep of 278)" ($rep -eq 0)
  foreach($k in 'aaa1 (good)','aaa2 (repeats)'){ $i=Get-Content -LiteralPath "$cl\$k (Polished)\Info.dat" -Raw|ConvertFrom-Json; $s=$i._difficultyBeatmapSets; $q=@($s|%{"$($_._beatmapCharacteristicName)/$($_._difficultyBeatmaps[-1]._customData._difficultyLabel)/$($_._difficultyBeatmaps[-1]._beatmapFilename)"}|Sort-Object) -join '|'
    # the order in the file does not matter: the game sorts tabs by its own number
    T "$k tabs: Standard, steps, originals" ($q -match 'HardToExpertSteps/Hard\+{5}/StepH5Polished\.dat\|Lawless/Original Expert/Expert\.dat\|(NormalToHardSteps/Normal\+{5}/StepN5Polished\.dat\|)?Standard//ExpertPlusStandardPolished\.dat' -and (Test-Path -LiteralPath "$cl\$k (Polished)\tab-original.png"))
    T "$k stage has a far life bar" ($i._environmentName -eq $(if($k -like 'aaa2*'){'BigMirrorEnvironment'}else{'DefaultEnvironment'})) }
  # Megalovania (2026-12-24): three reversals 0.08 s apart on Expert+ passed every check, because the report only looked at a typical gap.
  $cp="$w\turn"; Copy-Item -LiteralPath "$cl\aaa1 (good) (Polished)" $cp -Recurse; $dll="$root\tools\levelkit\bin\levelkit.dll"; $c0=@(dotnet $dll check $cp -style "$root\ref\official-style.json") -match 'turn round'
  $f="$cp\ExpertPlusStandardPolished.dat"; $j=[IO.File]::ReadAllText($f)|ConvertFrom-Json; $x=@($j._notes|Where-Object _cutDirection -eq 1)[20]; $j._notes=@(@($j._notes)+[pscustomobject](N ($x._time+.15) $x._lineIndex $x._type 0)|Sort-Object _time); [IO.File]::WriteAllText($f,($j|ConvertTo-Json -Depth 9 -Compress)); $c1=@(dotnet $dll check $cp -style "$root\ref\official-style.json") -match 'FAIL.*turn round'
  T 'one impossible turn of the hand is caught' ($c0.Count -eq 0 -and $c1.Count -eq 1)
  # Walls and hands (owner, 2026-12-24): a block inside a wall or hidden behind one, and a cut that starts where the other hand still rests.
  $cp2="$w\room"; Copy-Item -LiteralPath "$cl\aaa1 (good) (Polished)" $cp2 -Recurse; $f="$cp2\HardStandardPolished.dat"; $j=[IO.File]::ReadAllText($f)|ConvertFrom-Json; function Room{ @(dotnet $dll check $cp2 -style "$root\ref\official-style.json") -match 'NOTE Hard:' }; $c0=@(Room)
  $x=@($j._notes|Where-Object _lineIndex -eq 0)[5]; if(-not $x){$x=@($j._notes)[20]}; $keep=$j._obstacles; $j._obstacles=@(@{_time=$x._time-.2;_duration=1;_lineIndex=$x._lineIndex;_type=0;_width=1}); [IO.File]::WriteAllText($f,($j|ConvertTo-Json -Depth 9 -Compress)); $c1=@(Room)
  $j._obstacles=@(@{_time=$x._time-1.5;_duration=1.3;_lineIndex=0;_type=0;_width=[math]::Max(2,$x._lineIndex+1)}); [IO.File]::WriteAllText($f,($j|ConvertTo-Json -Depth 9 -Compress)); $c2=@(Room)
  $j._obstacles=@($keep); $j._notes=@(0..99|ForEach-Object{ N (8+$_*2) 1 0 1 1; N (8.5+$_*2) 1 1 0 0 }); [IO.File]::WriteAllText($f,($j|ConvertTo-Json -Depth 9 -Compress)); $c3=@(Room)
  T 'blocks in or behind a wall are caught' ($c0.Count -eq 0 -and "$c1" -match 'against a wall' -and "$c2" -match 'hidden by a wall'); T 'down then up in one lane by the other hand is caught' ("$c3" -match 'cuts start where the other hand rests')
  $null=& powershell -NoProfile -ExecutionPolicy Bypass -File $tool -All -Undo -Game $w -Out "$w\out"; T 'undo brings back the exact originals' ($h0 -eq ((Get-ChildItem -LiteralPath $cl -Recurse -File|Get-FileHash).Hash -join ''))
  # New downloads (owner, 2026-12-24): done by themselves, once, never the ones the player put back or that failed; the menu does the same by hand.
  $menu="$root\tools\Custom-Levels.ps1"; $env:BS_GAME=$w; $kitc={param([string[]]$a) dotnet $dll custom -style "$root\ref\official-style.json" @a}
  $l1=@(& $kitc '-new'); T 'levels the player put back are left alone' ("$l1" -match 'Nothing new' -or "$l1" -match 'aaa4|aaa5')
  New-Level 'aaa6 (new one)' $good; $a1=(Get-ChildItem -LiteralPath "$cl\aaa6 (new one)" -File|Get-FileHash).Hash -join ''; $l2=@(& $kitc '-new'); T 'a level still being written is left for later' ("$l2" -match 'Nothing new' -and (Test-Path -LiteralPath "$cl\aaa6 (new one)"))
  Get-ChildItem -LiteralPath "$cl\aaa6 (new one)" -File|ForEach-Object{$_.CreationTime=$_.CreationTime.AddMinutes(-5)}; $l3=@(& $kitc '-new'); T 'a new level is upgraded by itself' ("$l3" -match 'INSTALLED aaa6' -and (Test-Path -LiteralPath "$cl\aaa6 (new one) (Polished)\original.polish") -and -not (Test-Path -LiteralPath "$cl\aaa6 (new one)"))
  $null=& $kitc '-undo','-level','aaa6'; T 'and comes back exactly' ($a1 -eq ((Get-ChildItem -LiteralPath "$cl\aaa6 (new one)" -File|Get-FileHash).Hash -join '')); $l4=@(& $kitc '-new'); T 'once put back it stays' ("$l4" -match 'Nothing new'); Remove-Item Env:BS_GAME
} finally { if($w -like "*bslevel-test-$PID"){Remove-Item -LiteralPath $w -Recurse -Force -EA SilentlyContinue} }
# The tabs N, H and E on official levels: each step harder than the last, hands still alternating.
$so=Join-Path $env:TEMP "steps-test-$PID"; $r=@(dotnet "$PSScriptRoot\..\tools\levelkit\bin\levelkit.dll" official-steps -levels popstars,beatsaber,dancedance -style "$PSScriptRoot\..\ref\official-style.json" -out $so); $code=$LASTEXITCODE; $made=@(Get-ChildItem $so -Filter *.dat -ErrorAction SilentlyContinue).Count
if($code -eq 0 -and $made -eq 45 -and -not ($r -match 'FAIL')){'PASS fifteen steps on three official levels'}else{"FAIL steps: exit $code, $made files"; $r -match 'FAIL'; $script:fail++}
# Speeds (owner, 2026-12-24): N is always 70-90% of Hard; H starts at 70% of Expert under 130 BPM (Dance Dance) and at 60% from there; E is the last four of H and 5% more.
$rows=@(); $song='';$tab=''; foreach($l in $r){ if($l -match '^\[(\w)\] (\w+):'){$tab=$Matches[1];$song=$Matches[2]} elseif($l -match '^  (Normal|Hard|Expert)([+-]+)\s*(\d+)%\s*(\d+) blocks.*both hands (\d+)%'){$rows+=[pscustomobject]@{Id="$song$tab";Tab=$tab;Speed=[int]$Matches[3];Blocks=[int]$Matches[4];Both=[int]$Matches[5]}} }
$sp=@($rows|Group-Object Id|ForEach-Object{"$($_.Name) $($_.Group.Speed -join '/')"}|Sort-Object) -join ', '; $want='BeatSaberE 65/70/75/80/85, BeatSaberH 60/65/70/75/80, BeatSaberN 70/75/80/85/90, DanceDanceE 75/80/85/90/95, DanceDanceH 70/75/80/85/90, DanceDanceN 70/75/80/85/90, PopStarsE 65/70/75/80/85, PopStarsH 60/65/70/75/80, PopStarsN 70/75/80/85/90'
$jump=0; foreach($g in $rows|Group-Object Id){for($i=1;$i -lt $g.Count;$i++){if($g.Group[$i].Blocks -gt 1.3*$g.Group[$i-1].Blocks){$jump++}}}; if($sp -eq $want -and -not $jump){'PASS steps have the right speeds and climb evenly'}else{"FAIL steps: $sp, $jump jumps"; $script:fail++}
# E asks for more moments with both hands than H.
$less=@('BeatSaber','DanceDance','PopStars'|Where-Object{ ($rows|Where-Object Id -eq "$($_)E"|Measure-Object Both -Average).Average -lt 1.3*($rows|Where-Object Id -eq "$($_)H"|Measure-Object Both -Average).Average }); if(-not $less){'PASS E uses both hands at once more than H'}else{"FAIL both hands: $($less -join ', ')"; $script:fail++}
# Blocks behind each other in a lane (owner, 2026-12-24): no other colour close behind, no arrow the player could not guess.
$lane=@($r -match 'close behind'); $bad=@($lane|?{$_ -notmatch 'lanes: [0-1] unguessable, other colour close behind [0-5]/1000'}); if($lane.Count -eq 45 -and -not $bad){'PASS lanes readable in all steps'}else{"FAIL lanes: $($lane.Count) lines, $($bad.Count) bad"; $script:fail++}
if(Test-Path $so){Remove-Item -LiteralPath $so -Recurse -Force}
# The safety check passes here, and finds hidden characters, downloads and a swapped program file in a copy.
if(-not (Test-Path (Join-Path (Split-Path $PSScriptRoot) '.git'))){ 'SKIP safety and commit tests: they need the repository, not the download' } else {
$sr=Split-Path $PSScriptRoot; $null=& powershell -NoProfile -ExecutionPolicy Bypass -File "$sr\tools\Check-Safety.ps1"; $clean=$LASTEXITCODE -eq 0; $sc=Join-Path $env:TEMP "safety-test-$PID"; git clone -q $sr $sc 2>$null; Copy-Item "$sr\tools\Check-Safety.ps1" "$sc\tools"
[IO.File]::AppendAllText("$sc\SKILL.md","x$([char]0x200B)y"); [IO.File]::AppendAllText("$sc\tools\Find-Game.ps1","`n(New-Object Net.Web$("Cl"+"ient"))"); [IO.File]::AppendAllText("$sc\tools\levelkit\NVorbis.dll",'x'); $f=@(& powershell -NoProfile -ExecutionPolicy Bypass -File "$sc\tools\Check-Safety.ps1") -match '^FAIL'; if($sc -like '*safety-test-*'){Remove-Item -LiteralPath $sc -Recurse -Force}
if($clean -and "$f" -match 'invisible' -and "$f" -match 'internet' -and "$f" -match 'program files'){'PASS safety check: clean here, finds planted faults'}else{"FAIL safety check: clean $clean, found $f"; $script:fail++}
# Every commit says why, not only what (owner, 2026-12-24).
$rt=Split-Path $PSScriptRoot; $msg=(git -C $rt log -1 --format=%B) -join "`n"; if($msg -match '(?m)^Why: \S' -and (git -C $rt log -1 --name-only --format=) -contains 'CHANGELOG.md'){'PASS last commit says why and has a changelog entry'}else{'FAIL last commit: no "Why:" line or no CHANGELOG.md entry'; $script:fail++}
}
if($fail){"$fail FAILED";exit 1}else{'ALL PASS';exit 0}
