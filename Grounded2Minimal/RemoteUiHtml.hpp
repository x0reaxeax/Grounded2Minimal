#pragma once
// Fallback page when remote-web cannot be resolved next to the DLL / repo.
// Normal inject path serves editable remote-web from disk (see HttpRemote.cpp).

namespace RemoteUiHtml {
constexpr const char* kIndexHtml =
R"HTML(<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8"/>
<meta name="viewport" content="width=device-width, initial-scale=1"/>
<title>Grounded 2 Remote API</title>
<style>
body{font-family:Segoe UI,sans-serif;background:#142016;color:#eef5ea;margin:0;padding:24px;line-height:1.45}
a{color:#d2b36a} code{background:#1f2c20;padding:.1rem .35rem;border-radius:6px}
.card{max-width:40rem;background:#1f2c20;border:1px solid #355039;border-radius:14px;padding:18px}
h1{margin:0 0 .4rem;font-size:1.35rem} p{color:#9aaf96;margin:.4rem 0 1rem}
li{margin:.35rem 0}
</style>
</head>
<body>
<div class="card">
  <h1>Grounded 2 Remote API</h1>
  <p>The editable UI folder was not found. This host is serving the JSON API only.</p>
  <ul>
    <li>Keep <code>remote-web\index.html</code> next to <code>Grounded2Minimal.dll</code> (release package layout)</li>
    <li>Or develop from the repo so <code>tools\remote-web</code> can be auto-discovered</li>
    <li>Then reopen <code>http://HOST:PORT/?t=TOKEN</code> from the console</li>
  </ul>
  <p>Endpoints: <code>/api/status</code> <code>/api/catalog</code> <code>/api/items</code> <code>/api/classes</code> <code>/api/spawn</code> <code>/api/summon</code> <code>/api/cheat</code> <code>/api/settings</code></p>
</div>
</body>
</html>)HTML"
;

} // namespace RemoteUiHtml
