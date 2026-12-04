param(
  [int]$Port = 5500
)

$root = $PSScriptRoot

$mime = @{
  '.html' = 'text/html; charset=utf-8'
  '.js'   = 'application/javascript; charset=utf-8'
  '.css'  = 'text/css; charset=utf-8'
  '.json' = 'application/json; charset=utf-8'
  '.csv'  = 'text/csv; charset=utf-8'
  '.png'  = 'image/png'
  '.jpg'  = 'image/jpeg'
  '.jpeg' = 'image/jpeg'
  '.webp' = 'image/webp'
  '.svg'  = 'image/svg+xml'
  '.ico'  = 'image/x-icon'
  '.md'   = 'text/markdown; charset=utf-8'
  '.map'  = 'application/json'
}

# Stop anything already bound to this port (best-effort).
Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue |
  ForEach-Object { Stop-Process -Id $_.OwningProcess -Force -ErrorAction SilentlyContinue }

# TcpListener on 0.0.0.0 so phones on the same Wi-Fi can connect (HttpListener localhost-only cannot).
$listener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Any, $Port)
try {
  $listener.Start()
} catch {
  Write-Host "Failed to bind 0.0.0.0:$Port"
  Write-Host $_.Exception.Message
  Write-Host "Try: .\serve.ps1 -Port 5501"
  exit 1
}

$lanIps = @(Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
  Where-Object { $_.IPAddress -notlike '127.*' -and $_.PrefixOrigin -ne 'WellKnown' } |
  Select-Object -ExpandProperty IPAddress -Unique)

Write-Host "Serving $root on all interfaces (port $Port)"
Write-Host "PC:       http://localhost:$Port/?offline=1"
if ($lanIps.Count -gt 0) {
  $phoneIp = $lanIps[0]
  Write-Host "Phone UI: http://${phoneIp}:$Port/?api=http://${phoneIp}:8765&t=TOKEN"
  foreach ($ip in $lanIps) {
    if ($ip -ne $phoneIp) {
      Write-Host "Also:     http://${ip}:$Port/?api=http://${ip}:8765&t=TOKEN"
    }
  }
  Write-Host "Same Wi-Fi required. Allow port $Port in Windows Firewall if the phone cannot connect."
} else {
  Write-Host "No LAN IPv4 found - phone access will not work."
}
Write-Host "Ctrl+C to stop"
if (Get-Command Start-Process -ErrorAction SilentlyContinue) {
  Start-Process "http://localhost:$Port/?offline=1"
}

function Send-Response([System.Net.Sockets.NetworkStream]$stream, [int]$status, [string]$reason, [string]$contentType, [byte[]]$body) {
  $header = "HTTP/1.1 $status $reason`r`nContent-Type: $contentType`r`nContent-Length: $($body.Length)`r`nConnection: close`r`nAccess-Control-Allow-Origin: *`r`n`r`n"
  $headerBytes = [Text.Encoding]::UTF8.GetBytes($header)
  $stream.Write($headerBytes, 0, $headerBytes.Length)
  if ($body.Length -gt 0) { $stream.Write($body, 0, $body.Length) }
}

try {
  while ($true) {
    $client = $listener.AcceptTcpClient()
    try {
      $stream = $client.GetStream()
      $stream.ReadTimeout = 5000
      $buffer = New-Object byte[] 8192
      $read = $stream.Read($buffer, 0, $buffer.Length)
      if ($read -le 0) { continue }
      $reqText = [Text.Encoding]::UTF8.GetString($buffer, 0, $read)
      $firstLine = ($reqText -split "`r`n")[0]
      if ($firstLine -notmatch '^(GET|HEAD)\s+(\S+)') {
        Send-Response $stream 405 'Method Not Allowed' 'text/plain; charset=utf-8' ([Text.Encoding]::UTF8.GetBytes('Method not allowed'))
        continue
      }
      $rawPath = $Matches[2]
      $pathOnly = ($rawPath -split '\?', 2)[0]
      $path = [Uri]::UnescapeDataString($pathOnly.TrimStart('/'))
      if ([string]::IsNullOrWhiteSpace($path) -or $path.EndsWith('/')) {
        $path = if ($path) { $path + 'index.html' } else { 'index.html' }
      }
      $full = [IO.Path]::GetFullPath((Join-Path $root $path.Replace('/', [IO.Path]::DirectorySeparatorChar)))
      if (-not $full.StartsWith($root, [StringComparison]::OrdinalIgnoreCase)) {
        Send-Response $stream 403 'Forbidden' 'text/plain; charset=utf-8' ([Text.Encoding]::UTF8.GetBytes('Forbidden'))
      } elseif (-not (Test-Path -LiteralPath $full -PathType Leaf)) {
        Send-Response $stream 404 'Not Found' 'text/plain; charset=utf-8' ([Text.Encoding]::UTF8.GetBytes('Not found: ' + $path))
      } else {
        $ext = [IO.Path]::GetExtension($full).ToLowerInvariant()
        $contentType = if ($mime.ContainsKey($ext)) { $mime[$ext] } else { 'application/octet-stream' }
        $bytes = [IO.File]::ReadAllBytes($full)
        Send-Response $stream 200 'OK' $contentType $bytes
      }
    } catch {
      # ignore per-request errors
    } finally {
      try { $client.Close() } catch {}
    }
  }
} finally {
  try { $listener.Stop() } catch {}
}
