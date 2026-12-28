<# Checks that this project is fit to publish. Reads only, connects to nothing. PASS, WARN or FAIL lines; exit 1 on a FAIL.
   Check-Repo.ps1                    the files here
   Check-Repo.ps1 -History           also every commit
   Check-Repo.ps1 -Publish           also what the first push needs (account, address of the repo)
   Check-Repo.ps1 -Folder <folder>   only: is anything private, secret or hidden in this folder? (used on packed files) #>
param([string]$Root="$PSScriptRoot\..",[string]$Git,[switch]$History,[switch]$Publish,[string]$Folder)
$Root=(Resolve-Path -LiteralPath $Root).Path; if($Root -match '[\[\]]'){'FAIL the folder of the project has [ or ] in its path. PowerShell reads those as a pattern and can take another folder. Rename it.';exit 1}; if(-not $Git){$Git=$Root}; $script:bad=0
function Some($hit){ $h=@($hit); $h|Select-Object -First 6|ForEach-Object{"     $_"}; if($h.Count -gt 6){"     and $($h.Count-6) more"} }
function T($n,$hit){ if($hit){"FAIL $n";Some $hit;$script:bad++}else{"PASS $n"} }
function W($n,$hit){ if($hit){"WARN $n";Some $hit} }
# Git answers in UTF-8. Read any other way, a name or word with an accent is not recognised.
function Git8{ $was=[Console]::OutputEncoding; try{ try{[Console]::OutputEncoding=New-Object Text.UTF8Encoding($false)}catch{}; git @args }finally{ try{[Console]::OutputEncoding=$was}catch{} } }
function Read1($f){ [IO.File]::ReadAllText("$Root\$f") }
$isGit=Test-Path "$Git\.git"; $cfgFile="$Root\publish\mod.json"; $mod=$null
try{ $mod=[IO.File]::ReadAllText($cfgFile)|ConvertFrom-Json }catch{ if(-not $Folder){ "FAIL publish\mod.json cannot be read: $($_.Exception.Message)"; exit 1 } }

$known=@{}; $knownHash=@($mod.programs|Where-Object{$_}|ForEach-Object{"$($_.sha256)".ToLower()}); if($mod){ foreach($p in $mod.programs){ $known["$($p.file)" -replace '/','\']="$($p.sha256)".ToLower() } }
# ---- what must not get out: found by place only, never printed
$owner=if($mod -and $mod.repo -ne 'OWNER/REPO'){"$($mod.repo)".Split('/')[0]}else{''}
$words=@(); if(-not $env:CI){   # One at a time: in a list, a git call without an answer makes PowerShell drop everything after it.
  $words+=@("$env:USERNAME"); $words+=@("$env:COMPUTERNAME"); $words+=@("$(git config --global --get user.name)"); $words+=@("$(git config --global --get user.email)"); $words+=@("$((Get-LocalUser $env:USERNAME -EA SilentlyContinue).FullName)")
  $at=''; if($isGit){ foreach($x in git -C $Git config --get-all publish.private){$words+=@("$x")}; $at=git -C $Git config --local --get publish.skill }
  # The owner's list for all mods, kept with the skill on this PC only.
  if(-not $at){$at=Join-Path ([Environment]::GetFolderPath('UserProfile')) '.claude\skills\publish-mod'}; $noList=-not(Test-Path "$at\private.local.txt"); if(-not $noList){ foreach($x in [IO.File]::ReadAllLines("$at\private.local.txt")){ if($x -notmatch '^#'){$words+=@($x.Trim())} } } }
$words=@($words|Where-Object{$_ -and $_.Length -gt 2 -and $_ -ne $owner}|Select-Object -Unique|ForEach-Object{"(?<![A-Za-z0-9])$([regex]::Escape($_))(?![A-Za-z0-9])"})
$rxPrivate=(@($words)+'[A-Za-z]:(\\+|/)(Users|home)(\\+|/)(?!<|\[|Public\b|YourName\b|NAME\b)[A-Za-z0-9]'+'(?<![\w.])/(c/Users|Users|home)/(?!<|runner)[a-z0-9]'+'\b192\.168\.\d+\.\d+\b') -join '|'
$rxMail='[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}'; $okMail='@users\.noreply\.github\.com$|^noreply@anthropic\.com$|@example\.(com|org)$|^git@github\.com$'
$rxSecret='gh[pousr]_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{30,}|-----BEGIN [A-Z ]*PRIVATE KEY-----|AKIA[0-9A-Z]{16}|sk-[A-Za-z0-9_-]{30,}|(?i)(api[_-]?key|token|password|secret)["'']?\s*[:=]\s*["''][A-Za-z0-9+/=_-]{16,}["'']'
$rxHidden='[\u00AD\u034F\u061C\u115F\u1160\u17B4\u17B5\u180E\u200B-\u200F\u202A-\u202E\u2060-\u206F\u3164\uFFA0\uFFF9-\uFFFB]|\uDB40|[\x00-\x08\x0B\x0E-\x1F]'
$textExt='.md','.txt','.json','.ps1','.psm1','.cs','.py','.lua','.ini','.cfg','.xml','.toml','.yml','.yaml','.csproj','.cmd','.bat','.sh','.js','.ts','.cpp','.h','.gitignore','.gitattributes',''
$latin=[Text.Encoding]::GetEncoding(28591)
function Scan($base,$files){ # returns name -> places
  $r=@{private=@();mail=@();secret=@();hidden=@();picture=@()}
  foreach($f in $files){ $p=Join-Path $base $f; $e=[IO.Path]::GetExtension($f).ToLower(); if($f -match $rxPrivate){$r.private+="$f (in the name)"}
    $b=$null; $asText=$e -in $textExt; if(-not $asText -and $e -notin '.dll','.exe','.asi','.png','.jpg','.jpeg','.gif','.webp'){ $b=[IO.File]::ReadAllBytes($p); $asText=-not($latin.GetString($b) -match '[\x00-\x08\x0E-\x1A]') } # whatever its ending: without such bytes it is a text
    if($asText){ $i=0; foreach($l in [IO.File]::ReadAllLines($p)){ $i++
        if($l -match $rxPrivate){$r.private+="${f}:$i"}; if($l -cmatch $rxSecret){$r.secret+="${f}:$i"}; if($l -match $rxHidden){$r.hidden+="${f}:$i"}
        foreach($m in [regex]::Matches($l,$rxMail)){ if($m.Value -notmatch $okMail){$r.mail+="${f}:$i"} } } }
    else{ if($null -eq $b){$b=[IO.File]::ReadAllBytes($p)}; $a=$latin.GetString($b); $u=[Text.Encoding]::Unicode.GetString($b)+$(if($b.Length -gt 1){[Text.Encoding]::Unicode.GetString($b,1,$b.Length-1)})
      # A listed library, known by its hash wherever it lies, holds the folders of its own maker: there only this owner's words count.
      $rx=if($knownHash -and $e -in '.dll','.exe','.asi' -and (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.ToLower() -in $knownHash){$(if($words){$words -join '|'}else{'(?!)'})}else{$rxPrivate}
      if($a -match $rx -or $u -match $rx){$r.private+="$f (inside the file)"}
      if($e -in '.jpg','.jpeg' -and $a.Substring(0,[Math]::Min(65536,$a.Length)) -match 'Exif\x00|http://ns\.adobe|Photoshop'){$r.picture+=$f}
      if($e -eq '.png' -and $a -cmatch 'eXIf|iTXt|tEXt|zTXt'){$r.picture+=$f} } }
  $r }
function Say($r){ T 'nothing private: names, folders or addresses of this PC' $r.private; T 'no e-mail address' $r.mail; T 'no keys or passwords' $r.secret; T 'no invisible characters' $r.hidden; T 'no hidden data in pictures (add them with tools\Add-Picture.ps1)' $r.picture }
if($Folder){ $Folder=(Resolve-Path -LiteralPath $Folder).Path; Say (Scan $Folder @(Get-ChildItem -LiteralPath $Folder -Recurse -File -Force|ForEach-Object{$_.FullName.Substring($Folder.Length+1)})); if($script:bad){exit 1}else{exit 0} }

# ---- files
$all=@(if(Test-Path "$Root\.git"){ Git8 -C $Root -c core.quotepath=off ls-files -c -o --exclude-standard }else{ Get-ChildItem -LiteralPath $Root -Recurse -File -Force|ForEach-Object{$_.FullName.Substring($Root.Length+1)} })|ForEach-Object{$_ -replace '/','\'}|Where-Object{Test-Path -LiteralPath "$Root\$_"}
$need='README.md','CHANGELOG.md','LICENSE','SECURITY.md','THIRD-PARTY-NOTICES.md','docs\help.md','docs\development.md','publish\mod.json','publish\skill.json','publish\nexus-page.txt','publish\mod-readme.txt','publish\release-notes.md','tests\Test-Mod.ps1','tools\Build.ps1','hooks\pre-commit','hooks\commit-msg','hooks\pre-push','.github\workflows\check.yml','.github\workflows\release.yml'
T 'every file of a complete project is there' @($need|Where-Object{$_ -notin $all})
Say (Scan $Root $all)
$self='tools\Check-Repo.ps1','tools\Hook.ps1'; $texts=@($all|Where-Object{[IO.Path]::GetExtension($_).ToLower() -in $textExt -and $_ -notin $self})
T 'nothing is left to write' @(foreach($f in $texts){ $i=0; foreach($l in [IO.File]::ReadAllLines("$Root\$f")){ $i++; if($l -match '\[\[WRITE|\{\{[A-Z]+\}\}|\bTODO\b|\bTBD\b|lorem ipsum'){"${f}:$i"} } })
T 'program files are listed in mod.json, with their hash' @($all|Where-Object{[IO.Path]::GetExtension($_) -in '.dll','.exe','.msi','.com','.scr','.jar','.asi','.so'}|Where-Object{$known[$_] -ne (Get-FileHash -LiteralPath "$Root\$_" -Algorithm SHA256).Hash.ToLower()})
$never="$($mod.neverPublish)"; if($never){ try{ $null='' -match $never }catch{ 'FAIL neverPublish in mod.json is not a valid pattern'; exit 1 } }
T 'nothing that may never be published' @($all|Where-Object{$never -and $_ -match $never})
T 'no packed files' @($all|Where-Object{$_ -match '\.(zip|7z|rar)$'})

# ---- texts
$readme=if('README.md' -in $all){Read1 'README.md'}else{''}; $nexus=if('publish\nexus-page.txt' -in $all){Read1 'publish\nexus-page.txt'}else{''}; $inzip=if('publish\mod-readme.txt' -in $all){Read1 'publish\mod-readme.txt'}else{''}; $help=if('docs\help.md' -in $all){Read1 'docs\help.md'}else{''}
function Heads($t){ @([regex]::Matches(($t -replace '(?s)```.*?```',''),'(?m)^#{1,6}\s+(.+?)\s*$')|ForEach-Object{$_.Groups[1].Value}) }
function Slug($h){ (($h -replace '\[([^\]]*)\]\([^)]*\)','$1' -replace '[`*]','').ToLower() -replace '[^\p{L}\p{N} _-]','').Trim() -replace ' ','-' }
$h=Heads $readme
T 'README has the parts a player needs' @(foreach($x in 'What you need','Install','Check that it works','Update or remove','Questions'){ if(-not($h|Where-Object{$_ -like "$x*" -or ($x -eq 'Install' -and $_ -like '*install*')})){"no section: $x"} })
$first=($readme -replace '\r','' -split '\n## ')[0] -replace '(?m)^#.*$',''; T 'README opens with why a player wants it' $(if($first.Trim().Length -lt 40){'write it between the title and the first section'})
$step=[regex]::Match($readme,'(?ms)^## Install step by step\s*$(.*?)(?=^## |\z)').Groups[1].Value; T 'README has numbered install steps' $(if([regex]::Matches($step,'(?m)^\d+\. ').Count -lt 3){'section "Install step by step" with at least three'})
T 'every requirement has a name, a link and a reason' @(foreach($q in $mod.requirements){ if(-not($q.name -and $q.why -and "$($q.url)" -match '^https://')){"$($q.name)"} })
T 'every requirement is in the README, the Nexus page and the text in the zip' @(foreach($q in $mod.requirements){ foreach($t in @('README.md',($readme+$help)),@('publish\nexus-page.txt',$nexus)){ if($t[1].IndexOf("$($q.name)",[StringComparison]::OrdinalIgnoreCase) -lt 0 -or -not $t[1].Contains("$($q.url)")){"$($q.name): name or link missing in $($t[0])"} }; if($inzip.IndexOf("$($q.name)",[StringComparison]::OrdinalIgnoreCase) -lt 0){"$($q.name): missing in publish\mod-readme.txt"} })
T 'what it needs is stated' $(if(-not @($mod.requirements).Count -and -not $mod.noRequirements){'fill requirements or noRequirements in mod.json'})
T 'the tested game version is in the README and on the Nexus page' @(if(-not $readme.Contains("$($mod.gameVersion)")){'README.md'}; if(-not $nexus.Contains("$($mod.gameVersion)")){'publish\nexus-page.txt'})
$links=@(); foreach($f in $all|Where-Object{$_ -like '*.md'}){ $dir=Split-Path "$Root\$f"; $t=(Read1 $f) -replace '(?s)```.*?```','' -replace '`[^`\r\n]*`',''
  foreach($m in [regex]::Matches($t,'\]\(([^)\s]+)\)')){ $u=$m.Groups[1].Value; if($u -match '^(https?:|mailto:)' -or $u -match '^(\.\./)+(releases|issues|security|discussions)\b'){continue}
    $a=$u.Split('#'); $target=if($a[0]){Join-Path $dir ($a[0] -replace '/','\')}else{"$Root\$f"}
    if(-not(Test-Path -LiteralPath $target)){$links+="${f}: $u"}elseif($a.Count -gt 1 -and $a[1] -and (@(Heads ([IO.File]::ReadAllText($target))|ForEach-Object{Slug $_}) -notcontains $a[1])){$links+="${f}: $u (no such heading)"} }
  foreach($m in [regex]::Matches($t,'!\[\s*\]\(')){$links+="${f}: a picture without words for what it shows"} }
T 'links and pictures inside the project work' $links
T 'no link over plain http' @(foreach($f in $texts|Where-Object{$_ -match '\.(md|txt)$'}){ if((Read1 $f) -match 'http://(?!www\.apache\.org|localhost)'){$f} })

# ---- pictures: each one was looked at and cleaned (tools\Add-Picture.ps1 writes the list)
$pics=@($all|Where-Object{$_ -match '^docs\\images\\.*\.(png|jpe?g|gif|webp)$'}); $list=@{}; if(Test-Path "$Root\docs\images\pictures.txt"){ foreach($l in [IO.File]::ReadAllLines("$Root\docs\images\pictures.txt")){ $c=$l -split '\s*\|\s*'; if($c.Count -ge 3){$list[$c[1]]=$c[0]} } }
T 'every picture was added with Add-Picture and has not changed since' @($pics|Where-Object{$list[(Split-Path $_ -Leaf)] -ne (Get-FileHash -LiteralPath "$Root\$_" -Algorithm SHA256).Hash.ToLower()})
$banner="$Root\docs\images\banner.png"; T 'there is a banner of 1300 x 372, the size Nexus asks for (ref\banner.md in the skill)' $(if(-not(Test-Path $banner)){'docs\images\banner.png is missing'}else{ $b=[IO.File]::ReadAllBytes($banner); if($b.Length -lt 24 -or $b[1] -ne 80){'banner.png is not a PNG'}elseif(($b[18]*256+$b[19]) -ne 1300 -or ($b[22]*256+$b[23]) -ne 372){"it is $($b[18]*256+$b[19]) x $($b[22]*256+$b[23])"} })
T 'there are pictures, or a reason why not' $(if(-not @($pics|Where-Object{$_ -ne 'docs\images\banner.png'}) -and -not $mod.noScreenshots){'add pictures, or fill noScreenshots in mod.json'})
T 'the banner is for the Nexus page only: no text of the project shows it' @($all|Where-Object{$_ -match '\.(md|txt)$' -and $_ -notlike '*pictures.txt' -and (Read1 $_) -match '\]\([^)]*banner\.png|\[img\][^\[]*banner'})
T 'every picture is shown in a text' @($md=($all|Where-Object{$_ -like '*.md'}|ForEach-Object{Read1 $_}) -join "`n"; $pics|Where-Object{$_ -ne 'docs\images\banner.png' -and -not $md.Contains((Split-Path $_ -Leaf))})

# ---- version and disclosure
$v="$($mod.version)"; T 'the version is like 1.2.3' $(if($v -notmatch '^\d+\.\d+\.\d+$'){$v})
T 'the version is the same everywhere' @(foreach($x in $mod.versionFiles){ $m=if(Test-Path -LiteralPath "$Root\$($x.file)"){[regex]::Match((Read1 $x.file),$x.regex)}; if(-not $m -or -not $m.Success){"$($x.file): not found"}elseif($m.Groups[1].Value -ne $v){"$($x.file): $($m.Groups[1].Value), mod.json: $v"} })
$log=if('CHANGELOG.md' -in $all){Read1 'CHANGELOG.md'}else{''}; $vs=@([regex]::Matches($log,'(?m)^## \[(\d+\.\d+\.\d+)\] - (\d{4}-\d\d-\d\d)'))
T 'the changelog fits the version' @(if($log -notmatch '(?m)^## \[Unreleased\]'){'no section [Unreleased]'}; if($vs -and $vs[0].Groups[1].Value -ne $v){"newest entry $($vs[0].Groups[1].Value), mod.json $v"}; [regex]::Matches($log,'(?m)^## .*$')|Where-Object{$_.Value -notmatch '^## \[(Unreleased|\d+\.\d+\.\d+)\](\s*$| - \d{4}-\d\d-\d\d)'}|ForEach-Object{$_.Value.Trim()})
T 'changelog entries say why' @(foreach($sec in [regex]::Split($log,'(?m)^## ')|Select-Object -Skip 1){ foreach($e in [regex]::Split($sec,'(?m)^- ')|Select-Object -Skip 1){ if($e -notmatch 'Why: \S'){$e.Trim().Substring(0,[Math]::Min(70,$e.Trim().Length)).Split("`n")[0]} } })
$tags='AI-Generated Content','AI Assisted','AI Media','None'; T 'AI use is disclosed' @(if("$($mod.ai.tag)" -notin $tags){"ai.tag in mod.json is one of: $($tags -join ', ')"}elseif($mod.ai.tag -ne 'None' -and (-not $mod.ai.statement -or -not $nexus.Contains("$($mod.ai.statement)"))){'the statement from mod.json is not on the Nexus page'})
T 'the packages are complete' @(if(-not @($mod.packages).Count){'none in mod.json'}; foreach($p in $mod.packages){ if($p.name -notmatch '^[A-Za-z0-9][A-Za-z0-9._-]*$'){"$($p.name): letters, numbers, - and _ only"}; if("$($p.nexusModId)$($p.nexusFileId)"){"$($p.name): give the address of the page as nexusPage, in place of the two numbers"}; if($p.nexusPage -and $p.nexusPage -notmatch '^https://www\.nexusmods\.com/(games/)?[a-z0-9]+/mods/\d+$'){"$($p.name): nexusPage is not like https://www.nexusmods.com/<game>/mods/<number>"} })
T 'actions by others are pinned to a full commit number' @(foreach($f in $all|Where-Object{$_ -like '.github\workflows\*'}){ foreach($m in [regex]::Matches((Read1 $f),'(?m)^\s*-?\s*uses:\s*(\S+)')){ if($m.Groups[1].Value -notmatch '^\./|@[0-9a-f]{40}$'){"${f}: $($m.Groups[1].Value)"} } })

# ---- style: worth a look, never a reason to refuse
$player=@('README.md','docs\help.md','publish\nexus-page.txt','publish\mod-readme.txt')|Where-Object{$_ -in $all}
W 'words that make a beginner feel stupid, or praise nobody can check' @(foreach($f in $player){ $i=0; foreach($l in [IO.File]::ReadAllLines("$Root\$f")){ $i++; $m=[regex]::Match($l,'(?i)\b(simply|obviously|of course|easily|amazing|awesome|ultimate|best ever|game-changing|seamless(ly)?)\b'); if($m.Success){"${f}:$i $($m.Value)"} } })
W 'steps longer than 35 words' @(foreach($f in $player){ $i=0; foreach($l in [IO.File]::ReadAllLines("$Root\$f")){ $i++; if($l -match '^\s*(\d+\.|\[\*\])' -and @($l -split '\s+').Count -gt 36){"${f}:$i"} } })
$runs=@($all|Where-Object{$_ -match '^(mod|src)\\' -and $_ -match '\.(dll|exe|asi|ps1|cmd|bat|cs|csproj|cpp|rs|vb)$'})
W 'it holds a program or a script, and says nowhere whether it is safe (ref\github.md in the skill)' $(if($runs -and $readme -notmatch '(?m)^#+ .*\bsafe\b'){'a section "Is this safe?" in README.md, and on the Nexus page'})
W 'GitHub builds this, and it holds source code: can GitHub get the compiler and what it needs? (ref\github.md in the skill)' $(if($mod.githubBuild -and @($runs -match '\.(cs|csproj|cpp|rs|vb)$') -and '.github\Build-Needs.ps1' -notin $all){'there is no .github\Build-Needs.ps1'})
W 'README over 200 lines: move detail to docs' $(if(@($readme -split "`n").Count -gt 200){"$(@($readme -split "`n").Count) lines"})

if(-not $env:CI -and $noList){W 'the list of private words was not found, so only the names of this PC were looked for' 'private.local.txt in the folder of the skill publish-mod'}
W 'it says that something was tested: is that true, for this version?' @(foreach($f in $player){ $i=0; foreach($l in [IO.File]::ReadAllLines("$Root\$f")){ $i++; if($l -match '(?i)\b(tested|works (on|with))\b'){"${f}:$i"} } })

# ---- history
if($History -and $isGit){
  $soft=if($Publish){'(?!)'}else{'@localhost$'} # the placeholder is fine until the account is known
  T 'commits show only a noreply address' @(git -C $Git log --branches --tags --format='%h|%ae|%ce'|Where-Object{$c=$_ -split '\|'; ($c[1] -notmatch "@users\.noreply\.github\.com$|$soft") -or ($c[2] -notmatch "@users\.noreply\.github\.com$|^noreply@github\.com$|$soft")}|ForEach-Object{$_.Split('|')[0]})
  T 'commits show no time zone' @(git -C $Git log --branches --tags --format='%h %ad %cd' --date=format:%z|Where-Object{$_ -notlike '* +0000 +0000'}|ForEach-Object{$_.Split(' ')[0]})
  $c='';$p=@();$s=@();$em=@(); foreach($l in Git8 -C $Git log --branches --tags -p --no-textconv --format='@@commit %h%n%an %cn%n%B' -- . ':!tools/Check-Repo.ps1'){ if($l.StartsWith('@@commit ')){$c=$l.Substring(9);continue}; if($l -match $rxPrivate){$p+=$c}; if($l -cmatch $rxSecret){$s+=$c}; if($l.Contains('@') -and $l -notmatch '^(-|@@)'){ foreach($m in [regex]::Matches($l,$rxMail)){ if($m.Value -notmatch $okMail){$em+=$c} } } }
  T 'nothing private in the history' @($p|Select-Object -Unique); T 'no keys or passwords in the history' @($s|Select-Object -Unique); T 'no e-mail address in the history' @($em|Select-Object -Unique)
  T 'nothing in the history that may never be published' @(if($never){ git -C $Git log --branches --tags --name-only --format=|Where-Object{$_ -and ($_ -replace '/','\') -match $never}|Sort-Object -Unique })
  T 'no program or packed file in the history that is not listed' @(git -C $Git log --branches --tags --name-only --format=|Where-Object{$_ -match '\.(dll|exe|msi|zip|7z|rar|asi)$' -and -not $known[($_ -replace '/','\')]}|Sort-Object -Unique) }
if($Publish){ T 'the list of private words was found' $(if($noList){'private.local.txt in the folder of the skill publish-mod: without it, names and addresses are not looked for'})
  T 'the address of the GitHub repo is filled in' $(if($mod.repo -notmatch '^[A-Za-z0-9-]+/[A-Za-z0-9._-]+$' -or $mod.repo -eq 'OWNER/REPO'){'tools\Publish.ps1 -Activate -Repo <account>/<repo> does this'})
  T 'commits carry the GitHub account' $(if("$(git -C $Git config --local user.email)" -notmatch '@users\.noreply\.github\.com$'){'run tools\Set-Identity.ps1 -User <account>'}) }
if($script:bad){"$($script:bad) FAILED";exit 1}else{'CLEAN';exit 0}
