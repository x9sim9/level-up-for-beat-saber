# For the build on GitHub (build.yml): fetches the compiler and what the mod is compiled against. Everything is pinned to one version and checked before it is used.
# The game is not here. The reference files are public ones the Beat Saber community builds with: names and shapes of the game's code, without the code itself.
# None of it goes into the download. After a game update: new numbers here, and BS 1.47.0 below.
$ErrorActionPreference='Stop'; $ProgressPreference='SilentlyContinue'; $w=if($env:RUNNER_TEMP){"$env:RUNNER_TEMP\needs"}else{Join-Path $env:TEMP "lu-needs-$PID"}; New-Item -ItemType Directory -Force $w|Out-Null
Add-Type -AssemblyName System.IO.Compression.FileSystem; [Net.ServicePointManager]::SecurityProtocol=[Net.ServicePointManager]::SecurityProtocol -bor 3072
function Get-Zip($name,$url,$kind,$hash){ $f="$w\$name.zip"; (New-Object Net.WebClient).DownloadFile($url,$f); $is=(Get-FileHash -LiteralPath $f -Algorithm $kind).Hash.ToLower(); if($is -ne $hash){throw "$name is not the expected file: $is"}; [IO.Compression.ZipFile]::ExtractToDirectory($f,"$w\$name"); "GOT $name" }
Get-Zip 'dotnet' 'https://builds.dotnet.microsoft.com/dotnet/Sdk/6.0.400/dotnet-sdk-6.0.400-win-x64.zip' 'SHA512' '382d0ea5d78e18691a4e5789db174df1ee0d64062a7198793776db1b0857e303bd23d12008dd87d952fe8d5a4d3fd2eb58735a46db7c26b5b9e3fb51f3435c66'
Get-Zip 'bsipa' 'https://github.com/nike4613/BeatSaber-IPA-Reloaded/releases/download/4.3.8/BSIPA-net472-x64.zip' 'SHA256' '819f51fb1175153150098b83bd64010c0e23e47f478afa1d0ea3de03df7f9194'
Get-Zip 'bsml' 'https://github.com/monkeymanboy/BeatSaberMarkupLanguage/releases/download/v1.14.4/BeatSaberMarkupLanguage-v1.14.4+bs.1.45.1.zip' 'SHA256' '59c0a3228045a3d15ba34c990cac0cdd07fa4cdb4bd4e7bdc580b0255ded0a89'
# Beat Saber 1.47.0. The long number is the fingerprint of exactly these files.
$refs="$w\refs"; $commit='dfbd30ccbca0b7e799631bb1ee1632f4474b28c8'; git init -q $refs; git -C $refs fetch -q --depth 1 'https://github.com/nicoco007/BeatSaberReferenceAssemblies' $commit; if($LASTEXITCODE){throw 'the reference files could not be fetched'}
git -C $refs -c core.autocrlf=false checkout -q $commit; if($LASTEXITCODE){throw 'the reference files are not the expected ones'}
$game="$refs\Beat Saber"; New-Item -ItemType Directory -Force "$game\Libs","$game\Plugins"|Out-Null
Copy-Item "$w\bsipa\IPA\Data\Managed\IPA*.dll" "$game\Beat Saber_Data\Managed"; Copy-Item "$w\bsipa\IPA\Libs\0Harmony.dll" "$game\Libs"; Copy-Item "$w\bsml\Plugins\BSML.dll" "$game\Plugins"
if($env:GITHUB_ENV){ [IO.File]::AppendAllText($env:GITHUB_ENV,"BS_GAME=$game`nDOTNET_ROOT=$w\dotnet`nDOTNET_MULTILEVEL_LOOKUP=0`nDOTNET_CLI_TELEMETRY_OPTOUT=1`nDOTNET_NOLOGO=1`n"); [IO.File]::AppendAllText($env:GITHUB_PATH,"$w\dotnet`n") }
'READY to build'
