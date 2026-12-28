<# Puts one released version on its Nexus Mods page: the file, the changelog, the summary and the page text. Runs on GitHub (release.yml), through the official Nexus interface.
   The page itself is made once by the owner. It finds everything else from "nexusPage" in publish\mod.json. Safe to run again: a version that is there already is not sent twice.
   -Version 1.2.0 -Files <folder with the zips and SHA256SUMS.txt>    The key comes from NEXUSMODS_API_KEY and is never printed. #>
param([Parameter(Mandatory)][string]$Version,[Parameter(Mandatory)][string]$Files)
$ErrorActionPreference='Stop'; $root=(Resolve-Path "$PSScriptRoot/..").Path; $utf=New-Object Text.UTF8Encoding($false)
$base=if($env:NEXUSMODS_API_BASE){$env:NEXUSMODS_API_BASE.TrimEnd('/')}else{'https://api.nexusmods.com/v3'}; $key="$env:NEXUSMODS_API_KEY".Trim()
$wait=if($env:NEXUS_TEST_WAIT){[int]$env:NEXUS_TEST_WAIT}else{3000}; $big=if($env:NEXUS_TEST_BIG){[long]$env:NEXUS_TEST_BIG}else{100MB}
if(-not $key){'STOPPED: add the secret NEXUSMODS_API_KEY to the environment nexus on GitHub.';exit 1}
Add-Type -AssemblyName System.Net.Http; [Net.ServicePointManager]::SecurityProtocol=[Net.ServicePointManager]::SecurityProtocol -bor 3072
$http=New-Object Net.Http.HttpClient; $http.Timeout=[TimeSpan]::FromMinutes(30)
function Send($method,$url,[byte[]]$body,$type,$head,[switch]$Nexus){
  $q=New-Object Net.Http.HttpRequestMessage((New-Object Net.Http.HttpMethod($method)),$url)
  if($Nexus){ foreach($h in @('apikey',$key),@('Application-Name','publish-mod'),@('Application-Version','1.0'),@('User-Agent','publish-mod/1.0')){ $null=$q.Headers.TryAddWithoutValidation($h[0],$h[1]) } }
  if($null -ne $body){ $q.Content=New-Object Net.Http.ByteArrayContent(,$body); if($type){$null=$q.Content.Headers.TryAddWithoutValidation('Content-Type',$type)}; if($head){foreach($k in $head.Keys){$null=$q.Content.Headers.TryAddWithoutValidation($k,$head[$k])}} }
  $a=$http.SendAsync($q).GetAwaiter().GetResult(); $t=$a.Content.ReadAsStringAsync().GetAwaiter().GetResult()
  if(-not $a.IsSuccessStatusCode){ $why=try{($t|ConvertFrom-Json).detail}catch{''}; if(-not $why -and $t){$why=$t.Substring(0,[Math]::Min(300,$t.Length))}; throw "Nexus answered $([int]$a.StatusCode) to $method $(([Uri]$url).AbsolutePath): $why" }
  [pscustomobject]@{Text=$t;Answer=$a} }
function Api($method,$path,$data){ $b=if($null -ne $data){$utf.GetBytes(($data|ConvertTo-Json -Compress))}; $r=Send $method "$base$path" $b 'application/json' $null -Nexus; if($r.Text){($r.Text|ConvertFrom-Json).data} }
function Upload($file){
  $name=Split-Path $file -Leaf; $size=(Get-Item -LiteralPath $file).Length
  if($size -le $big){
    $md5=(Get-FileHash -LiteralPath $file -Algorithm MD5).Hash.ToLower(); $raw=[byte[]]@(for($i=0;$i -lt 32;$i+=2){[Convert]::ToByte($md5.Substring($i,2),16)})
    $u=Api POST '/uploads' @{size_bytes=$size;filename=$name;md5=$md5}
    $null=Send PUT $u.presigned_url ([IO.File]::ReadAllBytes($file)) 'application/octet-stream' @{'Content-Disposition'="attachment; filename=`"$name`"";'Content-MD5'=[Convert]::ToBase64String($raw)}
  }else{
    $u=Api POST '/uploads/multipart' @{size_bytes=$size;filename=$name}; $in=[IO.File]::OpenRead($file); $n=0; $xml=''
    try{ foreach($part in $u.part_presigned_urls){ $n++; $buf=New-Object byte[] ([Math]::Min([long]$u.part_size_bytes,$size-$in.Position)); $at=0; while($at -lt $buf.Length){$at+=$in.Read($buf,$at,$buf.Length-$at)}
      $r=Send PUT $part $buf 'application/octet-stream' $null; $tag="$($r.Answer.Headers.ETag)".Trim('"'); if(-not $tag){throw "part $n was not confirmed"}; $xml+="<Part><PartNumber>$n</PartNumber><ETag>$tag</ETag></Part>" }
      if($in.Position -ne $size){throw 'Nexus asked for fewer parts than the file has'} }finally{$in.Dispose()}
    $null=Send POST $u.complete_presigned_url ($utf.GetBytes("<CompleteMultipartUpload>$xml</CompleteMultipartUpload>")) 'application/xml' $null }
  $null=Api POST "/uploads/$($u.id)/finalise"
  for($i=0;$i -lt 100;$i++){ if((Api GET "/uploads/$($u.id)").state -eq 'available'){return $u.id}; Start-Sleep -Milliseconds $wait }; throw 'Nexus did not finish processing the file' }

try{
  $mod=[IO.File]::ReadAllText("$root/publish/mod.json")|ConvertFrom-Json
  if($mod.version -ne $Version){throw "mod.json says $($mod.version), not $Version"}
  $log=[IO.File]::ReadAllText("$root/CHANGELOG.md").Replace("`r",''); $changes=[regex]::Match($log,"(?ms)^## \[$([regex]::Escape($Version))\][^\n]*\n(.*?)(?=^## |\z)").Groups[1].Value.Trim(); if(-not $changes){throw "CHANGELOG.md has no section for $Version"}
  $sums=@{}; foreach($l in [IO.File]::ReadAllLines("$Files/SHA256SUMS.txt")){ $h,$n=$l -split '  ',2; if($n){$sums[$n.Trim()]=$h} }
  $linked=@($mod.packages|Where-Object{$_.nexusPage}); if(-not $linked){'NOTHING TO DO: no package has a nexusPage in mod.json.';exit 0}
  foreach($g in $linked|Group-Object nexusPage){
    $m=[regex]::Match($g.Name,'^https://www\.nexusmods\.com/(?:games/)?([a-z0-9]+)/mods/(\d+)$'); if(-not $m.Success){throw "$($g.Name) is not the address of a Nexus page"}
    $page=Api GET "/games/$($m.Groups[1].Value)/mods/$($m.Groups[2].Value)"
    # A wrong number would put the file on another mod's page: the name has to be ours.
    if(($page.name -replace '[^\p{L}\p{N}]','') -ne ($mod.name -replace '[^\p{L}\p{N}]','')){throw "the page is called '$($page.name)', and the mod '$($mod.name)'. Check nexusPage in mod.json"}
    $there=@((Api GET "/mods/$($page.id)/files").mod_files|Where-Object{$_}); $new=0
    foreach($p in $g.Group){
      $zip="$($p.name)-$Version.zip"; $path="$Files/$zip"; if(-not(Test-Path -LiteralPath $path)){throw "$zip is not in the release"}; if((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLower() -ne $sums[$zip]){throw "$zip is not the file that was tested"}
      $mine=@($there|Where-Object{$_.name -eq $p.name}); if(-not $mine -and $g.Count -eq 1 -and $there.Count -eq 1){$mine=$there}
      if($mine.Count -gt 1 -or (-not $mine -and $g.Count -eq 1 -and $there.Count -gt 1)){throw "the page has several files and it is not clear which one is $($p.name). Give one of them exactly that name on Nexus"}
      if($mine -and @((Api GET "/mod-files/$($mine[0].id)/versions").versions|Where-Object{$_.version -eq $Version})){"THERE ALREADY: $($p.name) $Version";continue}
      $send=@{upload_id=(Upload $path);name=$p.name;version=$Version;file_category=$(if($p.category){$p.category}else{'main'});allow_mod_manager_download=$true;update_mod_version=$true}
      if($mine){ $send.archive_existing_file=$true; $null=Api POST "/mod-files/$($mine[0].id)/versions" $send; "NEW VERSION: $($p.name) $Version" }
      else{ $send.mod_id="$($page.id)"; $send.primary_mod_manager_download=$false; $send.show_requirements_pop_up=$true; $null=Api POST '/mod-files' $send; "FIRST FILE: $($p.name) $Version" }
      $new++ }
    # Before the page text: a run that stops later is run again, and then the file is there already. Adding it twice would show it twice.
    $seen=$true; $has=@(try{(Api GET "/mods/$($page.id)/changelogs?page_size=100")|ForEach-Object{$_.version}}catch{$seen=$false})
    if($Version -in $has){"CHANGELOG: $Version is there already"}elseif($new -or $seen){ $null=Api POST "/mods/$($page.id)/changelogs" @{version=$Version;changelog=$changes}; 'CHANGELOG: added' }else{"NOTE: it cannot be seen whether the changelog of $Version is on the page. Look there."}
    $null=Api PATCH "/mods/$($page.id)" @{summary=$mod.summary;description=[IO.File]::ReadAllText("$root/publish/nexus-page.txt").Replace("`r",'').Trim()}; 'PAGE: summary and text are the ones in the project'
    # Nexus scans each file. A quarantined one stands on the page, but nobody can download it.
    foreach($p in $g.Group){ $scan=''
      for($i=0;$i -lt 60;$i++){ $f=@((Api GET "/mods/$($page.id)/files").mod_files|Where-Object{$_}); $m1=@($f|Where-Object{$_.name -eq $p.name}); if(-not $m1 -and $f.Count -eq 1){$m1=$f}; if(-not $m1){break}
        $scan="$(@((Api GET "/mod-files/$($m1[0].id)/versions").versions|Where-Object{$_.version -eq $Version})[0].security_scan_status)"; if($scan -ne 'pending'){break}; Start-Sleep -Milliseconds $wait }
      if($scan -eq 'quarantined'){"QUARANTINED: $($p.name) $Version. Nobody can download it until Nexus has reviewed it. The owner asks for that by e-mail (ref\nexus.md in the skill)."}elseif($scan -eq 'cleared'){"SCAN: $($p.name) $Version is cleared"}else{"NOTE: the scan of $($p.name) $Version says $(if($scan){$scan}else{'nothing yet'}). Look at the page later."} }
    "DONE: $($g.Name) ($($page.status))"; if($page.status -ne 'published'){"NOTE: the page is $($page.status -replace '_',' '), so players cannot see it. Publish it there once the owner has agreed."} }
}catch{ $e=$_.Exception; while($e.InnerException){$e=$e.InnerException}; "STOPPED: $($e.Message)".Replace($key,'(key)'); exit 1 }
exit 0
