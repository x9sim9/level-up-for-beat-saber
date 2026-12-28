<# Publishing to GitHub. Off until the owner switches it on.
   -Check                              what is still open; sends nothing
   -Activate -Repo <account>/<repo>    after the owner's yes: check, make the public repo when there is none, push, and from then on push every commit
   -Hold <why> | off                   no new release for now, such as while Nexus looks at the last file. Release.ps1 sets and lifts this by itself
   -AutoRelease on|off                 with the owner's yes: Save.ps1 -Release makes a release without asking each time
   -Protect                            with the owner's yes: lock releases, scan the code, warn about old libraries, take private reports
   -Off                                stop pushing commits, and releases without asking #>
param([switch]$Check,[switch]$Activate,[string]$Repo,[switch]$Off,[switch]$Protect,[string]$Hold,[string]$Remote,[ValidateSet('on','off','')][string]$AutoRelease='')
$root=(Resolve-Path "$PSScriptRoot\..").Path; $ps='-NoProfile','-ExecutionPolicy','Bypass','-File'; $env:TZ='UTC'
# Windows PowerShell drops the quotes inside an argument for another program. This keeps them.
function Quoted($s){ "$s" -replace '(\\*)"','$1$1\"' }
# Installed a moment ago, GitHub CLI is not in the PATH of a program that was already open.
if(-not(Get-Command gh -EA SilentlyContinue)){ $env:PATH=(@($env:PATH)+@('Machine','User'|ForEach-Object{[Environment]::GetEnvironmentVariable('Path',$_)})|Where-Object{$_}) -join ';' }
if($Off){ git -C $root config --local publish.on no; git -C $root config --local publish.auto no; 'Publishing is off.'; exit 0 }
if($Hold){ if($Hold -eq 'off'){ $null=git -C $root config --local --unset publish.hold; 'Releases can go out again.' }else{ git -C $root config --local publish.hold $Hold; "No release for now: $Hold" }; exit 0 }
if($AutoRelease){ if($AutoRelease -eq 'on' -and (git -C $root config --local --get publish.on) -ne 'yes'){'NOT SET: publish the project first, with -Activate.';exit 1}
  git -C $root config --local publish.auto $(if($AutoRelease -eq 'on'){'yes'}else{'no'}); if($AutoRelease -eq 'on'){'From now on "tools\Save.ps1 -Release" sends a finished update to GitHub and Nexus without asking.'}else{'Each release needs a yes again.'}; exit 0 }
if($Protect){ $r=([IO.File]::ReadAllText("$root\publish\mod.json")|ConvertFrom-Json).repo; if((git -C $root config --local --get publish.on) -ne 'yes'){'NOT SET: publish the project first, with -Activate.';exit 1}; $bad=0
  foreach($x in @('A release cannot be changed any more','PUT','immutable-releases'),@('Problems can be reported in private','PUT','private-vulnerability-reporting'),@('Warnings about libraries with known faults','PUT','vulnerability-alerts'),@('GitHub scans the code for weak spots','PATCH','code-scanning/default-setup','-f','state=configured')){ $more=@($x|Select-Object -Skip 3); $null=gh api -X $x[1] "repos/$r/$($x[2])" @more 2>$null; if($LASTEXITCODE){$bad++;"NOT SET: $($x[0])"}else{"ON: $($x[0])"} }
  exit $(if($bad){1}else{0}) }
if(git -C $root status --porcelain){'NOT READY: something is not committed. Nothing was sent.';exit 1}
if($Activate){ if($Repo -notmatch '^[A-Za-z0-9-]+/[A-Za-z0-9._-]+$'){'Give the repo as -Repo <account>/<repo>. Nothing was sent.';exit 1}
  if("$(git -C $root config --local user.email)" -notmatch '@users\.noreply\.github\.com$'){'Run tools\Set-Identity.ps1 -User <account> first. Nothing was sent.';exit 1}
  # The address is known from now on.
  $n=0; foreach($f in git -C $root ls-files|Where-Object{$_ -match '\.(md|txt|json)$'}){ $x=[IO.File]::ReadAllText("$root\$f"); if($x.Contains('OWNER/REPO')){ [IO.File]::WriteAllText("$root\$f",$x.Replace('OWNER/REPO',$Repo)); $n++ } }
  if($n){ $c="$root\CHANGELOG.md"; $x=[IO.File]::ReadAllText($c); $nl=if($x.Contains("`r`n")){"`r`n"}else{"`n"}; $line="- The texts link to the GitHub repo. Why: its address is known now."; $u=[regex]::Match($x,'(?ms)^## \[Unreleased\].*?(?=^## |\z)').Value
    $new=if($u -match '(?m)^### Changed'){$u -replace '(?m)^### Changed\s*$',"### Changed$nl$line"}else{$u.TrimEnd()+"$nl$nl### Changed$nl$line$nl$nl"}; [IO.File]::WriteAllText($c,$x.Replace($u,$new))
    & powershell @ps "$root\tools\Save.ps1" -What 'Link the texts to the GitHub repo' -Why 'The address is only known when the owner publishes.'; if($LASTEXITCODE){'Nothing was sent.';exit 1} } }
$a=@('-History'); if($Activate -or (git -C $root config --local --get publish.on) -eq 'yes'){$a+='-Publish'}
$o=@(& powershell @ps "$root\tools\Check-Repo.ps1" @a); $code=$LASTEXITCODE; $o -notmatch '^PASS'; if($code){'NOT READY. Nothing was sent.';exit 1}
& powershell @ps "$root\tools\Pack.ps1" -TestOnly; if($LASTEXITCODE){'NOT READY. Nothing was sent.';exit 1}
if(-not $Activate){'READY. Nothing was sent.'; if($a -notcontains '-Publish'){'Still the owner''s:'; if("$(git -C $root config --local user.email)" -notmatch 'noreply'){'  the name of the GitHub account, for tools\Set-Identity.ps1. Until then the commits carry a placeholder'}; '  a yes to publish'}; exit 0}
$hub=-not $Remote -or $env:MOD_GH_STAND_IN
if($hub){ if(-not(Get-Command gh -EA SilentlyContinue)){'GitHub CLI is missing. Get it at https://cli.github.com, then run "gh auth login" in a terminal. Nothing was sent.';exit 1}
  $null=gh repo view $Repo 2>$null; if($LASTEXITCODE){ gh repo create $Repo --public --description (Quoted ([IO.File]::ReadAllText("$root\publish\mod.json")|ConvertFrom-Json).summary); if($LASTEXITCODE){"GitHub did not make $Repo. Is GitHub CLI signed in to that account? Nothing was sent.";exit 1}; "MADE the public repo $Repo" } }
$url=if($Remote){$Remote}else{"https://github.com/$Repo.git"}; if(git -C $root remote){git -C $root remote set-url origin $url}else{git -C $root remote add origin $url}
# Git loses GitHub CLI's sign-in when it sends a big upload in pieces, so it is sent whole.
git -C $root config --local http.postBuffer 50000000
$env:MOD_ACTIVATE='1'; git -C $root push -q -u origin HEAD:main; $code=$LASTEXITCODE; $env:MOD_ACTIVATE=''; if($code){'PUSH FAILED. Everything is safe on this PC.';exit 1}
if($hub){ $null=gh api -X PUT "repos/$Repo/environments/nexus" 2>$null } # the place for the Nexus key
git -C $root config --local publish.branch "$(git -C $root symbolic-ref -q --short HEAD)"; git -C $root config --local publish.on yes; "PUBLISHED at https://github.com/$Repo. Each new commit is now pushed by itself. A release still needs tools\Release.ps1."; exit 0
