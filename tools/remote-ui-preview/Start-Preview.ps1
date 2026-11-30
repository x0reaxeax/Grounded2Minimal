# Mock Grounded2Minimal remote UI preview (no game required)
$root = $PSScriptRoot
$listener = New-Object System.Net.HttpListener
$port = 8766
$listener.Prefixes.Add("http://127.0.0.1:$port/")
try { $listener.Start() } catch {
  Write-Host "Failed to bind 127.0.0.1:$port - is something else using that port?"
  throw
}
Write-Host "Preview UI: http://127.0.0.1:$port/?t=PREVIEW"
Write-Host "Ctrl+C to stop"

$script:Ua = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36'
$script:IconCache = @{}

# Local pre-downloaded icons (fast path)
$script:IconMapPath = Join-Path $root "icon-file-map.json"
$script:IconDir = Join-Path $root "icons"
$script:IconFileMap = @{}
if (Test-Path $script:IconMapPath) {
  $obj = Get-Content $script:IconMapPath -Raw | ConvertFrom-Json
  $obj.PSObject.Properties | ForEach-Object { $script:IconFileMap[$_.Name] = $_.Value }
  Write-Host ("Loaded local icon map: {0} entries" -f $script:IconFileMap.Count)
}


function Read-Text($path) { [System.IO.File]::ReadAllText((Join-Path $root $path)) }
function Send-Response($ctx, $code, $ctype, $body, $extraHeaders = $null) {
  $bytes = if ($body -is [byte[]]) { $body } else { [System.Text.Encoding]::UTF8.GetBytes([string]$body) }
  $ctx.Response.StatusCode = $code
  $ctx.Response.ContentType = $ctype
  $ctx.Response.Headers["Access-Control-Allow-Origin"] = "*"
  $ctx.Response.Headers["Access-Control-Allow-Headers"] = "Content-Type, Authorization, X-G2M-Token"
  if ($extraHeaders) {
    foreach ($k in $extraHeaders.Keys) { $ctx.Response.Headers[$k] = [string]$extraHeaders[$k] }
  }
  $ctx.Response.ContentLength64 = $bytes.Length
  $ctx.Response.OutputStream.Write($bytes, 0, $bytes.Length)
  $ctx.Response.Close()
}

function Get-WikiImageUrl([string]$filename) {
  $md5 = [System.BitConverter]::ToString(
    [System.Security.Cryptography.MD5]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($filename))
  ).Replace('-', '').ToLower()
  $enc = [uri]::EscapeDataString($filename)
  return "https://static.wikia.nocookie.net/grounded9429/images/$($md5.Substring(0,1))/$($md5.Substring(0,2))/$enc/revision/latest"
}

$script:WikiAliases = @{
  'Blueberry Chunk' = 'Berry Chunk'
  'Lingonberry Chunk' = 'Berry'
  'Ant' = 'Red Worker Ant'
  'Ant Club' = 'Red Ant Club'
  'Mite' = 'Lawn Mite'
  'Lawn Mite' = 'Lawn Mite'
  'Spider' = 'Orb Weaver'
  'Dew Drop (special)' = 'Dew Drop'
  'Subject V' = 'Infected Broodmother'
  'Wooly Aphid' = 'Woolly Aphid'
  'Woolly Aphid' = 'Woolly Aphid'
  'Termite Nymph' = 'Termite Worker'
  'Termite' = 'Termite Worker'
  'Small Snail' = 'Baby Garden Snail'
  'Baby Garden Snail' = 'Baby Garden Snail'
  'Snail' = 'Garden Snail'
  'Centipede Mob' = 'Skritch'
  'Skritch' = 'Skritch'
  'Bombardier' = 'Bombardier Beetle'
  'Green Mantis' = 'Praying Mantis Nymph'
  'Scorpling' = 'Northern Scorpling'
  'Spider Orb' = 'Orb Weaver'
  'Spider Orb Jr' = 'Orb Weaver Jr'
  'Cockroach Adult' = 'Cockroach'
  'Accessory Broodmother' = 'Broodmother Trinket'
  'Accessory Mantis' = 'Mantis Trinket'
  'Accessory Wasp Queen' = 'Wasp Queen Trinket'
  'Accessory Steal' = 'Sticky Fingers'
  'Accessory Bow Quick Charge' = 'Fancy Fletching'
  'Accessory Charged Chill' = 'Shivering Scale'
  'Accessory Mantis Low Life Crit' = 'Cleaving Claw'
  'Accessory Tarantula Leech' = 'Nightstalker Fangs'
  'Spear Tarantula' = "Axl's Talon"
  'Bow Cricket' = 'Cricket Lute Bow'
  'Warhammer Spicy Unique' = 'Boom Stick'
  'Chest Cockroach' = 'Roach Chestplate'
  'Legs Cockroach' = 'Roach Greaves'
  'Chest Snail' = 'Snail Shell Plastron'
  'Legs Tarantula' = 'Nightstalker Greaves'
  'Chest Ant Black' = 'Black Ant Arm Guards'
  'Chest Snake' = 'Serpent Mail'
  'Smoothie Scorpidote+' = 'Chunky Scorpidote'
  'Bomb Heal' = 'Healbomb'
  'Hitmango Punch-O' = 'Peach Fuzz Punch-O'
}

function Get-SearchQueries([string]$label) {
  $clean = [regex]::Replace([string]$label, '\s*\(.*?\)\s*', ' ').Trim()
  $clean = [regex]::Replace($clean, '\s+', ' ')
  $qs = New-Object System.Collections.Generic.List[string]
  foreach ($n in @($script:WikiAliases[$label], $script:WikiAliases[$clean], $clean, $label)) {
    if ($n -and -not $qs.Contains($n)) { [void]$qs.Add($n) }
  }
  if ($clean -match '^Accessory\s+(.+)$') {
    $rest = $Matches[1]
    foreach ($n in @("$rest Trinket", "$rest Charm", $rest)) {
      if (-not $qs.Contains($n)) { [void]$qs.Add($n) }
    }
  }
  if ($clean -match 'Ant' -and $clean -notmatch 'Red|Black|Fire') {
    $red = 'Red ' + $clean
    if (-not $qs.Contains($red)) { [void]$qs.Add($red) }
  }
  return @($qs)
}

function Get-WikiCandidates([string]$label) {
  $files = New-Object System.Collections.Generic.List[string]
  foreach ($n in (Get-SearchQueries $label)) {
    $base = ($n -replace '\s+', '_')
    foreach ($ext in @('.png', '.jpg', '.jpeg', '.webp')) {
      $f = $base + $ext
      if (-not $files.Contains($f)) { [void]$files.Add($f) }
    }
  }
  return @($files)
}

function Score-WikiFile([string]$query, [string]$fileTitle) {
  $name = ($fileTitle -replace '^File:', '')
  $base = [IO.Path]::GetFileNameWithoutExtension($name)
  $q = $query.ToLower()
  $b = $base.ToLower() -replace '_',' '
  if ($b -eq $q) { return 100 }
  if ($b -match '^(icon|gallery|creaturecard|creaturecardgold|stuffed|orc)\b') { return -50 }
  if ($b.StartsWith('-')) { return -50 }
  $score = 0
  if ($b -eq ($q -replace ' ','_')) { $score += 80 }
  if ($b.Contains($q)) { $score += 40 }
  foreach ($part in ($q -split '\s+')) {
    if ($part.Length -ge 3 -and $b.Contains($part)) { $score += 8 }
  }
  if ($name -match '\.(png|webp)$') { $score += 5 }
  return $score
}

function Search-WikiFiles([string]$query) {
  $api = "https://grounded.fandom.com/api.php?action=query&list=search&srnamespace=6&srlimit=12&srsearch=$([uri]::EscapeDataString($query))&format=json"
  try {
    $s = Invoke-RestMethod -Uri $api -Headers @{ 'User-Agent' = $script:Ua } -TimeoutSec 12
  } catch { return @() }
  $ranked = foreach ($hit in @($s.query.search)) {
    if ($hit.title -notmatch '^File:.+\.(png|jpg|jpeg|webp)$') { continue }
    $score = Score-WikiFile $query $hit.title
    if ($score -lt 20) { continue }
    [PSCustomObject]@{ File = ($hit.title -replace '^File:',''); Score = $score }
  }
  return @($ranked | Sort-Object Score -Descending | Select-Object -ExpandProperty File -Unique)
}

function Fetch-CdnImage([string]$filename) {
  # Prefer grounded.wiki.gg (has Grounded 2 art at /images/Name.png), then Fandom CDN.
  $candidates = @(
    @{ Url = "https://grounded.wiki.gg/images/$filename"; Referer = 'https://grounded.wiki.gg/' },
    @{ Url = (Get-WikiImageUrl $filename); Referer = 'https://grounded.fandom.com/' }
  )
  foreach ($c in $candidates) {
    try {
      $resp = Invoke-WebRequest -Uri $c.Url -Headers @{
        'User-Agent' = $script:Ua
        'Referer' = $c.Referer
        'Accept' = 'image/avif,image/webp,image/apng,image/*,*/*;q=0.8'
      } -UseBasicParsing -TimeoutSec 12
      if ($resp.StatusCode -ge 200 -and $resp.StatusCode -lt 300 -and $resp.Content.Length -gt 64) {
        $ctype = $resp.Headers['Content-Type']
        if (-not $ctype) { $ctype = 'image/png' }
        return @{ Bytes = $resp.Content; ContentType = [string]$ctype; File = $filename }
      }
    } catch {}
  }
  return $null
}

function Get-WikiImageBytes([string]$label) {
  if ($script:IconCache.ContainsKey($label)) {
    return $script:IconCache[$label]
  }

  # Fast path: prebuilt local icon cache
  if ($script:IconFileMap.ContainsKey($label) -and $script:IconFileMap[$label]) {
    $file = [string]$script:IconFileMap[$label]
    $pathImg = Join-Path $script:IconDir $file
    if (Test-Path $pathImg) {
      $bytes = [IO.File]::ReadAllBytes($pathImg)
      $ext = [IO.Path]::GetExtension($file).ToLowerInvariant()
      $ctype = switch ($ext) { '.jpg' { 'image/jpeg' } '.jpeg' { 'image/jpeg' } '.webp' { 'image/webp' } default { 'image/png' } }
      $img = @{ Bytes = $bytes; ContentType = $ctype; File = $file }
      $script:IconCache[$label] = $img
      return $img
    }
  }
  foreach ($file in (Get-WikiCandidates $label)) {
    $img = Fetch-CdnImage $file
    if ($img) {
      # Persist newly found icons into local cache for next run
      try {
        $safe = ($img.File -replace '[^\w\.-]', '_')
        $out = Join-Path $script:IconDir $safe
        if (-not (Test-Path $out)) { [IO.File]::WriteAllBytes($out, $img.Bytes) }
        $script:IconFileMap[$label] = $safe
        $script:IconFileMap | ConvertTo-Json -Compress | Set-Content $script:IconMapPath -Encoding utf8
      } catch {}
      $script:IconCache[$label] = $img
      return $img
    }
  }

  foreach ($q in (Get-SearchQueries $label)) {
    foreach ($file in (Search-WikiFiles $q)) {
      $img = Fetch-CdnImage $file
      if ($img) { $script:IconCache[$label] = $img; return $img }
    }
  }

  $script:IconCache[$label] = $null
  return $null
}

# 1x1 transparent PNG so missing icons don't spam the browser console with 404s
$script:EmptyPng = [Convert]::FromBase64String('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO5W2fQAAAAASUVORK5CYII=')

while ($listener.IsListening) {
  $ctx = $listener.GetContext()
  $path = $ctx.Request.Url.AbsolutePath
  $method = $ctx.Request.HttpMethod
  if ($method -eq "OPTIONS") { Send-Response $ctx 204 "text/plain" ""; continue }
  try {
    if ($path -eq "/" -or $path -eq "/index.html") { Send-Response $ctx 200 "text/html; charset=utf-8" (Read-Text "index.html"); continue }
    if ($path -eq "/api/catalog") { Send-Response $ctx 200 "application/json" (Read-Text "catalog.json"); continue }
    if ($path -eq "/api/items") { Send-Response $ctx 200 "application/json" (Read-Text "items.json"); continue }
    if ($path -eq "/api/classes") { Send-Response $ctx 200 "application/json" (Read-Text "classes.json"); continue }
    if ($path -eq "/api/wiki-icon") {
      $name = $ctx.Request.QueryString["name"]
      $img = Get-WikiImageBytes $name
      if ($null -eq $img) {
        Send-Response $ctx 200 "image/png" $script:EmptyPng @{ 'Cache-Control'='public, max-age=300'; 'X-G2M-Icon'='missing' }
        continue
      }
      Send-Response $ctx 200 $img.ContentType $img.Bytes @{ 'Cache-Control'='public, max-age=86400'; 'X-G2M-Icon'='ok'; 'X-G2M-Icon-File'=$img.File }
      continue
    }
    if ($path -eq "/api/status") {
      Send-Response $ctx 200 "application/json" '{"ok":true,"running":true,"host":true,"port":8766,"settings":{"globalCheatMode":false,"buildAnywhere":false,"handyGnat":false,"autoCompleteBuildings":false,"buildingIntegrity":true,"godMode":false,"infiniteStamina":false}}'
      continue
    }
    if ($path -eq "/api/players") {
      Send-Response $ctx 200 "application/json" '{"ok":true,"players":[{"id":0,"name":"Preview Player","host":true}]}'
      continue
    }
    if ($path -eq "/api/cheats") {
      Send-Response $ctx 200 "application/json" '{"ok":true,"cheats":[{"id":"AddWhiteMolars","label":"Add 1 White Molar"},{"id":"AddGoldMolars","label":"Add 1 Gold Molar"},{"id":"AddRawScience","label":"Add 1000 Raw Science"},{"id":"ToggleGod","label":"Toggle God Mode"},{"id":"ToggleStamina","label":"Toggle Inf Stamina"},{"id":"UnlockAllRecipes","label":"Unlock All Recipes"},{"id":"BuildAllBuildings","label":"Build All Structures"}]}'
      continue
    }
    if ($path -eq "/api/tables") { Send-Response $ctx 200 "application/json" '{"ok":true,"tables":[{"name":"Table_AllItems","count":900}]}'; continue }
    if ($method -eq "POST" -and $path -match "^/api/(spawn|summon|cheat|settings)$") {
      Send-Response $ctx 200 "application/json" '{"ok":true,"preview":true}'
      continue
    }
    Send-Response $ctx 404 "application/json" '{"ok":false,"error":"Not found"}'
  } catch {
    try { Send-Response $ctx 500 "application/json" ('{"ok":false,"error":"' + ($_.Exception.Message -replace '"','') + '"}') } catch {}
  }
}
