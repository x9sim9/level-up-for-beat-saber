<# Builds the slider levels (every difficulty at 50% to 95%) for the official songs from the Beat Saber on this PC, and puts them where the mod reads them.
   Uses no internet. Runs at low priority. The levels in place stay as they are until every new one is ready.
   -Game <folder>   when the game is not found by itself
   -Levels a,b      only these songs; the others stay as they are (default: all)
   -Out <folder>    somewhere else than <game>\UserData\LevelUp
   -Remix a,b       make remixes of these songs only (default: all), or none
   -NoCustom        leave custom levels alone
   -WithMod         from the repo only: also build the mod and put it, and the level builder it starts for new songs, in the game #>
param([string]$Game,[string]$Levels='all',[string]$Out,[string]$Remix='all',[switch]$NoCustom,[switch]$WithMod)
$ErrorActionPreference='Stop'; $tmp=Join-Path $env:TEMP "bs-levels-$PID"; $sw=[Diagnostics.Stopwatch]::StartNew()
function Running{ [bool](Get-Process 'Beat Saber' -EA SilentlyContinue) }
try{
  $Game=& "$PSScriptRoot\Find-Game.ps1" $Game; & "$PSScriptRoot\Test-Needs.ps1" -Game $Game -NoMods:([bool]$Out); if($LASTEXITCODE){exit 1}
  # In the mod's download the ready-built tool lies beside this script. In the repo it is built first.
  $packed=Test-Path "$PSScriptRoot\levelkit.dll"; if($packed){$kit="$PSScriptRoot\levelkit.dll";$ref="$PSScriptRoot\ref"}else{ $kit="$PSScriptRoot\levelkit\bin\levelkit.dll";$ref="$PSScriptRoot\..\ref"; $b=dotnet build "$PSScriptRoot\levelkit" -c Release -o "$PSScriptRoot\levelkit\bin" -v q; if($LASTEXITCODE){$b;throw 'The level tool did not build. It needs the .NET SDK.'} }
  $env:BS_GAME=$Game; if(-not $Out){$Out="$Game\UserData\LevelUp"}; $toGame=$WithMod -or [IO.Path]::GetFullPath($Out).StartsWith([IO.Path]::GetFullPath($Game),'OrdinalIgnoreCase')
  if($toGame -and (Running)){throw 'Close Beat Saber first.'}
  "Building new difficulties for the official songs in $Game."; "This takes about an hour on a fast PC and can take several hours on a slower one. You can keep using the PC, but do not start Beat Saber yet."
  $env:DOTNET_gcServer='1' <# else memory clean-up holds up all but a few threads #>; (Get-Process -Id $PID).PriorityClass='BelowNormal'; New-Item -ItemType Directory -Force $tmp|Out-Null; $log=New-Object Collections.Generic.List[string]
  dotnet $kit levels -levels $Levels -style "$ref\official-style.json" -out "$tmp\new" -remix $(if($Remix -and $Remix -ne 'none'){$Remix}else{','}) -jobs ([math]::Max(1,[int]([Environment]::ProcessorCount/8)))|ForEach-Object{ $log.Add($_); if($_ -match '^DONE (\d+) (\d+) (.+)'){"  $($Matches[1]) of $($Matches[2]) songs: $($Matches[3])"} }
  if($LASTEXITCODE -or -not (Test-Path "$tmp\new\index.json")){ $log|Select-Object -Last 5; throw 'The levels were not built. Nothing was changed.' }
  $new=@(([IO.File]::ReadAllText("$tmp\new\index.json")|ConvertFrom-Json).levels); $files=@($new|ForEach-Object{$_.tabs.PSObject.Properties.Value}|ForEach-Object{$_.steps.file}); if(-not $files.Count -or @($files|Where-Object{-not(Test-Path -LiteralPath "$tmp\new\$_")})){throw 'Some levels are missing. Nothing was changed.'}
  if($WithMod){ & powershell -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\mod\build.ps1" -Out "$tmp\mod" -Game $Game; if($LASTEXITCODE){throw 'The mod did not build. Nothing was changed.'} }
  if($toGame -and (Running)){throw 'Beat Saber was started meanwhile. Nothing was changed: close it and run this again.'}
  New-Item -ItemType Directory -Force $Out|Out-Null
  if($Levels -ne 'all' -and (Test-Path "$Out\index.json")){ dotnet $kit merge -from "$tmp\new" -into $Out; if($LASTEXITCODE){throw 'The new songs could not be added.'} }
  else{ Get-ChildItem -LiteralPath $Out -File|Where-Object{$_.Name -match '-((LU|RX)[0-4]-\d+|[NE]?[1-5])\.dat$'}|Remove-Item; Copy-Item "$tmp\new\*" $Out -Force }
  if($WithMod){ Copy-Item "$tmp\mod\LevelUp.dll" "$Game\Plugins" -Force; & "$PSScriptRoot\Copy-Builder.ps1" -Kit (Split-Path $kit) -To "$Game\UserData\LevelUp" }
  [IO.File]::WriteAllLines("$Out\build-report.txt",$log); $left=@($log -match '^NOT MADE'); $left
  "READY: $($new.Count) songs, $($files.Count) levels, in $([int]$sw.Elapsed.TotalMinutes) minutes$(if($left){". $($left.Count) songs were left out, see build-report.txt"}). "; $code=0
  $set="$Game\UserData\LevelUp\settings.json"; $auto=-not (Test-Path -LiteralPath $set) -or ([IO.File]::ReadAllText($set)|ConvertFrom-Json).upgradeNewLevels -ne $false
  if($toGame -and -not $NoCustom -and $Levels -eq "all" -and -not $auto){ ""; "Your custom songs stay as they are: automatic upgrades are off." }
  elseif($toGame -and -not $NoCustom -and $Levels -eq "all"){ ""; "Now your custom songs. The originals are kept, in a tab of their own. This can take a few minutes for each song."; dotnet $kit custom -new -style "$ref\official-style.json" -jobs ([math]::Max(1,[int]([Environment]::ProcessorCount/4))); if($LASTEXITCODE){"Some custom songs were not upgraded and stay as they were. The official songs are ready."} }
  if($toGame){ ""; "DONE. You can start Beat Saber now." }
}catch{ "STOPPED: $($_.Exception.Message)"; $code=1 }finally{ if($tmp -like '*bs-levels-*' -and (Test-Path $tmp)){Remove-Item -LiteralPath $tmp -Recurse -Force -EA SilentlyContinue} }
exit $code
