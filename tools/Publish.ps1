<# Publishes this repo to GitHub. Off until the owner switches it on.
   -Check                      say what is still missing; sends nothing
   -Activate -Remote <url>     after approval: check, push, and from then on push every commit by itself
   -Push                       check and push (used by hooks\post-commit)
   -Off                        stop publishing new commits #>
param([switch]$Check,[switch]$Activate,[string]$Remote,[switch]$Push,[switch]$Off,[switch]$SkipTests)
$root=(Resolve-Path "$PSScriptRoot\..").Path; $script:bad=0; function T($n,$ok,$why){ if($ok){"PASS $n"}else{"FAIL $n$(if($why){": $why"})";$script:bad++} }
if($Off){ git -C $root config --local publish.on no; git -C $root config --local --unset core.hooksPath; 'Publishing is off.'; exit 0 }
if($Push -and (git -C $root config --local --get publish.on) -ne 'yes'){'Publishing is off: nothing sent.'; exit 1}
if($Activate -and -not $Remote){'Give the address of the GitHub repo with -Remote.'; exit 1}
T 'a licence is chosen' (Test-Path "$root\LICENSE") 'no LICENSE file'
foreach($f in 'README.md','CHANGELOG.md','SKILL.md','THIRD-PARTY-NOTICES.md','NOTICE','TRADEMARK.md','SECURITY.md','levels\official-steps.zip'){ T "$f is there" (Test-Path "$root\$f") }
$sf=& powershell -NoProfile -ExecutionPolicy Bypass -File "$root\tools\Check-Safety.ps1"; T 'safety check is clean' ($LASTEXITCODE -eq 0) (@($sf -match 'FAIL') -join '; ')
T 'everything is committed' (-not (git -C $root status --porcelain))
# Nothing personal: names of this PC's user, their git identity, and home folders.
$who=@($env:USERNAME,$env:COMPUTERNAME,(git config --global --get user.name),(git config --global --get user.email))|Where-Object{$_ -and $_.Length -gt 3}|ForEach-Object{"\b$([regex]::Escape($_))\b"}
$hit=@(git -C $root grep -nIiE (@($who)+'[A-Z]:\\(home|users)\\' -join '|') -- . ':!tools/Publish.ps1'); T 'no personal names or folders in the files' (-not $hit) ($hit|Select-Object -First 3)
if($who){ $h=@(git -C $root log --all -p --no-textconv --format='%an %ae %cn %ce %B')|Where-Object{$_ -match ($who -join '|')}; T 'no personal names in the history' (-not $h) "$(@($h).Count) lines" }
$media=@(git -C $root log --all --name-only --format=|Where-Object{$_ -match '\.(egg|ogg|wav|mp3|polish|dat)$'}|Sort-Object -Unique); T 'no songs or community levels, now or in the history' (-not $media) ($media|Select-Object -First 3)
if(-not $SkipTests){ $t=& powershell -NoProfile -ExecutionPolicy Bypass -File "$root\tests\Test-Levels.ps1"; T 'all tests pass' ($LASTEXITCODE -eq 0) (@($t -match 'FAIL') -join '; ') }
if($script:bad){"NOT READY: $($script:bad) open. Nothing was sent."; exit 1}
if(-not($Activate -or $Push)){'READY. Nothing was sent.'; exit 0}
if($Activate){ if(git -C $root remote){git -C $root remote set-url origin $Remote}else{git -C $root remote add origin $Remote} }
git -C $root push -u origin HEAD:main; if($LASTEXITCODE){'PUSH FAILED: the commit is safe on this PC.'; exit 1}
if($Activate){ git -C $root config --local core.hooksPath hooks; git -C $root config --local publish.on yes; 'Published. Every new commit is now published by itself.' }else{'Published.'}
exit 0
