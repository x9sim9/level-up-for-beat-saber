# Commits everything that changed, in UTC, with what and why. The hooks check it. -Release: the update is finished, so release it too, when the owner allowed that (Publish.ps1 -AutoRelease).
[CmdletBinding(PositionalBinding=$false)]param([Parameter(Mandatory)][string]$What,[Parameter(Mandatory)][string]$Why,[string]$By,[switch]$Release)
$root=(Resolve-Path "$PSScriptRoot\..").Path; $env:TZ='UTC'; git -C $root config --local core.hooksPath hooks
git -C $root -c core.safecrlf=false add -A; $m=Join-Path ([IO.Path]::GetTempPath()) "mod-message-$PID.txt"
$text="$What`n`nWhy: $Why`n"; if($By){$text+="`nCo-Authored-By: $By`n"}
try{ [IO.File]::WriteAllText($m,$text,(New-Object Text.UTF8Encoding($false))); git -C $root commit -q -F $m; $code=$LASTEXITCODE }finally{Remove-Item -LiteralPath $m -EA SilentlyContinue}
if($code){exit 1}; "SAVED $(git -C $root log -1 --format='%h %s')"
if($Release){ if((git -C $root config --local --get publish.auto) -ne 'yes'){'Not released: the owner has not allowed releases without asking. With a yes: tools\Release.ps1.';exit 0}
  & powershell -NoProfile -ExecutionPolicy Bypass -File "$root\tools\Release.ps1" -Version auto -Why ($Why -replace '(\\*)"','$1$1\"'); exit $LASTEXITCODE }
exit 0
