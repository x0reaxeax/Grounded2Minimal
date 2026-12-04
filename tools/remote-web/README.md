# Grounded 2 Remote Web UI

Editable UI for the injected DLL HTTP API. The DLL serves this folder live from disk when it can find it, so the console URL works directly.

## Live (game + injected DLL) — recommended

1. Inject the DLL.
2. Open the console URL as printed:

`http://192.168.x.x:8765/?t=TOKEN`

Same origin: UI + `/api/*` on one port. Edit files here, hard-refresh the browser — **no reinject**.

If the console still shows the “API only” info page, set an absolute path in `G2MinimalConfig.ini`:

```ini
[HttpRemote]
Enabled=1
Port=8765
UiRoot=C:\Users\you\Documents\Github\Grounded2Minimal\tools\remote-web
```

`UiRoot` must contain `index.html`. Leave empty to auto-discover `tools/remote-web` by walking up from the DLL / process directory.

## Offline (no game)

```powershell
cd tools/remote-web
.\serve.ps1
```

Open `http://localhost:5500/?offline=1`

Uses `data/inventory.json` (item names, classes, summons, cheats, icon map).

## Split UI server (optional)

Still supported if you prefer editing against `serve.ps1` while the game is running:

`http://localhost:5500/?api=http://192.168.x.x:8765&t=TOKEN`

## Inventory snapshot

| File | Purpose |
|------|---------|
| `data/inventory.json` | Full offline API snapshot + icon map |
| `data/items.csv` | ClassName / Label / Category / HasIcon (easy to edit names) |
| `data/item-ids.json` | Raw `Table_AllItems` IDs from last game dump |
| `data/classes.json` | Summonable class IDs from last dump |

## DLL role

- `/` and static paths → files under `UiRoot` / `tools/remote-web` (read on each request)
- `/api/*` → live game control (token required)
- UI changes do **not** require a DLL rebuild; API/behavior changes do
