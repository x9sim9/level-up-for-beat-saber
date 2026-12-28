# Puts both packages together in -Out, one folder for each, as somebody unpacks them. Used by Pack.ps1.
#   Level-Up-mod     the mod and the level builder, built here against the installed game
#   Level-Up-skill   the Claude skill: the files of this repo
# Neither holds a level: those are built on the player's PC from their own game.
param([Parameter(Mandatory)][string]$Out)
$ErrorActionPreference='Stop'; $root=(Resolve-Path "$PSScriptRoot\..").Path; $env:BS_GAME=$game=& "$PSScriptRoot\Find-Game.ps1"; $mod="$Out\Level-Up-mod"; $t=Join-Path $env:TEMP "lu-build-$PID"
# The copy of the files comes first: building makes folders that do not belong in it.
$to="$Out\Level-Up-skill\beat-saber-level"
$files=if(Test-Path "$root\.git"){git -C $root -c core.quotepath=off ls-files}else{Get-ChildItem -LiteralPath $root -Recurse -File -Force|ForEach-Object{$_.FullName.Substring($root.Length+1)}|Where-Object{$_ -notmatch '(^|\\)(bin|obj|dist)\\'}}
foreach($f in $files){ $d="$to\$($f -replace '/','\')"; New-Item -ItemType Directory -Force (Split-Path $d)|Out-Null; Copy-Item -LiteralPath "$root\$f" $d }
try{ New-Item -ItemType Directory -Force "$mod\Plugins","$t\mod"|Out-Null
  & powershell -NoProfile -ExecutionPolicy Bypass -File "$root\tools\mod\build.ps1" -Out "$t\mod" -Game $game; if($LASTEXITCODE){throw 'The mod did not build'}
  # Also in its usual place: the tests start it there.
  $b=dotnet build "$root\tools\levelkit" -c Release -o "$root\tools\levelkit\bin" -v q; if($LASTEXITCODE){$b;throw 'The level tool did not build'}
  Copy-Item "$t\mod\LevelUp.dll" "$mod\Plugins"; & "$root\tools\Copy-Builder.ps1" -Kit "$root\tools\levelkit\bin" -To "$mod\UserData\LevelUp"
}finally{ if($t -like '*lu-build-*'){Remove-Item -LiteralPath $t -Recurse -Force -EA SilentlyContinue} }
