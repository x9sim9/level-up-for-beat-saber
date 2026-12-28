<# Makes a release: checks, version, changelog, build, tests, commit, tag, push, GitHub release. GitHub then sends the same file to Nexus (release.yml).
   -Version 1.2.0 -Why "..."            only with the owner's yes
   -Version auto -Why "..."             the next number from the changelog: something under "Added" 1.3.0, else 1.2.4
   -Version 1.2.0 -DryRun                  everything, then puts the files back; keeps and sends nothing
   -Send                                sends the finished version again, after a lost connection
   -Nexus                               sends the last release to its Nexus page again: after a failed run, a new nexusPage or a changed page text #>
param([string]$Version,[string]$Why,[switch]$DryRun,[switch]$Send,[switch]$Nexus)
$ErrorActionPreference='Stop'; $root=(Resolve-Path "$PSScriptRoot\..").Path; $ps='-NoProfile','-ExecutionPolicy','Bypass','-File'; $env:TZ='UTC'; $env:MOD_RELEASE='1'
function Stop1($m){ "STOPPED: $m"; exit 1 }
function Mod { [IO.File]::ReadAllText("$root\publish\mod.json")|ConvertFrom-Json }
function Put($f,$t){ $p="$root\$f"; $b=[IO.File]::ReadAllBytes($p); $bom=$b.Length -gt 2 -and $b[0] -eq 239 -and $b[1] -eq 187; [IO.File]::WriteAllText($p,$t,(New-Object Text.UTF8Encoding($bom))) }
# Waits for the run on GitHub that fills the Nexus page, and says how it ended.
function Watch-Nexus($repo,$since){ $id=''; for($i=0;$i -lt 8 -and -not $id;$i++){ Start-Sleep -Seconds $(if($env:MOD_SKILL_TEST){0}else{4}); $j="$(gh run list -R $repo --workflow release.yml --limit 3 --json databaseId,createdAt 2>$null)"; $id="$(@(try{$j|ConvertFrom-Json}catch{})|ForEach-Object{$_}|Where-Object{[DateTime]$_.createdAt -ge [DateTime]$since}|Select-Object -First 1 -ExpandProperty databaseId)" }
  if($id -notmatch '^\d+$'){"Look at https://github.com/$repo/actions to see whether Nexus got it.";return}
  $null=gh run watch $id -R $repo --interval 10 2>$null; $o=@(gh run view $id -R $repo --log 2>$null)-replace '^.*?Z ',''; $end="$(gh run view $id -R $repo --json conclusion --jq .conclusion 2>$null)".Trim()
  $o|Where-Object{$_ -cmatch '^(STOPPED|FIRST FILE|NEW VERSION|THERE ALREADY|PAGE|CHANGELOG|SCAN|QUARANTINED|DONE|NOTE):'}; if($end -ne 'success'){$script:nexusBad=1;"NEXUS FAILED ($end). GitHub is fine. See https://github.com/$repo/actions/runs/$id, then run tools\Release.ps1 -Nexus."} }
$on=(git -C $root config --local --get publish.on) -eq 'yes'
if(git -C $root status --porcelain){Stop1 'commit your changes first.'}
if($on -and -not $DryRun -and -not(Get-Command gh -EA SilentlyContinue)){Stop1 'GitHub CLI is missing. Get it at https://cli.github.com, then run "gh auth login" in a terminal.'}
if($Nexus){ $ErrorActionPreference='Continue'; $mod=Mod; $tag="v$($mod.version)"; if(-not $on){Stop1 'publishing is off.'}; if($tag -notin @(git -C $root tag --list 'v*')){Stop1 'there is no release yet.'}
  if(-not @($mod.packages|Where-Object{$_.nexusPage})){Stop1 'no package has a nexusPage in publish\mod.json.'}
  git -C $root push -q origin HEAD:main; if($LASTEXITCODE){Stop1 'the push failed.'}
  $since=[DateTime]::UtcNow.AddSeconds(-20).ToString('yyyy-MM-ddTHH:mm:ssZ'); gh workflow run release.yml -R $mod.repo --ref main -f "tag=$tag"; if($LASTEXITCODE){Stop1 'GitHub did not start the run.'}
  Watch-Nexus $mod.repo $since; exit $(if($nexusBad){1}else{0}) }
if(-not $Send -and -not $DryRun){ & powershell @ps "$root\tools\Renew.ps1"; $c=$LASTEXITCODE; if($c -eq 10){ & powershell @ps "$root\tools\Save.ps1" -What 'Renew the shared project tools' -Why 'The skill publish-mod has a newer version, and a release is made with the newest checks.'; if($LASTEXITCODE){Stop1 'the newer checks found something. Fix it, commit, then release.'} }elseif($c){Stop1 'the shared tools could not be renewed.'} }
if(-not $Send){
  $mod=Mod; $last=$mod.version; $done=@(git -C $root tag --list 'v*')
  if($Version -eq 'auto'){ $a=[version]$last; $u=[regex]::Match([IO.File]::ReadAllText("$root\CHANGELOG.md"),'(?ms)^## \[Unreleased\].*?(?=^## \[|\z)').Value; $Version=if(-not $done){if($a -lt [version]'1.0.0'){'1.0.0'}else{$last}}elseif($u -match '(?m)^### Added'){"$($a.Major).$($a.Minor+1).0"}else{"$($a.Major).$($a.Minor).$($a.Build+1)"}; "The next number is $Version." }
  if($Version -notmatch '^\d+\.\d+\.\d+$'){Stop1 'give -Version like 1.2.0'}
  if("v$Version" -in $done){Stop1 "$Version was released already. A released version never changes: take the next number."}
  if([version]$Version -lt [version]$last -or ($done -and [version]$Version -eq [version]$last)){Stop1 "the last version is $last. Take a higher number."}
  if($DryRun -and -not $Why){$Why='A dry run, nothing is kept'}
  if("$Why".Length -lt 15){Stop1 'give the reason with -Why.'}
  $log=[IO.File]::ReadAllText("$root\CHANGELOG.md"); $un=[regex]::Match($log,'(?ms)^## \[Unreleased\][^\n]*\n(.*?)(?=^## |\z)'); if($un.Groups[1].Value -notmatch '(?m)^- '){Stop1 'nothing stands under [Unreleased] in CHANGELOG.md.'}
  $nl=if($log.Contains("`r`n")){"`r`n"}else{"`n"}; $today=[DateTime]::UtcNow.ToString('yyyy-MM-dd')
  try{
    Put 'CHANGELOG.md' $log.Replace($un.Value,"## [Unreleased]$nl$nl## [$Version] - $today$nl$($un.Groups[1].Value)")
    $j=[IO.File]::ReadAllText("$root\publish\mod.json"); Put 'publish\mod.json' ([regex]'("version"\s*:\s*")[^"]*(")').Replace($j,"`${1}$Version`${2}",1)
    foreach($x in $mod.versionFiles){ $t=[IO.File]::ReadAllText("$root\$($x.file)"); $m=[regex]::Match($t,$x.regex); if(-not $m.Success){throw "no version found in $($x.file)"}; $g=$m.Groups[1]; Put $x.file ($t.Remove($g.Index,$g.Length).Insert($g.Index,$Version)) }
    $out=if($DryRun){Join-Path ([IO.Path]::GetTempPath()) "mod-dry-$PID"}else{"$root\dist"}
    $o=@(& powershell @ps "$root\tools\Check-Repo.ps1" -History); if($LASTEXITCODE){$o -notmatch '^PASS';throw 'the checks failed'}; $o -match '^WARN|^     '
    & powershell @ps "$root\tools\Pack.ps1" -Out $out; if($LASTEXITCODE){throw 'the build or a test failed'}
    if($DryRun){ if($out -like '*mod-dry-*'){Remove-Item -LiteralPath $out -Recurse -Force}; git -C $root checkout -q -- .; "DRY RUN OK: $Version could be released. Nothing was kept or sent."; exit 0 }
    & powershell @ps "$root\tools\Save.ps1" -What "Release $Version" -Why $Why; if($LASTEXITCODE){throw 'the commit was refused'}
  }catch{ git -C $root reset -q; git -C $root checkout -q -- .; Stop1 "$($_.Exception.Message). Everything is as it was." }
  git -C $root tag -a "v$Version" -m "Release $Version"; if($LASTEXITCODE){Stop1 'the tag was not made.'} }
# From here on everything can be sent again with -Send.
$mod=Mod; $v=$mod.version; $tag="v$v"; if($tag -notin @(git -C $root tag --list 'v*')){Stop1 "there is no finished version to send."}
if((git -C $root rev-parse "$tag^{commit}") -ne (git -C $root rev-parse HEAD)){Stop1 "there are commits after $tag. Make a new version."}
$files=@($mod.packages|ForEach-Object{"$root\dist\$($_.name)-$v.zip"})+"$root\dist\SHA256SUMS.txt"; $gone=@($files|Where-Object{-not(Test-Path $_)}); if($gone){Stop1 "missing in dist: $(($gone|Split-Path -Leaf) -join ', ')"}
foreach($l in [IO.File]::ReadAllLines("$root\dist\SHA256SUMS.txt")){ $h,$n=$l -split '  ',2; if((Get-FileHash "$root\dist\$n" -Algorithm SHA256).Hash.ToLower() -ne $h){Stop1 "$n in dist has changed since it was tested."} }
$log=[IO.File]::ReadAllText("$root\CHANGELOG.md"); $sec=[regex]::Match($log,"(?ms)^## \[$([regex]::Escape($v))\][^\n]*\n(.*?)(?=^## |\z)").Groups[1].Value.Trim() -replace '(?m)^### ','## '
$list=($mod.packages|ForEach-Object{"- ``$($_.name)-$v.zip``"}) -join "`n"; $notes="$root\dist\notes-$v.md"
$n=[IO.File]::ReadAllText("$root\publish\release-notes.md"); foreach($r in @('<name>',$mod.name),@('<version>',$v),@('<repo>',$mod.repo),@('<files>',$list),@('<changes>',$sec)){$n=$n.Replace($r[0],$r[1])}; [IO.File]::WriteAllText($notes,$n)
if(-not $on){"MADE $v in dist. Publishing is off, so nothing was sent."; exit 0}
$ErrorActionPreference='Continue'; git -C $root push -q origin HEAD:main "refs/tags/$tag"; if($LASTEXITCODE){Stop1 'the push failed. Run tools\Release.ps1 -Send when you are online.'}
$null=gh release view $tag -R $mod.repo 2>$null; if(-not $LASTEXITCODE){Stop1 "GitHub already has a release $tag. Look at it on the Releases page."}
$since=[DateTime]::UtcNow.AddSeconds(-20).ToString('yyyy-MM-ddTHH:mm:ssZ')
gh release create $tag @files -R $mod.repo --title "$($mod.name) $v" --notes-file $notes --verify-tag; if($LASTEXITCODE){Stop1 'GitHub refused the release. Run tools\Release.ps1 -Send to try again.'}
"RELEASED $v at https://github.com/$($mod.repo)/releases/tag/$tag"
$linked=@($mod.packages|Where-Object{$_.nexusPage}); if($linked){Watch-Nexus $mod.repo $since}else{'Not sent to Nexus: no package has a nexusPage in mod.json yet.'}
$before=git -C $root describe --tags --abbrev=0 "$tag^" 2>$null; if($before){ $ch=@(git -C $root diff --name-only $before $tag -- docs/images|Where-Object{$_ -match '\.(jpg|png|gif)$'}); $old=try{((git -C $root show "${before}:publish/mod.json") -join "`n"|ConvertFrom-Json).requirements|ConvertTo-Json -Compress}catch{''}
  if($old -ne ($mod.requirements|ConvertTo-Json -Compress)){$ch+='the requirements'}; if($linked -and $ch){"CHANGE ON THE NEXUS PAGE, in its edit form (Claude fills it in, the owner checks): $($ch -join ', ') changed since $before."} }
exit $(if($nexusBad){1}else{0})
