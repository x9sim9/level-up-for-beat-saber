# Runs in a throwaway game folder. Checks the promises SKILL.md makes, on small made-up levels.
$ErrorActionPreference='Stop'; $fail=0; function T($n,$ok){ if($ok){"PASS $n"}else{"FAIL $n";$script:fail++} }
$root=Split-Path (Split-Path $PSCommandPath); $tool="$root\tools\Optimise-Level.ps1"; $w=Join-Path $env:TEMP "bslevel-test-$PID"; $cl="$w\Beat Saber_Data\CustomLevels"
$real='C:\Program Files (x86)\Steam\steamapps\common\Beat Saber\Beat Saber_Data\CustomLevels'; $egg=Get-ChildItem -LiteralPath $real -Recurse -File|Where-Object{$_.Extension -eq ".egg" -and $_.Length -gt 1MB}|Sort-Object Length|Select-Object -First 1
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
  $hp="$cl\aaa1 (good) (Polished)\Step1Polished.dat"; $i1=(Get-FileHash -LiteralPath $hp).Hash; $null=& powershell -NoProfile -ExecutionPolicy Bypass -File $tool -Level aaa1 -Install -Game $w -Out "$w\out"
  T 'polishing again starts from the packed original' ($i1 -eq (Get-FileHash -LiteralPath $hp).Hash -and @(Get-ChildItem -LiteralPath $cl -Directory).Count -eq 5)
  $s3=(Get-Content -LiteralPath "$cl\aaa3 (onesaber) (Polished)\Info.dat" -Raw|ConvertFrom-Json)._difficultyBeatmapSets; T 'a one-saber level gets five two-handed difficulties and keeps its own' ((@($s3|%{"$($_._beatmapCharacteristicName):$(@($_._difficultyBeatmaps).Count)"}|Sort-Object) -join ' ') -eq 'Legacy:5 OneSaber:1 Standard:5')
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
    T "$k tabs: Standard, five steps, Community" ($q -eq 'Lawless/Community Expert/Expert.dat|Legacy/Expert-/Step5Polished.dat|Standard//ExpertPlusStandardPolished.dat')
    T "$k stage has a far life bar" ($i._environmentName -eq $(if($k -like 'aaa2*'){'BigMirrorEnvironment'}else{'DefaultEnvironment'})) }
  # Megalovania (2026-12-24): three reversals 0.08 s apart on Expert+ passed every check, because the report only looked at a typical gap.
  $cp="$w\turn"; Copy-Item -LiteralPath "$cl\aaa1 (good) (Polished)" $cp -Recurse; $dll="$root\tools\levelkit\bin\levelkit.dll"; $c0=@(dotnet $dll check $cp -style "$root\ref\official-style.json") -match 'turn round'
  $f="$cp\ExpertPlusStandardPolished.dat"; $j=[IO.File]::ReadAllText($f)|ConvertFrom-Json; $x=@($j._notes|Where-Object _cutDirection -eq 1)[20]; $j._notes=@(@($j._notes)+[pscustomobject](N ($x._time+.15) $x._lineIndex $x._type 0)|Sort-Object _time); [IO.File]::WriteAllText($f,($j|ConvertTo-Json -Depth 9 -Compress)); $c1=@(dotnet $dll check $cp -style "$root\ref\official-style.json") -match 'FAIL.*turn round'
  T 'one impossible turn of the hand is caught' ($c0.Count -eq 0 -and $c1.Count -eq 1)
  $null=& powershell -NoProfile -ExecutionPolicy Bypass -File $tool -All -Undo -Game $w -Out "$w\out"; T 'undo brings back the exact originals' ($h0 -eq ((Get-ChildItem -LiteralPath $cl -Recurse -File|Get-FileHash).Hash -join ''))
} finally { if($w -like "*bslevel-test-$PID"){Remove-Item -LiteralPath $w -Recurse -Force -EA SilentlyContinue} }
# Five steps between Hard and Expert on official levels: each harder than the last, all between Hard and Expert, hands still alternating.
$so=Join-Path $env:TEMP "steps-test-$PID"; $r=@(dotnet "$PSScriptRoot\..\tools\levelkit\bin\levelkit.dll" official-steps -levels popstars,beatsaber,dancedance -style "$PSScriptRoot\..\ref\official-style.json" -out $so); $code=$LASTEXITCODE; $made=@(Get-ChildItem $so -Filter *.dat -ErrorAction SilentlyContinue).Count
if($code -eq 0 -and $made -eq 15 -and -not ($r -match 'FAIL')){'PASS five steps on three official levels'}else{"FAIL five steps: exit $code, $made files"; $r -match 'FAIL'; $script:fail++}
# Tempo split and even steps (owner, 2026-12-24): Dance Dance (114 BPM) starts at 70%, the others at 60%; no step has over 30% more blocks than the one before.
$pc=@($r|?{$_ -match '^  (Hard\+|Expert-)\S*\s+(\d+)%\s*(\d+) blocks'}|%{$null=$_ -match '(\d+)%\s*(\d+) blocks'; ,@([int]$Matches[1],[int]$Matches[2])}); $jump=0; for($i=1;$i -lt $pc.Count;$i++){if($i%5 -and $pc[$i][1] -gt 1.3*$pc[$i-1][1]){$jump++}}
$st=@(0,5,10|%{$pc[$_][0]}) -join ','; if($pc.Count -eq 15 -and $st -eq '60,70,60' -and -not $jump){'PASS steps start at the right speed and climb evenly'}else{"FAIL steps: $($pc.Count) lines, start $st, $jump jumps"; $script:fail++}
# Blocks behind each other in a lane (owner, 2026-12-24): no other colour close behind, no arrow the player could not guess.
$lane=@($r -match 'close behind'); $bad=@($lane|?{$_ -notmatch 'lanes: 0 unguessable, other colour close behind [0-5]/1000'}); if($lane.Count -eq 15 -and -not $bad){'PASS lanes readable in all fifteen steps'}else{"FAIL lanes: $($lane.Count) lines, $($bad.Count) bad"; $script:fail++}
if(Test-Path $so){Remove-Item -LiteralPath $so -Recurse -Force}
# Every commit says why, not only what (owner, 2026-12-24).
$rt=Split-Path $PSScriptRoot; $msg=(git -C $rt log -1 --format=%B) -join "`n"; if($msg -match '(?m)^Why: \S' -and (git -C $rt log -1 --name-only --format=) -contains 'CHANGELOG.md'){'PASS last commit says why and has a changelog entry'}else{'FAIL last commit: no "Why:" line or no CHANGELOG.md entry'; $script:fail++}
if($fail){"$fail FAILED";exit 1}else{'ALL PASS';exit 0}
