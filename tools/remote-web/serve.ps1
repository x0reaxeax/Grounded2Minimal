param(
  [int]$Port = 5500
)

$root = $PSScriptRoot
$prefix = "http://localhost:$Port/"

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

$listener = [System.Net.HttpListener]::new()
$listener.Prefixes.Add($prefix)
try {
  $listener.Start()
} catch {
  Write-Host "Failed to bind $prefix"
  Write-Host $_.Exception.Message
  Write-Host "Try: .\serve.ps1 -Port 5501"
  exit 1
}

Write-Host "Serving $root"
Write-Host "Offline:  http://localhost:$Port/?offline=1"
Write-Host "Live:     http://localhost:$Port/?api=http://HOST:8765&t=TOKEN"
Write-Host "Ctrl+C to stop"
if (Get-Command Start-Process -ErrorAction SilentlyContinue) {
  Start-Process "http://localhost:$Port/?offline=1"
}

while ($listener.IsListening) {
  $ctx = $listener.GetContext()
  $req = $ctx.Request
  $res = $ctx.Response
  try {
    $path = [Uri]::UnescapeDataString($req.Url.AbsolutePath.TrimStart('/'))
    if ([string]::IsNullOrWhiteSpace($path) -or $path.EndsWith('/')) {
      $path = if ($path) { $path + 'index.html' } else { 'index.html' }
    }
    $full = [IO.Path]::GetFullPath((Join-Path $root $path.Replace('/', [IO.Path]::DirectorySeparatorChar)))
    if (-not $full.StartsWith($root, [StringComparison]::OrdinalIgnoreCase)) {
      $res.StatusCode = 403
      $buf = [Text.Encoding]::UTF8.GetBytes('Forbidden')
      $res.OutputStream.Write($buf, 0, $buf.Length)
    } elseif (-not (Test-Path -LiteralPath $full -PathType Leaf)) {
      $res.StatusCode = 404
      $buf = [Text.Encoding]::UTF8.GetBytes('Not found: ' + $path)
      $res.ContentType = 'text/plain; charset=utf-8'
      $res.OutputStream.Write($buf, 0, $buf.Length)
    } else {
      $ext = [IO.Path]::GetExtension($full).ToLowerInvariant()
      $res.ContentType = if ($mime.ContainsKey($ext)) { $mime[$ext] } else { 'application/octet-stream' }
      $bytes = [IO.File]::ReadAllBytes($full)
      $res.ContentLength64 = $bytes.LongLength
      $res.OutputStream.Write($bytes, 0, $bytes.Length)
    }
  } catch {
    try {
      $res.StatusCode = 500
      $buf = [Text.Encoding]::UTF8.GetBytes($_.Exception.Message)
      $res.OutputStream.Write($buf, 0, $buf.Length)
    } catch {}
  } finally {
    try { $res.OutputStream.Close() } catch {}
  }
}
