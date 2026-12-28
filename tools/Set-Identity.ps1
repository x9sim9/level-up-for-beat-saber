<# Commits in this repo get the GitHub account name and its noreply address. Other repos are not touched.
   -User <account>   asks GitHub for the account's number, or give it with -Id
   Commits made earlier with the placeholder are changed too, as long as nothing was pushed. A copy of the old history is kept next to the repo. #>
param([Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9-]+$')][string]$User,[ValidatePattern('^\d*$')][string]$Id)
$ErrorActionPreference='Stop'; $root=(Resolve-Path "$PSScriptRoot\..").Path
if(-not $Id){ try{ [Net.ServicePointManager]::SecurityProtocol='Tls12'; $a=Invoke-RestMethod "https://api.github.com/users/$User" -Headers @{'User-Agent'='set-identity'}; $Id="$($a.id)"; $User=$a.login }catch{ "GitHub does not know the account $User, or cannot be reached. Nothing was changed."; exit 1 } }
$mail="$Id+$User@users.noreply.github.com"; git -C $root config --local user.name $User; git -C $root config --local user.email $mail
$old=@(git -C $root log --branches --tags --format='%ae%n%ce' 2>$null|Where-Object{$_ -like '*@localhost'})
if($old){ if(git -C $root branch -r){'The identity is set for new commits. Older ones were pushed already, so they stay as they are.';exit 0}
  if(git -C $root status --porcelain){'Commit or put away your changes first, then run this again.';exit 1}
  $keep="$root-before-identity-$(Get-Date -Format yyyyMMdd-HHmmss).bundle"; git -C $root bundle create -q $keep --all; if($LASTEXITCODE){'No copy could be made, so nothing was changed.';exit 1}
  $env:FILTER_BRANCH_SQUELCH_WARNING='1'; $ErrorActionPreference='Continue'
  $f='case "$GIT_AUTHOR_EMAIL" in *@localhost) export GIT_AUTHOR_NAME="'+$User+'" GIT_AUTHOR_EMAIL="'+$mail+'";; esac; case "$GIT_COMMITTER_EMAIL" in *@localhost) export GIT_COMMITTER_NAME="'+$User+'" GIT_COMMITTER_EMAIL="'+$mail+'";; esac'
  # Through a file: Windows PowerShell loses the quotes in an argument.
  $t=[IO.Path]::GetTempFileName(); [IO.File]::WriteAllText($t,$f); $null=cmd /c "git -C `"$root`" filter-branch -f --env-filter `". '$($t -replace '\\','/')'`" --tag-name-filter cat -- --branches --tags 2>&1"; $code=$LASTEXITCODE; Remove-Item $t
  if($code){"The older commits could not be changed. The copy is $(Split-Path $keep -Leaf), next to the repo.";exit 1}
  foreach($r in git -C $root for-each-ref --format='%(refname)' refs/original){ git -C $root update-ref -d $r }
  git -C $root reflog expire --expire=now --all; git -C $root gc -q --prune=now 2>$null
  "Older commits changed. A copy of the old history is next to the repo: $(Split-Path $keep -Leaf). Never publish it." }
"IDENTITY $User <$mail>"; exit 0
