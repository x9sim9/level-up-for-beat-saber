# Looks for what a malicious skill would need: hidden text, encoded or downloaded code, skipped permission prompts, unknown web addresses and unknown program files.
# Reads only, connects to nothing. Exit 1 when something is found. Usage: Check-Safety.ps1 [-Root <folder>]
param([string]$Root="$PSScriptRoot\..")
$Root=(Resolve-Path $Root).Path; $script:bad=0; function T($n,$hit){ if($hit){"FAIL $n";@($hit)|Select-Object -First 5|ForEach-Object{"     $_"};$script:bad++}else{"PASS $n"} }
# Web addresses this repo may contain, by start.
$sites='https://github.com/nesrak1/AssetsTools.NET','https://github.com/NVorbis/NVorbis','https://github.com/nike4613/BeatSaber-IPA-Reloaded','https://raw.githubusercontent.com/bsmg/BSIPA-MetadataFileSchema/','http://www.apache.org/licenses/','https://www.apache.org/licenses/','https://github.com/$','https://dotnet.microsoft.com/download','https://github.com/Zagrios/bs-manager','https://claude.com/claude-code','https://github.com/x9sim9/level-up-for-beat-saber','https://github.com/<repo','https://cli.github.com','https://api.github.com/users/$User','https://api.nexusmods.com/v3','https://www.virustotal.com/gui/file/','https://builds.dotnet.microsoft.com/dotnet/Sdk/6.0.400/','https://github.com/monkeymanboy/BeatSaberMarkupLanguage/releases/','https://github.com/nicoco007/BeatSaberReferenceAssemblies','https://www\.nexusmods\.com/','https://www.nexusmods.com/','http://ns\.adobe','http://(?!www\.apache\.org|localhost' # the last two are search patterns in Check-Repo.ps1
# Program files that may be here, with their SHA-256 (also in THIRD-PARTY-NOTICES.md).
$programs=@{'tools\levelkit\AssetsTools.NET.dll'='2eb5ea9e2114245efc3fb457d4c18253173ae1da2f62d87e960a2234d1fa4924';'tools\levelkit\NVorbis.dll'='d4fd7a6a7b8672b30f77de08c0256dbcbd0d3eee07b78554ebce97741aa7a819'}
# An unpacked download has no git: then every file counts.
$list=if(Test-Path "$Root\.git"){git -C $Root ls-files -c -o --exclude-standard}else{Get-ChildItem -LiteralPath $Root -Recurse -File -Force|ForEach-Object{$_.FullName.Substring($Root.Length+1)}|Where-Object{$_ -notmatch '(^|\\)(bin|obj|dist)\\'}}
$all=@($list)|Where-Object{Test-Path -LiteralPath "$Root\$_"}|ForEach-Object{$_ -replace '/','\'}; if(-not $all){'FAIL no files found: give the skill folder with -Root';exit 1}
$known='.md','.txt','.html','.ps1','.cs','.py','.csproj','.json','.yml','.png','.jpg','.gitignore','.gitattributes',''
$isText={ [IO.Path]::GetExtension($_) -notin '.png','.jpg','.zip','.dll' }; $text=@($all|Where-Object $isText); $self='tools\Check-Safety.ps1'
function Find($files,$rx){ foreach($f in $files){ $i=0; foreach($l in [IO.File]::ReadAllLines("$Root\$f")){ $i++; if($l -cmatch $rx){"${f}:$i"} } } }
T 'only known kinds of file' @($all|Where-Object{[IO.Path]::GetExtension($_) -notin $known -and -not $programs[$_]})
T 'program files are the listed ones' @($all|Where-Object{[IO.Path]::GetExtension($_) -in '.dll','.exe','.com','.scr','.msi','.bat','.cmd','.vbs','.js','.jar'}|Where-Object{$programs[$_] -ne (Get-FileHash -LiteralPath "$Root\$_" -Algorithm SHA256).Hash.ToLower()})
T 'no invisible or direction-changing characters' @(Find $text '[\u00AD\u034F\u061C\u115F\u1160\u17B4\u17B5\u180E\u200B-\u200F\u202A-\u202E\u2060-\u206F\u3164\uFE00-\uFE0F\uFFA0\uFFF9-\uFFFB]|\uDB40|[\x00-\x08\x0B\x0E-\x1F]')
T 'no hidden comments in the texts' @(Find @($text|Where-Object{$_ -like '*.md'}) '<!--')
$code=@($text|Where-Object{$_ -ne $self -and ($_ -match '\.(ps1|cs|py|csproj|yml|html)$' -or $_ -like 'hooks\*')})
T 'no encoded or hidden code' @(Find $code '(?i)-enc(odedcommand)?\s|FromBase64|Invoke-Expression|(?<!\.)\b(eval|exec)\(|\bpickle\b|\biex\b|Assembly\.Load\(|-WindowStyle\s+Hidden'; Find $text '[A-Za-z0-9+/]{200,}={0,2}')
# One line may: when the maintainer names their GitHub account, Set-Identity.ps1 asks GitHub for its public number.
$asks=@(Find @($code|Where-Object{$_ -eq 'tools\Set-Identity.ps1'}) '^(?!.*Invoke-RestMethod.*Invoke-RestMethod)(?!.*(WebClient|WebRequest|Invoke-Web|DownloadS|DownloadF|HttpClient)).*Invoke-RestMethod "https://api\.github\.com/users/\$User"')
T 'no code that connects to the internet' @(Find @($code|Where-Object{$_ -notlike '.github\*'}) '(?i)urllib|\brequests\b|http\.client|\bsocket\b|HttpClient|WebClient|WebRequest|Invoke-Rest|Invoke-Web|DownloadString|DownloadFile|Sockets|Start-BitsTransfer|\bcurl\b|\bwget\b|UnityWebRequest'|Where-Object{$_ -notin $asks})
$skill=[IO.File]::ReadAllText("$Root\SKILL.md"); $head=if($skill -match '(?s)^---\r?\n(.*?)\r?\n---'){$Matches[1]}else{''}
T 'the skill skips no permission prompt and runs nothing while loading' @(if($head -match '(?m)^(allowed-tools|hooks)\s*:'){"SKILL.md header: $($Matches[1])"}; if($skill -match '!`'){'SKILL.md: a command that runs while loading'}; $all|Where-Object{$_ -match '^\.claude|(^|\\)(settings(\.local)?|hooks|\.mcp)\.json$'})
T 'only listed web addresses' @(foreach($f in $text|Where-Object{$_ -ne $self}){ foreach($m in [regex]::Matches([IO.File]::ReadAllText("$Root\$f"),'https?://[^\s)"''>\]`]+')){ $u=$m.Value; if(-not ($sites|Where-Object{$u.StartsWith($_)})){"$f $u"} } })
T 'no songs, levels or packed files' @($all|Where-Object{$_ -match '\.(zip|7z|rar|dat|egg|ogg|wav|mp3|polish|bundle)$'})
if($script:bad){"$($script:bad) FOUND";exit 1}else{'CLEAN';exit 0}
