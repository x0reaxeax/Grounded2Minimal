# Grounded 2 Remote Web UI

Standalone UI for the injected DLL HTTP API. Edit this folder without rebuilding the DLL.

## Offline (no game)

```powershell
cd tools/remote-web
python -m http.server 5500
```

Open `http://localhost:5500/?offline=1`

Uses `data/inventory.json` (item names, classes, summons, cheats, icon map).

## Live (game + injected DLL)

1. Inject the DLL and copy the console token / LAN URL.
2. Serve this folder (same `python -m http.server 5500`).
3. Open:

`http://localhost:5500/?api=http://192.168.x.x:8765&t=TOKEN`

Or fill **DLL API base** + token in the Access card.

CORS is already enabled on the DLL API.

## Inventory snapshot

| File | Purpose |
|------|---------|
| `data/inventory.json` | Full offline API snapshot |
| `data/items.csv` | ClassName / Label / Category / HasIcon (easy to edit names) |
| `data/item-ids.json` | Raw `Table_AllItems` IDs from last game dump |
| `data/classes.json` | Summonable class IDs from last dump |

Refresh the snapshot after a game session by re-exporting from the live API (or regenerating from `RemoteCatalogData.hpp` + `live-items.json`).

## DLL role

The injected DLL serves **/api/\*** only (plus a tiny landing page at `/`). UI changes here do not require a DLL rebuild unless you change API behavior.
