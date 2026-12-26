# Is everything the mod needs on this PC? Says in plain words what is missing and what to do. Returns the number of missing things.
param([Parameter(Mandatory)][string]$Game,[switch]$NoMods)
$miss=0
function Say($what,$steps){ Write-Host ''; Write-Host "MISSING: $what" -ForegroundColor Yellow; $i=0; foreach($s in $steps){ $i++; Write-Host "  $i. $s" } }
$ok=(Get-Command dotnet -EA SilentlyContinue) -and (@(dotnet --list-runtimes) -match '^Microsoft\.NETCore\.App ([6-9]|\d\d)\.')
if(-not $ok){ $miss++; Say '.NET Runtime, a free program from Microsoft that runs the level builder.' 'Open https://dotnet.microsoft.com/download/dotnet/10.0/runtime in your browser.','Under "Run console apps", click Download x64.','Open the file you downloaded and click Install.','Restart your PC, then run this again.' }
if(-not $NoMods){
  if(-not (Test-Path -LiteralPath "$Game\winhttp.dll") -or -not (Test-Path -LiteralPath "$Game\Beat Saber_Data\Managed\IPA.Loader.dll")){ $miss++; Say 'BSIPA, the program that lets Beat Saber use mods.' 'Open https://github.com/Zagrios/bs-manager/releases/latest in your browser. Under Assets, click the file that starts with BSManager-Setup and ends in .exe. Open it to install BSManager.','In BSManager, choose your Beat Saber version on the left and open its Mods tab.','Tick BSIPA, SongCore and BeatSaberMarkupLanguage, then click "Install or update".','Start Beat Saber once, close it, and run this again.' }
  elseif(-not (Test-Path -LiteralPath "$Game\Plugins\SongCore.dll")){ $miss++; Say 'SongCore, the mod that loads custom levels and extra tabs.' 'Open BSManager and choose your Beat Saber version.','Open the Mods tab, tick SongCore and click "Install or update".','Run this again.' }
  elseif(-not (Test-Path -LiteralPath "$Game\Plugins\BSML.dll")){ $miss++; Say 'BeatSaberMarkupLanguage (BSML), the mod that draws the sliders.' 'Open BSManager and choose your Beat Saber version.','Open the Mods tab, tick BeatSaberMarkupLanguage and click "Install or update".','Run this again.' }
}
$v=if(Test-Path -LiteralPath "$Game\BeatSaberVersion.txt"){([IO.File]::ReadAllText("$Game\BeatSaberVersion.txt") -split '_')[0].Trim()}
if(-not $NoMods -and $v -and $v -ne '1.47.0'){ Write-Host "NOTE: your Beat Saber is version $v. This was made for 1.47.0 and may not work. Look for a newer version of Level Up." -ForegroundColor Yellow }
if($miss){ Write-Host ''; Write-Host 'Nothing was changed.' }
exit $miss
