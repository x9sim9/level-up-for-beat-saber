<# Makes a polished version of a Beat Saber community level.
   -Install leaves ONE song in the game: the original folder is packed into the polished one (original.polish, a zip),
   checked by hash, and only then removed. Running it again always starts from that original.
   -Level <key or part of the folder name>   one level, e.g. 56917
   -All                                      every custom level
   -Install                                  put levels that pass every check into the game (default: -Out only)
   -Undo                                     put the original folder back and remove the polished one (-Level or -All)
   -Restudy                                  learn the official style again, after a game update or new packs #>
param([string]$Level,[switch]$All,[switch]$Install,[switch]$Undo,[switch]$Restudy,
      [string]$Game='C:\Program Files (x86)\Steam\steamapps\common\Beat Saber',[string]$Out='C:\Temp\beat-saber-polish')
$ErrorActionPreference='Stop'; $here=Split-Path $PSCommandPath; $kit="$here\levelkit"; $dll="$kit\bin\levelkit.dll"; $style=(Resolve-Path "$here\..\ref").Path+'\official-style.json'
$levels="$Game\Beat Saber_Data\CustomLevels"; if(-not(Test-Path -LiteralPath $levels)){throw "No CustomLevels folder in $Game"}; $env:BS_GAME=$Game
$newest=(Get-ChildItem "$kit\*.cs","$kit\*.csproj"|Sort-Object LastWriteTime|Select-Object -Last 1).LastWriteTime
if(-not(Test-Path $dll) -or (Get-Item $dll).LastWriteTime -lt $newest){ $b=dotnet build $kit -c Release -o "$kit\bin" -v q; if($LASTEXITCODE){$b;throw 'levelkit did not build'}; (Get-Item $dll).LastWriteTime=Get-Date }
if($Restudy){ dotnet $dll stages -out (Join-Path (Split-Path $style) 'stages.json'); dotnet $dll study -out $style; if($LASTEXITCODE){throw 'study failed'}; dotnet $dll wrist -out (Join-Path (Split-Path $style) 'wrist.json'); if($LASTEXITCODE){throw 'wrist study failed'}; dotnet $dll baseline -style $style -out (Join-Path (Split-Path $style) 'expert-speeds.json'); if($LASTEXITCODE){throw 'baseline study failed'}; dotnet $dll lanes -out (Join-Path (Split-Path $style) 'lanes.json'); if($LASTEXITCODE){throw 'lane study failed'}; dotnet $dll patterns -out (Join-Path (Split-Path $style) 'patterns.json'); if($LASTEXITCODE){throw 'pattern study failed'}; dotnet $dll grade -style $style; if($LASTEXITCODE){throw 'difficulty study failed'}; if(-not($Level -or $All)){return} }
if(-not $Level -and -not $All){throw 'Give -Level or -All'}

# original.polish holds the files the polished level changed, plus files.json: every original file with its hash.
Add-Type -AssemblyName System.IO.Compression.FileSystem
function Get-Hashes($p){ $h=[ordered]@{}; $p=(Get-Item -LiteralPath $p).FullName.TrimEnd('\'); foreach($f in Get-ChildItem -LiteralPath $p -File -Recurse|Sort-Object FullName){$h[$f.FullName.Substring($p.Length+1)]=(Get-FileHash -LiteralPath $f.FullName).Hash}; $h }
function Copy-To($from,$to){ New-Item -ItemType Directory -Force (Split-Path $to)|Out-Null; Copy-Item -LiteralPath $from -Destination $to }
function Save-Original($orig,$pol){ $h=Get-Hashes $orig; $tmp="$Out\pack-$PID"; New-Item -ItemType Directory -Force $tmp|Out-Null
  foreach($k in $h.Keys){ $q="$pol\$k"; if(-not(Test-Path -LiteralPath $q) -or (Get-FileHash -LiteralPath $q).Hash -ne $h[$k]){ Copy-To "$orig\$k" "$tmp\$k" } }
  [IO.File]::WriteAllText("$tmp\files.json",($h|ConvertTo-Json)); $z="$pol\original.polish"; if(Test-Path -LiteralPath $z){Remove-Item -LiteralPath $z}
  [IO.Compression.ZipFile]::CreateFromDirectory($tmp,$z); Remove-Item -LiteralPath $tmp -Recurse -Force }
function Restore-Original($pol,$to){ if(Test-Path -LiteralPath $to){throw "$to is already there"}
  [IO.Compression.ZipFile]::ExtractToDirectory("$pol\original.polish",$to); $l=Get-Content -LiteralPath "$to\files.json" -Raw -Encoding UTF8|ConvertFrom-Json; Remove-Item -LiteralPath "$to\files.json"
  foreach($x in $l.PSObject.Properties){ $f="$to\$($x.Name)"; if(-not(Test-Path -LiteralPath $f)){Copy-To "$pol\$($x.Name)" $f}; if((Get-FileHash -LiteralPath $f).Hash -ne $x.Value){throw "Original not intact: $($x.Name)"} } }

$dirs=@(Get-ChildItem -LiteralPath $levels -Directory|Where-Object{$All -or $_.Name -eq $Level -or $_.Name -like "$([WildcardPattern]::Escape($Level)) *" -or ($Level.Length -gt 5 -and $_.Name -like "*$([WildcardPattern]::Escape($Level))*")})
if($Undo){ New-Item -ItemType Directory -Force $Out|Out-Null
  foreach($d in $dirs|Where-Object{$_.Name -like '* (Polished)' -and (Test-Path -LiteralPath "$($_.FullName)\polish-report.txt")}){ $o=$d.FullName -replace ' \(Polished\)$',''
    if(-not(Test-Path -LiteralPath $o)){ if(-not(Test-Path -LiteralPath "$($d.FullName)\original.polish")){"KEPT $($d.Name): no original to go back to";continue}; Restore-Original $d.FullName $o }
    Remove-Item -LiteralPath $d.FullName -Recurse -Force; "RESTORED $(Split-Path $o -Leaf)" }; return }
New-Item -ItemType Directory -Force $Out|Out-Null; $src="$Out\originals-$PID"
$dirs=@(foreach($d in $dirs){ if($d.Name -notlike '* (Polished)'){$d;continue}; $n=$d.Name -replace ' \(Polished\)$',''
  if((Test-Path -LiteralPath "$levels\$n") -or -not(Test-Path -LiteralPath "$($d.FullName)\original.polish")){continue}; New-Item -ItemType Directory -Force $src|Out-Null; Restore-Original $d.FullName "$src\$n"; Get-Item -LiteralPath "$src\$n" })
if(-not $dirs){throw "No level matches '$Level'"}; if($Level -and $dirs.Count -gt 1){$dirs.Name;throw 'More than one level matches'}
# Make them all first, a few at a time; then install one by one.
$jobs=@{}; $logs="$Out\logs-$PID"; New-Item -ItemType Directory -Force $logs|Out-Null; $n=0
foreach($d in $dirs){ while(@($jobs.Values|Where-Object{-not $_.P.HasExited}).Count -ge 14){Start-Sleep -Milliseconds 300}; $n++; $f="$logs\$n.txt"
  $p=Start-Process dotnet -ArgumentList "`"$dll`" improve `"$($d.FullName)`" -out `"$Out`" -style `"$style`"" -NoNewWindow -PassThru -RedirectStandardOutput $f; $null=$p.Handle; $jobs[$d.FullName]=@{P=$p;F=$f} }
$bad=0
foreach($d in $dirs){ $j=$jobs[$d.FullName]; $j.P.WaitForExit(); $t=@(Get-Content -LiteralPath $j.F -Encoding UTF8); $c=$j.P.ExitCode;
 $copy="$Out\$($d.Name) (Polished)"
  if($c -eq 0 -and $Install){ $to="$levels\$($d.Name) (Polished)"; if((Test-Path -LiteralPath $to) -and -not(Test-Path -LiteralPath "$to\polish-report.txt")){throw "$to was not made by this tool"}
    Save-Original $d.FullName $copy; $probe="$Out\probe-$PID"; Restore-Original $copy $probe; if((Get-Hashes $probe|ConvertTo-Json) -ne (Get-Hashes $d.FullName|ConvertTo-Json)){throw 'The packed original does not match'}; Remove-Item -LiteralPath $probe -Recurse -Force
    if(Test-Path -LiteralPath $to){Remove-Item -LiteralPath $to -Recurse -Force}; Copy-Item -LiteralPath $copy -Destination $to -Recurse
    if((Get-Hashes $copy|ConvertTo-Json) -ne (Get-Hashes $to|ConvertTo-Json)){throw "The installed copy of $($d.Name) differs"}
    if(Test-Path -LiteralPath "$levels\$($d.Name)"){Remove-Item -LiteralPath "$levels\$($d.Name)" -Recurse -Force} }
  $s=if($c -eq 0){if($Install){'INSTALLED'}else{'MADE'}}elseif($c -eq 2){'SKIPPED'}else{$bad++;'NOT INSTALLED'}; if($All){"$s $($d.Name)"; $t|Where-Object{$_ -match 'FAIL|SKIPPED'}}else{$t;$s} }
Remove-Item -LiteralPath $logs -Recurse -Force
if(Test-Path -LiteralPath $src){Remove-Item -LiteralPath $src -Recurse -Force}
if($bad){exit 1}else{exit 0}
