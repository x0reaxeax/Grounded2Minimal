# Grounded2Minimal HTTP API

LAN HTTP API hosted by the injected DLL (`HttpRemote`). The bundled Web UI uses these endpoints; other apps can call them the same way.

## Base URL

After inject, the console prints something like:

```text
http://192.168.1.20:8765/?t=ABC123
Access token: ABC123
```

| | |
|---|---|
| Default bind | `0.0.0.0` (all interfaces) |
| Default port | `8765` (`[HttpRemote] Port=` in `G2MinimalConfig.ini`) |
| Disable | `[HttpRemote] Enabled=0` |

CORS is open (`Access-Control-Allow-Origin: *`) so browsers and cross-origin clients can call the API.

## Authentication

All `/api/*` routes require the session access token (generated each inject).

Pass it as **one** of:

| Method | Example |
|--------|---------|
| Query | `?t=ABC123` or `?token=ABC123` |
| Header | `X-G2M-Token: ABC123` |
| Header | `Authorization: Bearer ABC123` |

Static UI files under `/` (the `remote-web` folder) do **not** require a token. API routes do.

Missing/invalid token → `401` with `{"ok":false,"error":"Unauthorized"}`.

## Host authority

These mutating routes also require the injected client to be the lobby **host**:

- `POST /api/spawn`
- `POST /api/summon`
- `POST /api/cheat`

Otherwise → `403` with `{"ok":false,"error":"Host authority required"}`.

`POST /api/settings` does not enforce host today (still needs the token).

## Conventions

- JSON request bodies for POSTs (`Content-Type: application/json`).
- Successful JSON responses include `"ok": true` (sometimes wrapped by the handler).
- Errors: `{"ok":false,"error":"..."}` with HTTP 4xx/5xx.
- `OPTIONS` is accepted (CORS preflight).

---

## Endpoints

### `GET /api/status`

Session status and toggle values.

**Response**

```json
{
  "ok": true,
  "running": true,
  "host": true,
  "port": 8765,
  "settings": {
    "globalCheatMode": false,
    "buildAnywhere": false,
    "handyGnat": false,
    "autoCompleteBuildings": false,
    "buildingIntegrity": true,
    "godMode": false,
    "infiniteStamina": false
  }
}
```

### `GET /api/players`

Connected players for the spawn target dropdown.

**Response**

```json
{
  "ok": true,
  "players": [
    { "id": 0, "name": "PlayerName", "host": true }
  ]
}
```

### `GET /api/tables`

Loaded item data tables.

**Response**

```json
{
  "ok": true,
  "tables": [
    { "name": "Table_AllItems", "count": 1300 }
  ]
}
```

### `GET /api/items`

Raw item IDs from a data table (live game dump).

| Query | Default | Description |
|-------|---------|-------------|
| `table` | `Table_AllItems` | Data table name |
| `q` | _(empty)_ | Case-insensitive substring filter |

**Response**

```json
{
  "ok": true,
  "table": "Table_AllItems",
  "items": ["DandelionPuff", "AcidGland"],
  "truncated": false
}
```

`truncated` is `true` if the response hit the internal emit cap.

### `GET /api/classes`

Summonable / blueprint class names from the live cache.

| Query | Description |
|-------|-------------|
| `q` | Optional case-insensitive substring filter |

**Response**

```json
{
  "ok": true,
  "classes": ["BP_Ant_C", "BP_Aphid_C"]
}
```

### `GET /api/cheats`

Catalog of cheat IDs the API accepts.

**Response**

```json
{
  "ok": true,
  "cheats": [
    { "id": "AddWhiteMolars", "label": "Add 1 White Molar" }
  ]
}
```

Cheat IDs:

| id | Label |
|----|--------|
| `AddWhiteMolars` | Add 1 White Molar |
| `AddGoldMolars` | Add 1 Gold Molar |
| `AddRawScience` | Add 1000 Raw Science |
| `ToggleHud` | Toggle HUD |
| `UnlockAllRecipes` | Unlock All Recipes |
| `UnlockAllLandmarks` | Unlock All Landmarks |
| `UnlockMutations` | Unlock All Mutations |
| `UnlockScabs` | Unlock All SCA.Bs |
| `ToggleAnalyzer` | Toggle Analyzer |
| `ToggleGod` | Toggle God Mode |
| `ToggleStamina` | Toggle Inf Stamina |
| `UnlockOmniTool` | Unlock OT Upgrades |
| `BuildAllBuildings` | Build All Structures |

### `GET /api/catalog`

Embedded friendly catalog (labels / categories / curated summons) used to polish the UI when the live dump is sparse.

**Response**

```json
{
  "ok": true,
  "items": {
    "DandelionPuff": ["Dandelion Tuft", "Materials", "Other"]
  },
  "summons": [
    { "id": "BP_Ant_C", "label": "Ant", "category": "Creatures" }
  ]
}
```

Item values are `[label, category, subcategory?]`.

### `GET /api/wiki-icon` _(legacy)_

Fetches a remote icon by item `id` and/or friendly `name`. Returns image bytes (or a tiny placeholder PNG with `X-G2M-Icon: missing`).

The bundled Web UI now prefers **local** files under `remote-web/icons/` and does not rely on this for normal browsing. Kept for older clients / fallbacks.

| Query | Description |
|-------|-------------|
| `id` | Item / class id (uses embedded icon map when possible) |
| `name` | Friendly label used for wiki filename guesses |

---

### `POST /api/spawn`

**Host required.** Spawn an item into a player's inventory.

**Body**

```json
{
  "playerId": 0,
  "table": "Table_AllItems",
  "item": "DandelionPuff",
  "count": 1
}
```

| Field | Required | Notes |
|-------|----------|--------|
| `item` | yes | Internal item id |
| `playerId` | no | Defaults to local player |
| `table` | no | Defaults to `Table_AllItems` |
| `count` | no | Clamped to `1..999` |

**Response**

```json
{ "ok": true, "spawned": true, "item": "DandelionPuff", "count": 1 }
```

Timeout waiting on the game thread → `504`.

### `POST /api/summon`

**Host required.** Summon a class via CheatManager.

**Body**

```json
{ "className": "BP_Ant_C" }
```

`class` is accepted as an alias for `className`.

**Response**

```json
{ "ok": true, "summoned": "BP_Ant_C" }
```

### `POST /api/cheat`

**Host required.** Run a catalog cheat by id.

**Body**

```json
{ "id": "AddRawScience" }
```

**Response**

```json
{ "ok": true, "cheat": "AddRawScience" }
```

Unknown id → `404`. Timeout → `504`.

### `POST /api/settings`

Toggle a runtime setting. Returns the same payload shape as `GET /api/status`.

**Body**

```json
{ "key": "buildAnywhere", "value": true }
```

| `key` (case-insensitive) | Effect |
|--------------------------|--------|
| `globalCheatMode` | Allow non-host chat spawn authority |
| `buildAnywhere` | Build-anywhere bypass |
| `handyGnat` | Force Handy Gnat |
| `autoCompleteBuildings` | Auto-complete buildings |
| `buildingIntegrity` | Building integrity |

Unknown key → `404`.

---

## Example (curl)

```bash
BASE='http://192.168.1.20:8765'
TOKEN='ABC123'

curl -s "$BASE/api/status?t=$TOKEN"
curl -s "$BASE/api/players?t=$TOKEN"

curl -s -X POST "$BASE/api/spawn?t=$TOKEN" \
  -H 'Content-Type: application/json' \
  -d '{"playerId":0,"table":"Table_AllItems","item":"DandelionPuff","count":10}'

curl -s -X POST "$BASE/api/summon?t=$TOKEN" \
  -H 'Content-Type: application/json' \
  -d '{"className":"BP_Ant_C"}'

curl -s -X POST "$BASE/api/cheat?t=$TOKEN" \
  -H 'Content-Type: application/json' \
  -d '{"id":"AddRawScience"}'
```

## Building another client

1. Reach the host on the LAN (or tunnel) at the printed IP/port.
2. Read the access token from the game console each session.
3. Call `/api/*` with the token; check `GET /api/status` → `host` before mutating.
4. Prefer `GET /api/catalog` + local name maps for UX; use `/api/items` / `/api/classes` for live IDs.
5. Prefer local icon assets (as the Web UI does) over `/api/wiki-icon`.

UI package path (no ini required): keep `remote-web/` next to `Grounded2Minimal.dll`.
