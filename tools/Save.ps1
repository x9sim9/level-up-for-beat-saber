# Commits everything that changed, in UTC, with what and why. The hooks check it.
param([Parameter(Mandatory)][string]$What,[Parameter(Mandatory)][string]$Why,[string]$By)
$root=(Resolve-Path "$PSScriptRoot\..").Path; $env:TZ='UTC'; git -C $root config --local core.hooksPath hooks
git -C $root -c core.safecrlf=false add -A; $m=Join-Path ([IO.Path]::GetTempPath()) "mod-message-$PID.txt"
$text="$What`n`nWhy: $Why`n"; if($By){$text+="`nCo-Authored-By: $By`n"}
try{ [IO.File]::WriteAllText($m,$text,(New-Object Text.UTF8Encoding($false))); git -C $root commit -q -F $m; $code=$LASTEXITCODE }finally{Remove-Item -LiteralPath $m -EA SilentlyContinue}
if($code){exit 1}; "SAVED $(git -C $root log -1 --format='%h %s')"; exit 0
