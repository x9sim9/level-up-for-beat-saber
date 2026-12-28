# Called by the hooks of git. Looks at exactly what is being committed, not at what else lies in the folder.
param([switch]$Commit,[string]$Message,[switch]$Push,[switch]$Renewed)
$root=(git rev-parse --show-toplevel) -replace '/','\'; $ps='-NoProfile','-ExecutionPolicy','Bypass','-File'; $bad=0
function Run($file,$more){ $o=@(& powershell @ps $file @more); $script:code=$LASTEXITCODE; $o -notmatch '^PASS|^CLEAN$' }
if($Message){ $m=@([IO.File]::ReadAllLines((Join-Path (Get-Location) $Message))|Where-Object{$_ -notmatch '^#'}); if($m[0] -match '^(Merge|Revert) '){exit 0}
  if(-not $m[0] -or $m[0].Length -gt 72 -or $m[0].Length -lt 10){'REFUSED: the first line says what changed, in 10 to 72 characters.';$bad++}
  if($m.Count -gt 1 -and $m[1].Trim()){'REFUSED: leave the second line empty.';$bad++}
  if(($m -join ' ') -notmatch 'Why: .{15,}'){'REFUSED: add a line "Why: ..." with the reason or the decision.';$bad++}
  if($bad){'Use: tools\Save.ps1 -What "..." -Why "..."';exit 1}
  # The history says when the shared tools moved to a newer version of the skill.
  if(@(git -C $root diff --cached --name-only) -contains 'publish/skill.json'){ $v=([IO.File]::ReadAllText("$root\publish\skill.json")|ConvertFrom-Json).version; $file=Join-Path (Get-Location) $Message; $t=[IO.File]::ReadAllText($file); if($t -notmatch 'publish-mod \d'){ $t=([regex]'(?s)(\n\nCo-Authored-By:.*)?$').Replace($t.TrimEnd(),"`n`nThe shared tools are those of publish-mod $v.`$1",1); [IO.File]::WriteAllText($file,$t+"`n",(New-Object Text.UTF8Encoding($false))) } }
  exit 0 }
if($Commit){
  # First the newest shared tools from the skill, then the checks: the new ones.
  if(-not $Renewed){ if("$env:GIT_INDEX_FILE" -match 'next-index'){'NOTE only some files are being committed, so the shared tools are not renewed this time.'}
    else{ & powershell @ps "$root\tools\Renew.ps1" -Stage; if($LASTEXITCODE -eq 10){ & powershell @ps "$root\tools\Hook.ps1" -Commit -Renewed; exit $LASTEXITCODE }elseif($LASTEXITCODE){'COMMIT REFUSED. Nothing was changed.';exit 1} } }
  $id=@((git -C $root var GIT_AUTHOR_IDENT),(git -C $root var GIT_COMMITTER_IDENT)) # what the commit will really show, wherever it is set
  if($id -notmatch '\+0000$'){'REFUSED: the commit would show your time zone. Commit with tools\Save.ps1, or set TZ=UTC first.';$bad++}
  if($id -notmatch '@users\.noreply\.github\.com> |@localhost> '){'REFUSED: the commit would show an address that is not a GitHub noreply one. Run tools\Set-Identity.ps1 -User <account>.';$bad++}
  $shared=@('publish/skill.json')+@(if(Test-Path "$root\publish\skill.json"){([IO.File]::ReadAllText("$root\publish\skill.json")|ConvertFrom-Json).files.PSObject.Properties.Name -replace '\\','/'})
  $st=@(git -C $root diff --cached --name-only)
  # The address of the Nexus page is news for the release step, not for players.
  $link="$st" -eq 'publish/mod.json' -and -not @(git -C $root diff --cached -U0 -- publish/mod.json|Where-Object{$_ -match '^[+-](?![+-]{2} )' -and $_ -notmatch '"nexusPage"'})
  if($st -and -not $link -and 'CHANGELOG.md' -notin $st -and @($st|Where-Object{$_ -match '^(mod|src|tools|docs|publish)/|^README' -and $_ -notin $shared})){'REFUSED: add an entry to CHANGELOG.md, with its why.';$bad++}
  # git tells its hooks which index to use; the copy below needs it, the checks must not see it.
  $w=Join-Path ([IO.Path]::GetTempPath()) "mod-commit-$PID"; New-Item -ItemType Directory -Force $w|Out-Null
  try{ git -C $root checkout-index -a -f --prefix="$($w -replace '\\','/')/"; foreach($n in 'GIT_INDEX_FILE','GIT_DIR','GIT_WORK_TREE','GIT_PREFIX'){Remove-Item "Env:$n" -EA SilentlyContinue}
    Run "$w\tools\Check-Repo.ps1" @('-Root',$w,'-Git',$root); if($code){$bad++}else{ Run "$w\tools\Pack.ps1" @('-TestOnly','-Git',$root); if($code){$bad++} }
  }finally{ if($w -like '*mod-commit-*'){Remove-Item -LiteralPath $w -Recurse -Force -EA SilentlyContinue} }
  if($bad){"COMMIT REFUSED. Fix the lines above and commit again.$(if($Renewed){' The shared tools were renewed just now, so some rules can be new.'})";exit 1}; exit 0 }
if($Push){
  if((git -C $root config --local --get publish.on) -ne 'yes' -and $env:MOD_ACTIVATE -ne '1'){'PUSH REFUSED: publishing is off. The owner switches it on with tools\Publish.ps1 -Activate.';exit 1}
  foreach($n in 'GIT_DIR','GIT_WORK_TREE','GIT_PREFIX'){Remove-Item "Env:$n" -EA SilentlyContinue}
  Run "$root\tools\Check-Repo.ps1" @('-History','-Publish'); if($code){'PUSH REFUSED. The commits are safe on this PC.';exit 1}; exit 0 }
