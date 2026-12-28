<# Makes a release: checks, version, changelog, build, tests, commit, tag, push, GitHub release. GitHub then sends the same file to Nexus (release.yml).
   -Version 1.2.0 -Why "..."            only with the owner's yes
   -Version auto -Why "..."             the next number from the changelog: something under "Added" 1.3.0, else 1.2.4
   -Version 1.2.0 -DryRun                  everything, then puts the files back; keeps and sends nothing
   -Send                                sends the finished version again, after a lost connection
   -EvenIfHeld                          although Nexus is still looking at the last file: only when the new version is the answer to that
   -Nexus                               sends the last release to its Nexus page again: after a failed run, a new nexusPage or a changed page text #>
[CmdletBinding(PositionalBinding=$false)]param([string]$Version,[string]$Why,[switch]$DryRun,[switch]$Send,[switch]$Nexus,[switch]$EvenIfHeld)
$ErrorActionPreference='Stop'; $root=(Resolve-Path "$PSScriptRoot\..").Path; $ps='-NoProfile','-ExecutionPolicy','Bypass','-File'; $env:TZ='UTC'; $env:MOD_RELEASE='1'
function Stop1($m){ "STOPPED: $m"; exit 1 }
# Windows PowerShell drops the quotes inside an argument for another program. This keeps them.
function Quoted($s){ "$s" -replace '(\\*)"','$1$1\"' }
# Installed a moment ago, GitHub CLI is not in the PATH of a program that was already open.
if(-not(Get-Command gh -EA SilentlyContinue)){ $env:PATH=(@($env:PATH)+@('Machine','User'|ForEach-Object{[Environment]::GetEnvironmentVariable('Path',$_)})|Where-Object{$_}) -join ';' }
if($DryRun -and ($Send -or $Nexus)){Stop1 '-DryRun sends nothing, so it does not go with -Send or -Nexus.'}
function Mod { [IO.File]::ReadAllText("$root\publish\mod.json")|ConvertFrom-Json }
function Put($f,$t){ $p="$root\$f"; $b=[IO.File]::ReadAllBytes($p); $bom=$b.Length -gt 2 -and $b[0] -eq 239 -and $b[1] -eq 187; [IO.File]::WriteAllText($p,$t,(New-Object Text.UTF8Encoding($bom))) }
# The first time GitHub builds this project: does it work there at all? Before there is a version, or its number would be used up.
function Test-GitHubBuild($repo){ if("$(gh run list -R $repo --workflow build.yml --status success --limit 1 --json databaseId 2>$null)" -match '\d'){return}
  'GitHub has not built this project yet, so it tries that first.'; $since=[DateTime]::UtcNow.AddSeconds(-20).ToString('yyyy-MM-ddTHH:mm:ssZ'); gh workflow run build.yml -R $repo --ref main; if($LASTEXITCODE){Stop1 'GitHub did not start the build. No version was made.'}
  $id=Find-Run $repo 'build.yml' $since; if($id -notmatch '^\d+$'){Stop1 "the build was not found. Look at https://github.com/$repo/actions. No version was made."}
  $null=gh run watch $id -R $repo --interval 10 2>$null; $end="$(gh run view $id -R $repo --json conclusion --jq .conclusion 2>$null)".Trim(); if($end -ne 'success'){Stop1 "GitHub cannot build this project yet ($end): https://github.com/$repo/actions/runs/$id. No version was made. ref\github.md in the skill says what a build there needs."}; 'GitHub can build it.' }
# The number of a run on GitHub that was started just now.
function Find-Run($repo,$flow,$since){ $id=''; for($i=0;$i -lt 8 -and -not $id;$i++){ Start-Sleep -Seconds $(if($env:MOD_SKILL_TEST){0}else{4}); $j="$(gh run list -R $repo --workflow $flow --limit 3 --json databaseId,createdAt 2>$null)"; $id="$(@(try{$j|ConvertFrom-Json}catch{})|ForEach-Object{$_}|Where-Object{[DateTime]$_.createdAt -ge [DateTime]$since}|Select-Object -First 1 -ExpandProperty databaseId)" }; $id }
# What a zip holds: a hash for each file. Texts count without their line ends, which differ between two copies of a repo.
function Get-Inside($zip){ Add-Type -AssemblyName System.IO.Compression.FileSystem; $sha=[Security.Cryptography.SHA256]::Create(); $z=[IO.Compression.ZipFile]::OpenRead($zip); $h=@{}
  try{ foreach($e in $z.Entries){ $m=New-Object IO.MemoryStream; $s=$e.Open(); $s.CopyTo($m); $s.Dispose(); $b=$m.ToArray(); if($e.FullName -match '\.(md|txt|json|ps1|psm1|cs|py|lua|ini|cfg|xml|toml|ya?ml|csproj|cmd|bat|sh|js|ts|cpp|h|html)$|(^|/)[^./]+$|(^|/)\.git[a-z]+$'){ $l=[Text.Encoding]::GetEncoding(28591); $b=$l.GetBytes($l.GetString($b).Replace("`r`n","`n")) }; $h[$e.FullName]=[BitConverter]::ToString($sha.ComputeHash($b)) } }finally{$z.Dispose()}; $h }
# GitHub builds the same version from the public code and signs a record. Its files go in the release, but only when they hold exactly what was tested here.
function Use-GitHubBuild($mod,$tag){ $repo=$mod.repo; $since=[DateTime]::UtcNow.AddSeconds(-20).ToString('yyyy-MM-ddTHH:mm:ssZ'); gh workflow run build.yml -R $repo --ref $tag; if($LASTEXITCODE){Stop1 'GitHub did not start the build. Run tools\Release.ps1 -Send to try again.'}
  $id=Find-Run $repo 'build.yml' $since; if($id -notmatch '^\d+$'){Stop1 "the build was not found. Look at https://github.com/$repo/actions, then run tools\Release.ps1 -Send."}
  $null=gh run watch $id -R $repo --interval 10 2>$null; $end="$(gh run view $id -R $repo --json conclusion --jq .conclusion 2>$null)".Trim(); if($end -ne 'success'){Stop1 "the build on GitHub failed ($end). See https://github.com/$repo/actions/runs/$id. Nothing was released."}
  $t=Join-Path ([IO.Path]::GetTempPath()) "mod-hub-$PID"; New-Item -ItemType Directory -Force $t|Out-Null
  try{ gh run download $id -R $repo -n downloads -D $t; if($LASTEXITCODE){Stop1 'the build could not be fetched. Run tools\Release.ps1 -Send to try again.'}
    foreach($p in $mod.packages){ $n="$($p.name)-$($mod.version).zip"; if(-not(Test-Path "$t\$n")){Stop1 "GitHub made no $n. Nothing was released."}
      $a=Get-Inside "$root\dist\$n"; $b=Get-Inside "$t\$n"; $x=@(@($a.Keys)+@($b.Keys)|Sort-Object -Unique|Where-Object{$a[$_] -ne $b[$_]}); if($x){"     $(($x|Select-Object -First 6) -join ', ')"; Stop1 "GitHub's $n is not what was tested here. Nothing was released."}
      $null=gh attestation verify "$t\$n" -R $repo 2>$null; if($LASTEXITCODE){Stop1 "the signed record of $n was not found. Run tools\Release.ps1 -Send to try again."} }
    Copy-Item "$t\*.zip","$t\SHA256SUMS.txt" "$root\dist" -Force; 'BUILT on GitHub, the same as the tested files, with a signed record' }finally{ if($t -like '*mod-hub-*'){Remove-Item -LiteralPath $t -Recurse -Force -EA SilentlyContinue} } }
# Waits for the run on GitHub that fills the Nexus page, and says how it ended.
# No newer version until every file of this one is cleared: that is set first, so a lost connection or an unknown answer does not open the way.
function Watch-Nexus($repo,$since,$count){ if(-not(git -C $root config --local --get publish.hold)){git -C $root config --local publish.hold 'Nexus has not said yet that the last file is fine'}; $id=Find-Run $repo 'release.yml' $since
  if($id -notmatch '^\d+$'){"Look at https://github.com/$repo/actions to see whether Nexus got it, then run tools\Release.ps1 -Nexus. Until then no new release goes out.";$script:nexusBad=1;return}
  $null=gh run watch $id -R $repo --interval 10 2>$null; $o=@(gh run view $id -R $repo --log 2>$null)-replace '^.*?Z ',''; $end="$(gh run view $id -R $repo --json conclusion --jq .conclusion 2>$null)".Trim()
  $o|Where-Object{$_ -cmatch '^(STOPPED|FIRST FILE|NEW VERSION|THERE ALREADY|PAGE|CHANGELOG|SCAN|QUARANTINED|DONE|NOTE):'}; if($o -cmatch '^QUARANTINED:'){ git -C $root config --local publish.hold 'Nexus is still looking at the last file, and a newer one would wait behind it'; 'HELD: no new release until Nexus has cleared the file. To look again: tools\Release.ps1 -Nexus' }elseif($end -eq 'success' -and @($o -cmatch '^SCAN: .*cleared').Count -ge $count){ $null=git -C $root config --local --unset publish.hold; 'Releases can go out.' }else{'HELD: Nexus has not cleared every file yet. Look again in a while with tools\Release.ps1 -Nexus. Until then no new release goes out.'}; if($end -ne 'success'){$script:nexusBad=1;"NEXUS FAILED ($end). GitHub is fine. See https://github.com/$repo/actions/runs/$id, then run tools\Release.ps1 -Nexus."} }
$on=(git -C $root config --local --get publish.on) -eq 'yes'
if(git -C $root status --porcelain){Stop1 'commit your changes first.'}
if($on -and -not $DryRun -and -not(Get-Command gh -EA SilentlyContinue)){Stop1 'GitHub CLI is missing. Get it at https://cli.github.com, then run "gh auth login" in a terminal.'}
if($on -and -not $DryRun){ $br="$(git -C $root symbolic-ref -q --short HEAD)"; $want="$(git -C $root config --local --get publish.branch)"; if(-not $(if($want){$br -eq $want}else{$br -in 'main','master'})){Stop1 "you are on the branch '$br', and releases come from $(if($want){$want}else{'main'})."} }
$held=git -C $root config --local --get publish.hold; if($held -and -not $DryRun -and -not $Nexus -and -not $EvenIfHeld){Stop1 "$held. Your commits are safe. Look again with tools\Release.ps1 -Nexus."}
if($Nexus){ $ErrorActionPreference='Continue'; $mod=Mod; $tag="v$($mod.version)"; if(-not $on){Stop1 'publishing is off.'}; if($tag -notin @(git -C $root tag --list 'v*')){Stop1 'there is no release yet.'}
  if(-not @($mod.packages|Where-Object{$_.nexusPage})){Stop1 'no package has a nexusPage in publish\mod.json.'}
  git -C $root push -q origin HEAD:main; if($LASTEXITCODE){Stop1 'the push failed.'}
  $since=[DateTime]::UtcNow.AddSeconds(-20).ToString('yyyy-MM-ddTHH:mm:ssZ'); gh workflow run release.yml -R $mod.repo --ref main -f "tag=$tag"; if($LASTEXITCODE){Stop1 'GitHub did not start the run.'}
  Watch-Nexus $mod.repo $since @($mod.packages|Where-Object{$_.nexusPage}).Count; exit $(if($nexusBad){1}else{0}) }
if(-not $Send -and -not $DryRun){ & powershell @ps "$root\tools\Renew.ps1"; $c=$LASTEXITCODE; if($c -eq 10){ & powershell @ps "$root\tools\Save.ps1" -What 'Renew the shared project tools' -Why 'The skill publish-mod has a newer version, and a release is made with the newest checks.'; if($LASTEXITCODE){Stop1 'the newer checks found something. Fix it, commit, then release.'} }elseif($c){Stop1 'the shared tools could not be renewed.'} }
if(-not $Send){
  # GitHub checks the files out afresh. The same here, or a program with a text inside comes out different: files written by a tool may still have other line ends.
  foreach($l in git -C $root -c core.quotepath=off ls-files --eol){ if($l -match '^i/lf\s+w/(lf|mixed)\s+attr/(?!.*eol=lf)[^\t]*\t(.+)$' -and "$(git -C $root config core.autocrlf)" -eq 'true'){ Remove-Item -LiteralPath "$root\$($Matches[2])" -Force; git -C $root checkout -q -- "$($Matches[2])" } }
  $mod=Mod; $last=$mod.version; $done=@(git -C $root tag --list 'v*')
  if($Version -eq 'auto'){ $a=[version]$last; $u=[regex]::Match([IO.File]::ReadAllText("$root\CHANGELOG.md"),'(?ms)^## \[Unreleased\].*?(?=^## \[|\z)').Value; $Version=if(-not $done){if($a -lt [version]'1.0.0'){'1.0.0'}else{$last}}elseif($u -match '(?m)^### Added'){"$($a.Major).$($a.Minor+1).0"}else{"$($a.Major).$($a.Minor).$($a.Build+1)"}; "The next number is $Version." }
  if($Version -notmatch '^\d+\.\d+\.\d+$'){Stop1 'give -Version like 1.2.0'}
  if("v$Version" -in $done){Stop1 "$Version was released already. A released version never changes: take the next number."}
  if([version]$Version -lt [version]$last -or ($done -and [version]$Version -eq [version]$last)){Stop1 "the last version is $last. Take a higher number."}
  if($DryRun -and -not $Why){$Why='A dry run, nothing is kept'}
  if("$Why".Length -lt 15){Stop1 'give the reason with -Why.'}
  $log=[IO.File]::ReadAllText("$root\CHANGELOG.md"); $un=[regex]::Match($log,'(?ms)^## \[Unreleased\][^\n]*\n(.*?)(?=^## |\z)'); if($un.Groups[1].Value -notmatch '(?m)^- '){Stop1 'nothing stands under [Unreleased] in CHANGELOG.md.'}
  if($on -and -not $DryRun){ git -C $root fetch -q origin main; if($LASTEXITCODE){Stop1 'GitHub cannot be reached. Nothing was changed.'}; git -C $root merge-base --is-ancestor FETCH_HEAD HEAD; if($LASTEXITCODE){Stop1 'GitHub has commits that are not here. Bring them in first: git pull origin main. Nothing was changed.'}
    if($mod.githubBuild){ $ErrorActionPreference='Continue'; Test-GitHubBuild $mod.repo; $ErrorActionPreference='Stop' } }
  $nl=if($log.Contains("`r`n")){"`r`n"}else{"`n"}; $today=[DateTime]::UtcNow.ToString('yyyy-MM-dd')
  try{
    Put 'CHANGELOG.md' $log.Replace($un.Value,"## [Unreleased]$nl$nl## [$Version] - $today$nl$($un.Groups[1].Value)")
    $j=[IO.File]::ReadAllText("$root\publish\mod.json"); Put 'publish\mod.json' ([regex]'("version"\s*:\s*")[^"]*(")').Replace($j,"`${1}$Version`${2}",1)
    foreach($x in $mod.versionFiles){ $t=[IO.File]::ReadAllText("$root\$($x.file)"); $m=[regex]::Match($t,$x.regex); if(-not $m.Success){throw "no version found in $($x.file)"}; $g=$m.Groups[1]; Put $x.file ($t.Remove($g.Index,$g.Length).Insert($g.Index,$Version)) }
    $out=if($DryRun){Join-Path ([IO.Path]::GetTempPath()) "mod-dry-$PID"}else{"$root\dist"}
    $o=@(& powershell @ps "$root\tools\Check-Repo.ps1" -History); if($LASTEXITCODE){$o -notmatch '^PASS';throw 'the checks failed'}; $o -match '^WARN|^     '
    & powershell @ps "$root\tools\Pack.ps1" -Out $out; if($LASTEXITCODE){throw 'the build or a test failed'}
    if($DryRun){ if($out -like '*mod-dry-*'){Remove-Item -LiteralPath $out -Recurse -Force}; git -C $root checkout -q -- .; "DRY RUN OK: $Version could be released. Nothing was kept or sent."; exit 0 }
    & powershell @ps "$root\tools\Save.ps1" -What "Release $Version" -Why (Quoted $Why); if($LASTEXITCODE){throw 'the commit was refused'}
  }catch{ git -C $root reset -q; git -C $root checkout -q -- .; Stop1 "$($_.Exception.Message). Everything is as it was." }
  # The tag says which files were tested, so -Send can tell.
  $tm=[IO.Path]::GetTempFileName(); [IO.File]::WriteAllText($tm,"Release $Version`n`n"+[IO.File]::ReadAllText("$root\dist\SHA256SUMS.txt")); git -C $root tag -a "v$Version" -F $tm; $c=$LASTEXITCODE; [IO.File]::Delete($tm); if($c){Stop1 'the tag was not made.'} }
# From here on everything can be sent again with -Send.
$mod=Mod; $v=$mod.version; $tag="v$v"; if($tag -notin @(git -C $root tag --list 'v*')){Stop1 "there is no finished version to send."}
if((git -C $root rev-parse "$tag^{commit}") -ne (git -C $root rev-parse HEAD)){Stop1 "there are commits after $tag. Make a new version."}
$files=@($mod.packages|ForEach-Object{"$root\dist\$($_.name)-$v.zip"})+"$root\dist\SHA256SUMS.txt"; $gone=@($files|Where-Object{-not(Test-Path $_)}); if($gone){Stop1 "missing in dist: $(($gone|Split-Path -Leaf) -join ', ')"}
$told=@(git -C $root tag -l '--format=%(contents)' $tag); $tested=@($told -match '^[0-9a-f]{64}  \S')
foreach($l in [IO.File]::ReadAllLines("$root\dist\SHA256SUMS.txt")){ $h,$n=$l -split '  ',2; if((Get-FileHash "$root\dist\$n" -Algorithm SHA256).Hash.ToLower() -ne $h){Stop1 "$n in dist has changed since it was tested."}; if($tested -and -not $mod.githubBuild -and $l -notin $tested){Stop1 "$n in dist is not the file that was tested for $tag. Make a new version."} }
function HashOf($f){ (Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash.ToLower() }
# Was it released already, and only the answer got lost? Then nothing is sent again, and Nexus is watched as usual.
$there=$null; if($on){ $ErrorActionPreference='Continue'; $there=try{"$(gh release view $tag -R $mod.repo --json isDraft,publishedAt,assets 2>$null)"|ConvertFrom-Json}catch{}; $ErrorActionPreference='Stop' }
if($there){ if($there.isDraft){Stop1 "GitHub holds an unfinished draft of $tag. Look at it, delete it (gh release delete $tag -R $($mod.repo)), then run tools\Release.ps1 -Send."}
  $miss=@($files|Split-Path -Leaf|Where-Object{$_ -notin @($there.assets.name)}); if($miss){Stop1 "the release $tag is public without $($miss -join ', '). Make a new version."}
  "RELEASED $v already, at https://github.com/$($mod.repo)/releases/tag/$tag"; $ErrorActionPreference='Continue'; $n1=@($mod.packages|Where-Object{$_.nexusPage}).Count; if($n1){Watch-Nexus $mod.repo ([DateTime]$there.publishedAt).ToUniversalTime().AddSeconds(-20).ToString('yyyy-MM-ddTHH:mm:ssZ') $n1}; exit $(if($nexusBad){1}else{0}) }
if($on -and $mod.githubBuild){ $ErrorActionPreference='Continue'; git -C $root push -q --atomic origin HEAD:main "refs/tags/$tag"; if($LASTEXITCODE){Stop1 'the push failed. Run tools\Release.ps1 -Send when you are online.'}; Use-GitHubBuild $mod $tag; $ErrorActionPreference='Stop' }
$log=[IO.File]::ReadAllText("$root\CHANGELOG.md"); $sec=[regex]::Match($log,"(?ms)^## \[$([regex]::Escape($v))\][^\n]*\n(.*?)(?=^## |\z)").Groups[1].Value.Trim() -replace '(?m)^### ','## '
$list=($mod.packages|ForEach-Object{"- ``$($_.name)-$v.zip``"}) -join "`n"; $notes="$root\dist\notes-$v.md"
$n=[IO.File]::ReadAllText("$root\publish\release-notes.md"); $check=@('## Check this download',''); $n1=@($mod.packages|Where-Object{$_.nexusPage}|ForEach-Object{"[$($_.name)](https://www.virustotal.com/gui/file/$(HashOf "$root\dist\$($_.name)-$v.zip"))"}); if($n1){$check+="- **Virus scan** of this very file, on VirusTotal: $($n1 -join ', '). It is there some minutes after the release"}
if($mod.githubBuild){$check+="- **Built by GitHub from the public code**, with a signed record. With [GitHub CLI](https://cli.github.com): ``gh attestation verify <file> -R $($mod.repo)``"}
$check+='- **Nothing changed on the way:** compare `Get-FileHash <file>` in PowerShell with `SHA256SUMS.txt`','','These are good signs, not a guarantee.'
foreach($r in @('<check>',($check -join "`n")),@('<name>',$mod.name),@('<version>',$v),@('<repo>',$mod.repo),@('<files>',$list),@('<changes>',$sec)){$n=$n.Replace($r[0],$r[1])}; [IO.File]::WriteAllText($notes,$n)
if(-not $on){"MADE $v in dist. Publishing is off, so nothing was sent."; exit 0}
$ErrorActionPreference='Continue'; git -C $root push -q --atomic origin HEAD:main "refs/tags/$tag"; if($LASTEXITCODE){Stop1 'the push failed. Run tools\Release.ps1 -Send when you are online.'}
$since=[DateTime]::UtcNow.AddSeconds(-20).ToString('yyyy-MM-ddTHH:mm:ssZ')
gh release create $tag @files -R $mod.repo --title (Quoted "$($mod.name) $v") --notes-file $notes --verify-tag; if($LASTEXITCODE){Stop1 'GitHub refused the release. Run tools\Release.ps1 -Send to try again.'}
"RELEASED $v at https://github.com/$($mod.repo)/releases/tag/$tag"
$linked=@($mod.packages|Where-Object{$_.nexusPage}); if($linked){Watch-Nexus $mod.repo $since $linked.Count}else{'Not sent to Nexus: no package has a nexusPage in mod.json yet.'}
$before=git -C $root describe --tags --abbrev=0 "$tag^" 2>$null; if($before){ $ch=@(git -C $root diff --name-only $before $tag -- docs/images|Where-Object{$_ -match '\.(jpg|png|gif)$'}); $old=try{((git -C $root show "${before}:publish/mod.json") -join "`n"|ConvertFrom-Json).requirements|ConvertTo-Json -Compress}catch{''}
  if($old -ne ($mod.requirements|ConvertTo-Json -Compress)){$ch+='the requirements'}; if($linked -and $ch){"CHANGE ON THE NEXUS PAGE, in its edit form (Claude fills it in, the owner checks): $($ch -join ', ') changed since $before."} }
exit $(if($nexusBad){1}else{0})
