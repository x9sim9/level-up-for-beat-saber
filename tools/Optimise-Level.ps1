<# Makes a polished version of a Beat Saber community level.
   -Install leaves ONE song in the game: the original folder is packed into the polished one (original.polish, a zip),
   checked by hash, and only then removed. Running it again always starts from that original.
   -Level <key or part of the folder name>   one level, e.g. 56917
   -All                                      every custom level
   -Install                                  put levels that pass every check into the game (default: -Out only)
   -Undo                                     put the original folder back and remove the polished one (-Level or -All)
   -Restudy                                  learn the official style again, after a game update or new packs #>
param([string]$Level,[switch]$All,[switch]$Install,[switch]$Undo,[switch]$Restudy,
      [string]$Game,[string]$Out=(Join-Path $env:TEMP 'beat-saber-polish'))
$ErrorActionPreference='Stop'; $here=Split-Path $PSCommandPath; $kit="$here\levelkit"; $dll="$kit\bin\levelkit.dll"; $style=(Resolve-Path "$here\..\ref").Path+'\official-style.json'
$Game=& "$here\Find-Game.ps1" $Game; $levels="$Game\Beat Saber_Data\CustomLevels"; if(-not(Test-Path -LiteralPath $levels)){throw "No CustomLevels folder in $Game"}; $env:BS_GAME=$Game
$newest=(Get-ChildItem "$kit\*.cs","$kit\*.csproj"|Sort-Object LastWriteTime|Select-Object -Last 1).LastWriteTime
if(-not(Test-Path $dll) -or (Get-Item $dll).LastWriteTime -lt $newest){ $b=dotnet build $kit -c Release -o "$kit\bin" -v q; if($LASTEXITCODE){$b;throw 'levelkit did not build'}; (Get-Item $dll).LastWriteTime=Get-Date }
if($Restudy){ dotnet $dll stages -out (Join-Path (Split-Path $style) 'stages.json'); dotnet $dll study -out $style; if($LASTEXITCODE){throw 'study failed'}; dotnet $dll wrist -out (Join-Path (Split-Path $style) 'wrist.json'); if($LASTEXITCODE){throw 'wrist study failed'}; dotnet $dll baseline -style $style -out (Join-Path (Split-Path $style) 'expert-speeds.json'); if($LASTEXITCODE){throw 'baseline study failed'}; dotnet $dll lanes -out (Join-Path (Split-Path $style) 'lanes.json'); if($LASTEXITCODE){throw 'lane study failed'}; dotnet $dll patterns -out (Join-Path (Split-Path $style) 'patterns.json'); if($LASTEXITCODE){throw 'pattern study failed'}; dotnet $dll grade -style $style; if($LASTEXITCODE){throw 'difficulty study failed'}; if(-not($Level -or $All)){return} }
if(-not $Level -and -not $All){throw 'Give -Level or -All'}

# The work itself is in levelkit\Custom.cs, the same code the mod uses for new downloads.
$a=@('custom','-style',$style); if($All){$a+='-all'}else{$a+='-level',$Level,'-tell'}
if($Undo){$a+='-undo'}elseif($Install){$a+='-jobs',[math]::Max(1,[int]([Environment]::ProcessorCount/4))}else{ New-Item -ItemType Directory -Force $Out|Out-Null; $a+='-make-only','-out',(Resolve-Path $Out).Path,'-jobs',[math]::Max(1,[int]([Environment]::ProcessorCount/4)) }
$env:DOTNET_gcServer='1'; [Console]::OutputEncoding=[Text.Encoding]::UTF8; dotnet $dll @a; exit $LASTEXITCODE
