# Grounded 2 Remote Web UI

Editable UI for the injected DLL HTTP API. Icons are local under `icons/` (no wiki/Metaforge fetches at runtime).

## Packaged layout (users)

Release zips ship the UI next to the DLL. The DLL auto-discovers this path — **no `UiRoot` ini setting required**:

```
Grounded2Minimal.dll
remote-web/
  index.html
  data/
  icons/
```

Open the console URL after inject:

`http://192.168.x.x:8765/?t=TOKEN`

API reference (for this UI or other clients): [docs/HTTP-API.md](../../docs/HTTP-API.md).

## Repo / development layout

While developing from this repo, the DLL also walks upward looking for:

`tools/remote-web/index.html`

Optional override (rarely needed):

```ini
[HttpRemote]
Enabled=1
Port=8765
UiRoot=
```

## Offline preview (no game)

```bash
cd tools/remote-web
python3 -m http.server 5500
```

```powershell
cd tools/remote-web
.\serve.ps1
```

Open `http://localhost:5500/?offline=1`

## Split UI server (optional)

`http://localhost:5500/?api=http://192.168.x.x:8765&t=TOKEN`

## Files

| Path | Purpose |
|------|---------|
| `index.html` | UI |
| `data/inventory.json` | Offline catalog + local icon map |
| `data/items.csv` | Editable ClassName / Label / Category |
| `icons/` | Local tile icons (≤1MB each) |
