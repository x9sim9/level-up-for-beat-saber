<# A menu for custom levels: upgrade them now, put originals back, or switch automatic upgrades on or off.
   With -Do it runs one choice without the menu: list, new, all, one, undo, undo-all, auto-on, auto-off (-Level <key or name> for one and undo). #>
param([string]$Game,[string]$Do,[string]$Level)
$ErrorActionPreference='Stop'; [Console]::OutputEncoding=[Text.Encoding]::UTF8
try{ $env:BS_GAME=$Game=& "$PSScriptRoot\Find-Game.ps1" $Game }catch{ "STOPPED: $($_.Exception.Message)"; exit 1 }
& "$PSScriptRoot\Test-Needs.ps1" -Game $Game; if($LASTEXITCODE){exit 1}
$packed=Test-Path "$PSScriptRoot\levelkit.dll"; if($packed){$kit="$PSScriptRoot\levelkit.dll";$ref="$PSScriptRoot\ref"}else{$kit="$PSScriptRoot\levelkit\bin\levelkit.dll";$ref="$PSScriptRoot\..\ref"; if(-not(Test-Path $kit)){$null=dotnet build "$PSScriptRoot\levelkit" -c Release -o "$PSScriptRoot\levelkit\bin" -v q}}
$home1="$Game\UserData\LevelUp"; $set="$home1\settings.json"; $env:DOTNET_gcServer='1'; (Get-Process -Id $PID).PriorityClass='BelowNormal'; $jobs=[math]::Max(1,[int]([Environment]::ProcessorCount/4))
function Kit([string[]]$a){ dotnet $kit custom -style "$ref\official-style.json" @a|Out-Host; $script:code=$LASTEXITCODE }
function Auto{ -not (Test-Path -LiteralPath $set) -or ([IO.File]::ReadAllText($set)|ConvertFrom-Json).upgradeNewLevels -ne $false }
function Set-Auto($on){ New-Item -ItemType Directory -Force $home1|Out-Null; [IO.File]::WriteAllText($set,"{ `"upgradeNewLevels`": $(if($on){'true'}else{'false'}) }`r`n"); "Automatic upgrades are now $(if($on){'ON'}else{'OFF'})."|Out-Host }
function Go($what,$l){ $script:code=0; switch($what){ 'list'{Kit '-list'} 'new'{Kit '-new','-jobs',"$jobs"} 'all'{Kit '-all','-jobs',"$jobs"} 'one'{Kit '-level',$l} 'undo'{Kit '-undo','-level',$l} 'undo-all'{Kit '-undo','-all'} 'auto-on'{Set-Auto $true} 'auto-off'{Set-Auto $false} default{"Unknown choice: $what"|Out-Host;$script:code=1} } }
if($Do){ if($Do -in 'one','undo' -and -not $Level){'Give -Level too.';exit 1}; Go $Do $Level; exit $script:code }
while($true){ ''; 'CUSTOM LEVELS'; ''; '  1  Upgrade new levels now'; '  2  Upgrade one level'; '  3  Upgrade all levels again (after a mod update)'; '  4  Put one original back'; '  5  Put all originals back'; '  6  Show my levels'; "  7  Turn automatic upgrades $(if(Auto){'OFF (now ON)'}else{'ON (now OFF)'})"; '  0  Close'; ''
  $c=Read-Host 'Type a number and press Enter'; ''
  switch($c){ '1'{Go 'new'} '2'{$l=Read-Host 'Part of the song name'; if($l){Go 'one' $l}} '3'{Go 'all'} '4'{$l=Read-Host 'Part of the song name'; if($l){Go 'undo' $l}} '5'{if((Read-Host 'Put ALL originals back? Type yes') -eq 'yes'){Go 'undo-all'}} '6'{Go 'list'} '7'{Set-Auto (-not (Auto))} '0'{exit 0} default{'Please type a number from 0 to 7.'} } }
