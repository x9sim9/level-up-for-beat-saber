# Prints the Beat Saber folder: -Game, then the BS_GAME variable, then every Steam library on this PC.
param([string]$Game)
$try=@($Game,$env:BS_GAME)|Where-Object{$_}
if(-not $try){ $steam=@((Get-ItemProperty 'HKCU:\Software\Valve\Steam' -EA SilentlyContinue).SteamPath,(Get-ItemProperty 'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam' -EA SilentlyContinue).InstallPath)|Where-Object{$_}|ForEach-Object{$_ -replace '/','\'}|Select-Object -Unique
  $lib=foreach($s in $steam){ $s; $v="$s\steamapps\libraryfolders.vdf"; if(Test-Path -LiteralPath $v){ [regex]::Matches([IO.File]::ReadAllText($v),'"path"\s+"([^"]+)"')|ForEach-Object{$_.Groups[1].Value -replace '\\\\','\'} } }
  $try=@($lib|Select-Object -Unique|ForEach-Object{"$_\steamapps\common\Beat Saber"}) }
$hit=$try|Where-Object{Test-Path -LiteralPath "$_\Beat Saber_Data"}|Select-Object -First 1
if(-not $hit){throw 'Beat Saber was not found. Give its folder with -Game, or set the BS_GAME variable.'}; $hit
