# Builds every package, tests it as a player gets it, and makes the zips and their hashes in dist\. Sends nothing.
# -BuildOnly: no tests of the mod, for the build on GitHub, where there is no game. Also puts the programs made here in <Out>\programs, for the signed record.
param([string]$Out="$PSScriptRoot\..\dist",[switch]$TestOnly,[switch]$BuildOnly,[string]$Git)
$ErrorActionPreference='Stop'; $root=(Resolve-Path "$PSScriptRoot\..").Path; if(-not $Git){$Git=$root}; $ps='-NoProfile','-ExecutionPolicy','Bypass','-File'
$mod=[IO.File]::ReadAllText("$root\publish\mod.json")|ConvertFrom-Json; $w=Join-Path ([IO.Path]::GetTempPath()) "mod-pack-$PID"
try{ New-Item -ItemType Directory -Force $w|Out-Null
  $o=@(& powershell @ps "$root\tools\Build.ps1" -Out $w); if($LASTEXITCODE){$o;'FAIL the build';exit 1}
  foreach($p in $mod.packages){ if(-not(Test-Path "$w\$($p.name)")){"FAIL the build made no folder $($p.name)";exit 1}; if($p.PSObject.Properties['readme'] -and -not $p.readme){continue}; $rm=if($p.readme){$p.readme}else{'publish\mod-readme.txt'}; [IO.File]::WriteAllText("$w\$($p.name)\Read me first.txt",[IO.File]::ReadAllText("$root\$rm").Replace('OWNER/REPO',$mod.repo)) }
  Get-ChildItem $w -Recurse -File -Force -Include .keep,.gitkeep|Remove-Item -Force
  $x=@(if($mod.neverPublish){ Get-ChildItem $w -Recurse -File -Force|ForEach-Object{$_.FullName.Substring($w.Length+1)}|Where-Object{$_ -match $mod.neverPublish} }); if($x){$x|Select-Object -First 6|ForEach-Object{"     $_"};'FAIL a package holds a file that may never be published';exit 1}
  if(-not $BuildOnly){ $o=@(& powershell @ps "$root\tests\Test-Mod.ps1" -Packages $w); $code=$LASTEXITCODE; $o -match '^(FAIL|SKIP)'; if($code -or -not($o -match '^PASS')){'FAIL the tests of the mod';exit 1} }
  $c=@(& powershell @ps "$root\tools\Check-Repo.ps1" -Folder $w -Git $Git); if($LASTEXITCODE){$c -notmatch '^PASS';'FAIL the packed files';exit 1}
  if($BuildOnly){'PASS build'}else{"PASS build and $(@($o -match '^PASS').Count) tests"}; if($TestOnly){exit 0}
  New-Item -ItemType Directory -Force $Out|Out-Null; $Out=(Resolve-Path $Out).Path; $v=$mod.version; Add-Type -AssemblyName System.IO.Compression,System.IO.Compression.FileSystem; $sum=@()
  if($BuildOnly){ # Libraries that lie in the repo were not made here, so they get no record.
    $others=@(git -C $root ls-files|Where-Object{$_ -match '\.(dll|exe)$'}|ForEach-Object{(Get-FileHash -LiteralPath "$root\$_").Hash})
    foreach($f in Get-ChildItem $w -Recurse -File -Force|Where-Object{$_.Extension -in '.dll','.exe'}){ if((Get-FileHash -LiteralPath $f.FullName).Hash -notin $others){ $d="$Out\programs\$($f.FullName.Substring($w.Length+1))"; New-Item -ItemType Directory -Force (Split-Path $d)|Out-Null; Copy-Item -LiteralPath $f.FullName $d -Force; "MADE $($f.Name) $((Get-FileHash -LiteralPath $f.FullName).Hash.ToLower())" } } }
  foreach($p in $mod.packages){ $zip="$Out\$($p.name)-$v.zip"; if(Test-Path $zip){Remove-Item -LiteralPath $zip}; $z=[IO.Compression.ZipFile]::Open($zip,'Create'); $d="$w\$($p.name)"
    foreach($f in Get-ChildItem $d -Recurse -File -Force|Sort-Object FullName){ [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($z,$f.FullName,($f.FullName.Substring($d.Length+1) -replace '\\','/')) }; $z.Dispose()
    $sum+="$((Get-FileHash $zip -Algorithm SHA256).Hash.ToLower())  $($p.name)-$v.zip"; "PACKED $($p.name)-$v.zip, $([math]::Ceiling((Get-Item $zip).Length/1KB)) KB" }
  [IO.File]::WriteAllText("$Out\SHA256SUMS.txt",($sum -join "`n")+"`n"); exit 0
}finally{ if($w -like '*mod-pack-*'){Remove-Item -LiteralPath $w -Recurse -Force -EA SilentlyContinue} }
