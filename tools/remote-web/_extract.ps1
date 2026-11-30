$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent | Split-Path -Parent
# PSScriptRoot = .../tools/remote-web → repo root is parent of tools
$root = Split-Path $PSScriptRoot -Parent
$root = Split-Path $root -Parent
if (-not (Test-Path (Join-Path $root 'Grounded2Minimal\RemoteUiHtml.hpp'))) {
  $root = 'c:\Users\nathe\OneDrive\Documents\Github\Grounded2Minimal'
}
$hpp = Get-Content (Join-Path $root 'Grounded2Minimal\RemoteUiHtml.hpp') -Raw
$m = [regex]::Match($hpp, 'R"HTML\(([\s\S]*)\)HTML"')
if (-not $m.Success) { throw 'HTML not found in RemoteUiHtml.hpp' }
$html = $m.Groups[1].Value

$oldBoot = @'
const params = new URLSearchParams(location.search);
let token = params.get('t') || params.get('token') || localStorage.getItem('g2m_token') || '';
if (token) localStorage.setItem('g2m_token', token);
'@

$newBoot = @'
const params = new URLSearchParams(location.search);
let token = params.get('t') || params.get('token') || localStorage.getItem('g2m_token') || '';
if (token) localStorage.setItem('g2m_token', token);

// Standalone mode: point at the injected DLL API, or run fully offline from data/inventory.json
let apiBase = (params.get('api') || localStorage.getItem('g2m_api') || '').replace(/\/$/, '');
if (apiBase) localStorage.setItem('g2m_api', apiBase);
let offlineMode = params.get('offline') === '1' || params.get('offline') === 'true' || localStorage.getItem('g2m_offline') === '1';
let inventoryCache = null;

async function loadInventory() {
  if (inventoryCache) return inventoryCache;
  const res = await fetch('data/inventory.json');
  if (!res.ok) throw new Error('Failed to load data/inventory.json');
  inventoryCache = await res.json();
  return inventoryCache;
}

function resolveIconUrl(id, label) {
  const inv = inventoryCache;
  const mapped = inv && inv.icons && inv.icons[id];
  if (mapped) {
    if (/^https?:\/\//i.test(mapped)) return mapped;
    return 'https://static.metaforge.app/grounded2/icons/items/' + mapped;
  }
  if (label) {
    const file = String(label).replace(/\s+/g, '_').replace(/[?"']/g, '') + '.png';
    return 'https://grounded.wiki.gg/images/' + encodeURIComponent(file);
  }
  return '';
}
'@

$html2 = $html.Replace($oldBoot, $newBoot)
if ($html2 -eq $html) { throw 'Failed to patch boot script' }

$html2 = $html2.Replace(
  "async function api(path, opts={}) {`r`n  const res = await fetch(withToken(path), { ...opts, headers: { ...authHeaders(), ...(opts.headers||{}) } });",
  "function apiUrl(path) {`r`n  if (!apiBase) return path;`r`n  if (/^https?:\/\//i.test(path)) return path;`r`n  return apiBase + path;`r`n}`r`nasync function api(path, opts={}) {`r`n  if (offlineMode) return mockApi(path, opts);`r`n  const res = await fetch(withToken(apiUrl(path)), { ...opts, headers: { ...authHeaders(), ...(opts.headers||{}) } });"
)
# also try LF-only
if ($html2 -eq $html.Replace($oldBoot, $newBoot) -or ($html2 -notmatch 'function apiUrl')) {
  $html2 = $html2.Replace(
    "async function api(path, opts={}) {`n  const res = await fetch(withToken(path), { ...opts, headers: { ...authHeaders(), ...(opts.headers||{}) } });",
    "function apiUrl(path) {`n  if (!apiBase) return path;`n  if (/^https?:\/\//i.test(path)) return path;`n  return apiBase + path;`n}`nasync function api(path, opts={}) {`n  if (offlineMode) return mockApi(path, opts);`n  const res = await fetch(withToken(apiUrl(path)), { ...opts, headers: { ...authHeaders(), ...(opts.headers||{}) } });"
  )
}
if ($html2 -notmatch 'function apiUrl') { throw 'Failed to patch api()' }

$iconOld1 = "  // Prefer ClassName→MetaForge icon; fall back to Fandom guess by friendly name.`r`n  const qs = [];`r`n  if (id) qs.push('id=' + encodeURIComponent(id));`r`n  if (label) qs.push('name=' + encodeURIComponent(label));`r`n  if (!qs.length) return;`r`n  acquireIconSlot().then(() =>`r`n    fetch(withToken('/api/wiki-icon?' + qs.join('&')))"
$iconNew1 = @"
  // Offline: hit CDN/wiki directly. Live: proxy through DLL /api/wiki-icon.
  if (offlineMode) {
    const url = resolveIconUrl(id, label);
    if (!url) return;
    imgEl.onload = () => { fallbackEl.style.display = 'none'; imgEl.style.display = 'block'; };
    imgEl.onerror = showFallback;
    imgEl.src = url;
    return;
  }
  const qs = [];
  if (id) qs.push('id=' + encodeURIComponent(id));
  if (label) qs.push('name=' + encodeURIComponent(label));
  if (!qs.length) return;
  acquireIconSlot().then(() =>
    fetch(withToken(apiUrl('/api/wiki-icon?' + qs.join('&'))))
"@
$html3 = $html2.Replace($iconOld1, $iconNew1)
if ($html3 -eq $html2) {
  $iconOld1 = $iconOld1 -replace "`r`n", "`n"
  $iconNew1 = $iconNew1 -replace "`r`n", "`n"
  $html3 = $html2.Replace($iconOld1, $iconNew1)
}
if ($html3 -notmatch 'resolveIconUrl\(id, label\)') { throw 'Failed to patch attachWikiIcon' }
$html2 = $html3

$mockFn = @'

async function mockApi(path, opts={}) {
  const inv = await loadInventory();
  const u = new URL(path, 'http://local');
  const route = u.pathname;
  const method = (opts.method || 'GET').toUpperCase();
  if (route === '/api/status') {
    return { ok:true, host:true, port:0, offline:true, settings: inv.settingsDefaults || {} };
  }
  if (route === '/api/players') {
    return { ok:true, players:[{ id:1, name:'Offline Player', host:true }] };
  }
  if (route === '/api/catalog') {
    return { ok:true, items: inv.items || {}, summons: inv.summons || [] };
  }
  if (route === '/api/items') {
    return { ok:true, table:'Table_AllItems', items: inv.itemIds || Object.keys(inv.items||{}) };
  }
  if (route === '/api/classes') {
    return { ok:true, classes: inv.classes || [] };
  }
  if (route === '/api/cheats') {
    return { ok:true, cheats: inv.cheats || [] };
  }
  if (route === '/api/tables') {
    return { ok:true, tables:[{ name:'Table_AllItems', count:(inv.itemIds||[]).length }] };
  }
  if (method === 'POST' && (route === '/api/spawn' || route === '/api/summon' || route === '/api/cheat' || route === '/api/settings')) {
    return { ok:true, offline:true, mocked:true };
  }
  throw new Error('Offline mock has no handler for ' + route);
}

'@

$html2 = $html2.Replace('async function refreshAll() {', $mockFn + 'async function refreshAll() {')
if ($html2 -notmatch 'async function mockApi') { throw 'Failed to insert mockApi' }

$html2 = $html2.Replace(
  '<label for="tokenInput">From the game console</label>',
  @"
<label for=`"apiInput`">DLL API base (blank = same origin)</label>
  <input id=`"apiInput`" autocomplete=`"off`" spellcheck=`"false`" placeholder=`"http://192.168.x.x:8765`"/>
  <div style=`"height:8px`"></div>
  <label style=`"display:flex;align-items:center;gap:8px;color:var(--text)`">
    <input id=`"offlineToggle`" type=`"checkbox`" style=`"width:auto;min-height:auto`"/>
    Offline mode (use local inventory snapshot)
  </label>
  <div style=`"height:8px`"></div>
  <label for=`"tokenInput`">From the game console</label>
"@
)

$oldSave = @'
$('saveToken').onclick = () => {
  token = $('tokenInput').value.trim();
  localStorage.setItem('g2m_token', token);
  if (token) {
    const url = new URL(location.href);
    url.searchParams.set('t', token);
    history.replaceState(null, '', url.toString());
  }
  refreshAll().catch(e => setStatus(e.message, false));
};
'@
$newSave = @'
$('apiInput').value = apiBase;
$('offlineToggle').checked = offlineMode;
$('tokenInput').value = token;
$('saveToken').onclick = () => {
  token = $('tokenInput').value.trim();
  apiBase = $('apiInput').value.trim().replace(/\/$/, '');
  offlineMode = $('offlineToggle').checked;
  localStorage.setItem('g2m_token', token);
  localStorage.setItem('g2m_api', apiBase);
  localStorage.setItem('g2m_offline', offlineMode ? '1' : '0');
  const url = new URL(location.href);
  if (token) url.searchParams.set('t', token); else url.searchParams.delete('t');
  if (apiBase) url.searchParams.set('api', apiBase); else url.searchParams.delete('api');
  if (offlineMode) url.searchParams.set('offline', '1'); else url.searchParams.delete('offline');
  history.replaceState(null, '', url.toString());
  refreshAll().catch(e => setStatus(e.message, false));
};
'@
$html3 = $html2.Replace($oldSave, $newSave)
if ($html3 -eq $html2) {
  $html3 = $html2.Replace(($oldSave -replace "`r`n","`n"), ($newSave -replace "`r`n","`n"))
}
if ($html3 -notmatch 'g2m_offline') { throw 'Failed to patch saveToken' }
$html2 = $html3

$html2 = $html2.Replace(
  "if (!token) `$('authBox').classList.remove('hidden');`r`nelse `$('authBox').classList.add('hidden');",
  "`$('authBox').classList.remove('hidden');"
)
$html2 = $html2.Replace(
  "if (!token) `$('authBox').classList.remove('hidden');`nelse `$('authBox').classList.add('hidden');",
  "`$('authBox').classList.remove('hidden');"
)

$html2 = $html2.Replace(
  '<p>Tap a tile — no cryptic names required</p>',
  '<p>Standalone web UI — connect to the DLL API or work offline</p>'
)

$out = Join-Path $root 'tools\remote-web\index.html'
[IO.File]::WriteAllText($out, $html2, [Text.UTF8Encoding]::new($false))
Write-Host "Wrote $out ($((Get-Item $out).Length) bytes)"
Select-String -Path $out -Pattern 'offlineMode|apiBase|mockApi|inventory.json|apiInput' |
  Select-Object -First 12 LineNumber, Line
