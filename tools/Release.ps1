<# Makes a release: checks, version, changelog, build, tests, commit, tag, push, GitHub release. GitHub then sends the same file to Nexus (release.yml).
   -Version 1.2.0 -Why "..."            only with the owner's yes
   -Version 1.2.0 -DryRun                  everything, then puts the files back; keeps and sends nothing
   -Send                                sends the finished version again, after a lost connection #>
param([string]$Version,[string]$Why,[switch]$DryRun,[switch]$Send)
$ErrorActionPreference='Stop'; $root=(Resolve-Path "$PSScriptRoot\..").Path; $ps='-NoProfile','-ExecutionPolicy','Bypass','-File'; $env:TZ='UTC'; $env:MOD_RELEASE='1'
function Stop1($m){ "STOPPED: $m"; exit 1 }
function Mod { [IO.File]::ReadAllText("$root\publish\mod.json")|ConvertFrom-Json }
function Put($f,$t){ $p="$root\$f"; $b=[IO.File]::ReadAllBytes($p); $bom=$b.Length -gt 2 -and $b[0] -eq 239 -and $b[1] -eq 187; [IO.File]::WriteAllText($p,$t,(New-Object Text.UTF8Encoding($bom))) }
$on=(git -C $root config --local --get publish.on) -eq 'yes'
if(git -C $root status --porcelain){Stop1 'commit your changes first.'}
if($on -and -not $DryRun -and -not(Get-Command gh -EA SilentlyContinue)){Stop1 'GitHub CLI is missing. Get it at https://cli.github.com, then run "gh auth login" in a terminal.'}
if(-not $Send -and -not $DryRun){ & powershell @ps "$root\tools\Renew.ps1"; $c=$LASTEXITCODE; if($c -eq 10){ & powershell @ps "$root\tools\Save.ps1" -What 'Renew the shared project tools' -Why 'The skill publish-mod has a newer version, and a release is made with the newest checks.'; if($LASTEXITCODE){Stop1 'the newer checks found something. Fix it, commit, then release.'} }elseif($c){Stop1 'the shared tools could not be renewed.'} }
if(-not $Send){
  $mod=Mod; $last=$mod.version; $done=@(git -C $root tag --list 'v*'); if($Version -notmatch '^\d+\.\d+\.\d+$'){Stop1 'give -Version like 1.2.0'}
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
gh release create $tag @files -R $mod.repo --title "$($mod.name) $v" --notes-file $notes --verify-tag; if($LASTEXITCODE){Stop1 'GitHub refused the release. Run tools\Release.ps1 -Send to try again.'}
"RELEASED $v at https://github.com/$($mod.repo)/releases/tag/$tag"
$linked=@($mod.packages|Where-Object{$_.nexusFileId}); if($linked){"GitHub is sending $($linked.Count) file(s) to Nexus. See https://github.com/$($mod.repo)/actions"}else{'Not sent to Nexus: mod.json has no Nexus numbers yet. Upload the first file by hand.'}
$before=git -C $root describe --tags --abbrev=0 "$tag^" 2>$null; if($before){ $ch=@(git -C $root diff --name-only $before $tag -- publish/nexus-page.txt docs/images); if($ch){"BY HAND on the Nexus page: $($ch -join ', ') changed since $before."} }
exit 0
