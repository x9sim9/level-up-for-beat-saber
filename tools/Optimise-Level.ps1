<# Makes a polished copy of a Beat Saber community level. The original is never changed.
   -Level <key or part of the folder name>   one level, e.g. 56917
   -All                                      every custom level
   -Install                                  put copies that pass every check into the game (default: -Out only)
   -Undo                                     remove the polished copy of -Level (or of every level with -All)
   -Restudy                                  learn the official style again, after a game update or new packs #>
param([string]$Level,[switch]$All,[switch]$Install,[switch]$Undo,[switch]$Restudy,
      [string]$Game='C:\Program Files (x86)\Steam\steamapps\common\Beat Saber',[string]$Out='C:\Temp\beat-saber-polish')
$ErrorActionPreference='Stop'; $here=Split-Path $PSCommandPath; $kit="$here\levelkit"; $dll="$kit\bin\levelkit.dll"; $style=(Resolve-Path "$here\..\ref").Path+'\official-style.json'
$levels="$Game\Beat Saber_Data\CustomLevels"; if(-not(Test-Path -LiteralPath $levels)){throw "No CustomLevels folder in $Game"}; $env:BS_GAME=$Game
$newest=(Get-ChildItem "$kit\*.cs","$kit\*.csproj"|Sort-Object LastWriteTime|Select-Object -Last 1).LastWriteTime
if(-not(Test-Path $dll) -or (Get-Item $dll).LastWriteTime -lt $newest){ $b=dotnet build $kit -c Release -o "$kit\bin" -v q; if($LASTEXITCODE){$b;throw 'levelkit did not build'}; (Get-Item $dll).LastWriteTime=Get-Date }
if($Restudy){ dotnet $dll stages -out (Join-Path (Split-Path $style) "stages.json"); dotnet $dll study -out $style; if($LASTEXITCODE){throw 'study failed'}; if(-not($Level -or $All)){return} }
if(-not $Level -and -not $All){throw 'Give -Level or -All'}
$dirs=@(Get-ChildItem -LiteralPath $levels -Directory|Where-Object{$All -or $_.Name -eq $Level -or $_.Name -like "$([WildcardPattern]::Escape($Level)) *" -or ($Level.Length -gt 5 -and $_.Name -like "*$([WildcardPattern]::Escape($Level))*")})
if($Undo){ foreach($d in $dirs|Where-Object{$_.Name -like '* (Polished)' -and (Test-Path -LiteralPath "$($_.FullName)\polish-report.txt")}){ Remove-Item -LiteralPath $d.FullName -Recurse -Force; "REMOVED $($d.Name)" }; return }
$dirs=@($dirs|Where-Object Name -notlike '* (Polished)'); if(-not $dirs){throw "No level matches '$Level'"}; if($Level -and $dirs.Count -gt 1){$dirs.Name;throw 'More than one level matches'}
New-Item -ItemType Directory -Force $Out|Out-Null; $bad=0
foreach($d in $dirs){ $t=dotnet $dll improve $d.FullName -out $Out -style $style; $c=$LASTEXITCODE; $copy="$Out\$($d.Name) (Polished)"
  if($c -eq 0 -and $Install){ $to="$levels\$($d.Name) (Polished)"; if((Test-Path -LiteralPath $to) -and -not(Test-Path -LiteralPath "$to\polish-report.txt")){throw "$to was not made by this tool"}
    if(Test-Path -LiteralPath $to){Remove-Item -LiteralPath $to -Recurse -Force}; Copy-Item -LiteralPath $copy -Destination $to -Recurse
    foreach($f in Get-ChildItem -LiteralPath $copy -File){ if((Get-FileHash -LiteralPath $f.FullName).Hash -ne (Get-FileHash -LiteralPath "$to\$($f.Name)").Hash){throw "Copy differs: $($f.Name)"} } }
  $s=if($c -eq 0){if($Install){'INSTALLED'}else{'MADE'}}elseif($c -eq 2){'SKIPPED'}else{$bad++;'NOT INSTALLED'}; if($All){"$s $($d.Name)"; $t|Where-Object{$_ -match 'FAIL|SKIPPED'}}else{$t;$s} }
if($bad){exit 1}else{exit 0}
