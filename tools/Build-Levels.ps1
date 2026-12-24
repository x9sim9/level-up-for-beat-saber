<# Builds the extra steps for the official songs from the Beat Saber on this PC, and puts them where the mod reads them.
   No Claude, no internet. Runs at low priority. The levels in place stay as they are until every new one is ready.
   -Game <folder>   when the game is not found by itself
   -Levels a,b      only these songs; the others stay as they are (default: all)
   -Out <folder>    somewhere else than <game>\UserData\OfficialHardPlus
   -WithMod         from the repo only: also build the mod and put it in <game>\Plugins #>
param([string]$Game,[string]$Levels='all',[string]$Out,[switch]$WithMod)
$ErrorActionPreference='Stop'; $tmp=Join-Path $env:TEMP "bs-levels-$PID"; $sw=[Diagnostics.Stopwatch]::StartNew()
function Running{ [bool](Get-Process 'Beat Saber' -EA SilentlyContinue) }
try{
  if(-not (Get-Command dotnet -EA SilentlyContinue) -or -not (@(dotnet --list-runtimes) -match '^Microsoft\.NETCore\.App ([6-9]|\d\d)\.')){ throw 'This needs the free .NET Runtime from Microsoft, version 6 or newer: https://dotnet.microsoft.com/download' }
  # In the mod's download the ready-built tool lies beside this script. In the repo it is built first.
  $packed=Test-Path "$PSScriptRoot\levelkit.dll"; if($packed){$kit="$PSScriptRoot\levelkit.dll";$ref="$PSScriptRoot\ref"}else{ $kit="$PSScriptRoot\levelkit\bin\levelkit.dll";$ref="$PSScriptRoot\..\ref"; $b=dotnet build "$PSScriptRoot\levelkit" -c Release -o "$PSScriptRoot\levelkit\bin" -v q; if($LASTEXITCODE){$b;throw 'The level tool did not build. It needs the .NET SDK.'} }
  $env:BS_GAME=$Game=& "$PSScriptRoot\Find-Game.ps1" $Game; if(-not $Out){$Out="$Game\UserData\OfficialHardPlus"}; $toGame=$WithMod -or [IO.Path]::GetFullPath($Out).StartsWith([IO.Path]::GetFullPath($Game),'OrdinalIgnoreCase')
  if($toGame -and (Running)){throw 'Close Beat Saber first.'}
  "Building from $Game. This takes a while: about 20 minutes for all songs on a fast 16-core PC, over an hour on a slower one. You can keep using the PC."
  $env:DOTNET_gcServer='1' <# else memory clean-up holds up all but a few threads #>; (Get-Process -Id $PID).PriorityClass='BelowNormal'; New-Item -ItemType Directory -Force $tmp|Out-Null; $log=New-Object Collections.Generic.List[string]
  dotnet $kit official-steps -levels $Levels -style "$ref\official-style.json" -out "$tmp\new" -leave-out|ForEach-Object{ $log.Add($_); if($_ -match '^DONE (\d+) (\d+) (.+)'){"  $($Matches[1]) of $($Matches[2]) songs: $($Matches[3])"} }
  if($LASTEXITCODE -or -not (Test-Path "$tmp\new\index.json")){ $log|Select-Object -Last 5; throw 'The levels were not built. Nothing was changed.' }
  $new=@(([IO.File]::ReadAllText("$tmp\new\index.json")|ConvertFrom-Json).levels); $files=@($new.tabs.steps.file); if(-not $files.Count -or @($files|Where-Object{-not(Test-Path -LiteralPath "$tmp\new\$_")})){throw 'Some levels are missing. Nothing was changed.'}
  if($WithMod){ & powershell -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\officialhardplus\build.ps1" -Out "$tmp\mod" -Game $Game; if($LASTEXITCODE){throw 'The mod did not build. Nothing was changed.'} }
  if($toGame -and (Running)){throw 'Beat Saber was started meanwhile. Nothing was changed: close it and run this again.'}
  New-Item -ItemType Directory -Force $Out|Out-Null
  if($Levels -ne 'all' -and (Test-Path "$Out\index.json")){ dotnet $kit merge -from "$tmp\new" -into $Out; if($LASTEXITCODE){throw 'The new songs could not be added.'} }
  else{ Get-ChildItem -LiteralPath $Out -File|Where-Object{$_.Name -match '-[NE]?[1-5]\.dat$'}|Remove-Item; Copy-Item "$tmp\new\*" $Out -Force }
  if($WithMod){ Copy-Item "$tmp\mod\OfficialHardPlus.dll" "$Game\Plugins" -Force }
  [IO.File]::WriteAllLines("$Out\build-report.txt",$log); $left=@($log -match '^LEFT OUT'); $left
  "READY: $($new.Count) songs, $($files.Count) extra steps, in $([int]$sw.Elapsed.TotalMinutes) minutes$(if($left){". $($left.Count) tabs were left out, see build-report.txt"}). Start Beat Saber."; $code=0
}catch{ "STOPPED: $($_.Exception.Message)"; $code=1 }finally{ if($tmp -like '*bs-levels-*' -and (Test-Path $tmp)){Remove-Item -LiteralPath $tmp -Recurse -Force -EA SilentlyContinue} }
exit $code
