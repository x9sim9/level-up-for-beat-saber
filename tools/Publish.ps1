<# Publishes this repo to GitHub. Off until the owner switches it on.
   -Check                      say what is still missing; sends nothing
   -Activate -Remote <url>     after approval: check, push, and from then on push every commit by itself
   -Push                       check and push (used by hooks\post-commit)
   -Off                        stop publishing new commits #>
param([switch]$Check,[switch]$Activate,[string]$Remote,[switch]$Push,[switch]$Off,[switch]$SkipTests)
$root=(Resolve-Path "$PSScriptRoot\..").Path; $env:TZ='UTC'; $script:bad=0; function T($n,$ok,$why){ if($ok){"PASS $n"}else{"FAIL $n$(if($why){": $why"})";$script:bad++} }
if($Off){ git -C $root config --local publish.on no; git -C $root config --local --unset core.hooksPath; 'Publishing is off.'; exit 0 }
if($Push -and (git -C $root config --local --get publish.on) -ne 'yes'){'Publishing is off: nothing sent.'; exit 1}
if($Activate -and -not $Remote){'Give the address of the GitHub repo with -Remote.'; exit 1}
# The release notes name the repo: its address is known from now on.
if($Activate -and $Remote -match 'github\.com[/:]([^/]+/[^/]+?)(\.git)?$'){ $name=$Matches[1]; foreach($f in 'publish\release-notes.md','publish\nexus-page.txt','tools\Check-Safety.ps1'){ $x=[IO.File]::ReadAllText("$root\$f"); [IO.File]::WriteAllText("$root\$f",$x.Replace('OWNER/REPO',$name)) }
  if(git -C $root status --porcelain -- publish tools){ $x=[IO.File]::ReadAllText("$root\CHANGELOG.md"); $i=$x.IndexOf("`n## "); [IO.File]::WriteAllText("$root\CHANGELOG.md",$x.Insert($i,"`n## $(Get-Date -Format yyyy-MM-dd) - Published at $name`n- **The release notes link to the GitHub repo.** Why: its address is known now.`n")); git -C $root commit -q -m "Name the GitHub repo in the release notes" -m "Why: the address is only known when the owner publishes." -- CHANGELOG.md publish/release-notes.md tools/Check-Safety.ps1 } }
T 'a licence is chosen' (Test-Path "$root\LICENSE") 'no LICENSE file'
foreach($f in 'README.md','CHANGELOG.md','SKILL.md','THIRD-PARTY-NOTICES.md','NOTICE','TRADEMARK.md','SECURITY.md'){ T "$f is there" (Test-Path "$root\$f") }
$sf=& powershell -NoProfile -ExecutionPolicy Bypass -File "$root\tools\Check-Safety.ps1"; T 'safety check is clean' ($LASTEXITCODE -eq 0) (@($sf -match 'FAIL') -join '; ')
T 'everything is committed' (-not (git -C $root status --porcelain))
# Nothing personal: names of this PC's user, their git identity, and home folders.
$who=@($env:USERNAME,$env:COMPUTERNAME,(git config --global --get user.name),(git config --global --get user.email))|Where-Object{$_ -and $_.Length -gt 3}|ForEach-Object{"\b$([regex]::Escape($_))\b"}
$hit=@(git -C $root grep -nIiE (@($who)+'[A-Z]:\\(home|users)\\' -join '|') -- . ':!tools/Publish.ps1'); T 'no personal names or folders in the files' (-not $hit) ($hit|Select-Object -First 3)
if($who){ $h=@(git -C $root log --all -p --no-textconv --format='%an %ae %cn %ce %B')|Where-Object{$_ -match ($who -join '|')}; T 'no personal names in the history' (-not $h) "$(@($h).Count) lines" }
# Also inside programs and pictures, in old versions of files, and in the time zone of commits (it gives the country away).
$inside=@(Get-ChildItem $root -Recurse -File -Include *.dll,*.exe,*.pdb,*.png,*.jpg|Where-Object{$_.FullName -notmatch '\\(\.git|obj|bin|dist)\\'}|Where-Object{ $b=[IO.File]::ReadAllBytes($_.FullName); $x=[Text.Encoding]::GetEncoding(28591).GetString($b)+[Text.Encoding]::Unicode.GetString($b); $rx=if($_.Name -in 'AssetsTools.NET.dll','NVorbis.dll'){@($who)}else{@($who)+'[A-Z]:\\(home|users|apps)\\'} <# those two hold their own makers' folders #>; $rx -and $x -match ($rx -join '|') }|ForEach-Object Name); T 'no personal names or folders inside programs and pictures' (-not $inside) ($inside -join ', ')
$old=@(git -C $root log --all -p --no-textconv --format=%B -- . ':!tools/Publish.ps1'|Where-Object{$_ -match '[A-Z]:\\+(home|users|apps)\\'}); T 'no folders of this PC in the history' (-not $old) "$($old.Count) lines"
$zone=@(git -C $root log --all --format='%ad %cd' --date=format:%z|Where-Object{$_ -ne '+0000 +0000'}); T 'no time zone in the history' (-not $zone) "$($zone.Count) commits"
$media=@(git -C $root log --all --name-only --format=|Where-Object{$_ -match '\.(egg|ogg|wav|mp3|polish|dat|bundle|zip)$'}|Sort-Object -Unique); T 'no songs or levels, now or in the history' (-not $media) ($media|Select-Object -First 3)
if(-not $SkipTests){ $t=& powershell -NoProfile -ExecutionPolicy Bypass -File "$root\tests\Test-Levels.ps1"; T 'all tests pass' ($LASTEXITCODE -eq 0) (@($t -match 'FAIL') -join '; ') }
if($script:bad){"NOT READY: $($script:bad) open. Nothing was sent."; exit 1}
if(-not($Activate -or $Push)){'READY. Nothing was sent.'; exit 0}
if($Activate){ if(git -C $root remote){git -C $root remote set-url origin $Remote}else{git -C $root remote add origin $Remote} }
git -C $root push -u origin HEAD:main; if($LASTEXITCODE){'PUSH FAILED: the commit is safe on this PC.'; exit 1}
if($Activate){ git -C $root config --local core.hooksPath hooks; git -C $root config --local publish.on yes; 'Published. Every new commit is now published by itself.' }else{'Published.'}
exit 0
