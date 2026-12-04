# Grounded2Minimal - Small debug/cheat/mod tool for Grounded 2 (Steam + Xbox Game Pass)

[![Release workflow](https://github.com/x0reaxeax/Grounded2Minimal/actions/workflows/release.yml/badge.svg)](https://github.com/x0reaxeax/Grounded2Minimal/actions/workflows/release.yml)

## !!! IMPORTANT PLZ READ !!!
Under set configurations, this tool can allow any connected players to **EXECUTE CONTROLLED CODE ON YOUR MACHINE** (disabled by default).  
Only use this tool with people you trust, and only if you understand the risks involved.  

Additionally, the tool allows for spawning experimental and unimplemented items, which can potentially break your save files or cause other issues.  
It is highly recommended to **BACKUP YOUR SAVE FILES** before using this tool, especially if you're experimenting with spawning random items.  

Please refer to the [Notes](#notes) section for more information.

**This tool works both with Singleplayer and Multiplayer.  
However, in case of multiplayer lobbies, only the LOBBY HOST can use this.**

## Interfaces
 - **Ugly-ass GUI:** A simple window for convenience and abstraction of command line, copypasted straight out of MS Docs Examples.
 - **Phone / LAN Web UI:** Browser UI for spawn / summon / cheats / settings from your phone or another PC on the same Wi‑Fi. See [Web UI](#web-ui).
 - **HTTP API:** Same LAN server the Web UI uses — callable from custom apps/scripts. See [HTTP API](#http-api).
 - **Broken CLI:** With a hand-half-full of commands.
 - **Chat Commands:** If you don't want to ALT-TAB all the time.

## Features
 - **Item Spawner:** Allows either the host of the game lobby, but optionally also all connected players to spawn game items into their inventories.
 - **Class Summon:** Internal `CheatManager` summon command for internal classes. Can summon JuiceBoxes with this! (gl not getting stuck in them)
 - **Cheat Manager:** Internal `CheatManager` invokes for stuff like adding molars, raw science, unlocking stuff, etc.
 - **Build Anywhere:** Bypasses building restrictions, allowing for building without construction support, overriding obstructions and the need for land rights.
 - **Debug Helpers:** Misc utils for dumping internal item names and data tables, as well as gathering lobby and player info.
 - **Native Function Hooking:** Easily extendable hook manager that allows for `UFunction` hooking.
 - **That's it:** Adheres to the "Minimal" part of the program's name.

## Getting started
 1. Download or build Grounded2Minimal.dll
 2. Load into the game. Like actually load into the world, not just main menu.
 3. Inject Grounded2Minimal.dll into `Grounded2Steam-Win64-Shipping.exe` (Steam), or `Grounded2-WinGDK-Shipping.exe` (Xbox Game Pass) using your fave injector.
 4. Enjoy

## Web UI

A mobile-friendly browser UI that talks to the same HTTP API the DLL hosts after inject. Use it from your phone or another computer on the LAN so you don't have to alt-tab to the desktop GUI.

### How it works
1. After inject, the DLL starts an HTTP server (default port **8765**) and prints a URL + access token to the console, e.g. `http://192.168.x.x:8765/?t=TOKEN`.
2. It serves the UI from disk at a fixed relative path — **no `.ini` path config needed**:
   - Release package: `remote-web/` next to `Grounded2Minimal.dll`
   - Repo / dev: `tools/remote-web/`
3. Your browser loads that UI (same origin as `/api/*`). The token authenticates spawn / summon / cheat / settings calls. Only the lobby **host** can use those actions.
4. Icons and friendly names come from the local `remote-web/icons/` + `data/inventory.json` snapshot (no wiki downloads at runtime).

Disable the server with `[HttpRemote] Enabled=0` in `G2MinimalConfig.ini` if you don't want it.

### Using it
1. Inject while loaded into the world.
2. On your phone/PC (same Wi‑Fi), open the console URL.
3. Pick a tab:
   - **Items** — browse / search the catalog, pick a player, set quantity, spawn
   - **Summon** — summon creatures / bosses / fun classes
   - **Cheats** — molars, science, unlocks, god mode, etc.
   - **Settings** — toggles like Build Anywhere / Handy Gnat
4. Tips:
   - Search filters across categories (e.g. `Koi`, `ant armor`, `mint`)
   - Recents keeps your last spawned items handy
   - Tap an already-selected item tile again to spawn **1** of it (ignores the quantity box)
   - The **HOST** / **CLIENT** badge shows whether this session has authority

<p>
  <img src="screenshots/web-ui-items.png" alt="Web UI — Items" width="32%" />
  <img src="screenshots/web-ui-search.png" alt="Web UI — Search" width="32%" />
  <img src="screenshots/web-ui-cheats.png" alt="Web UI — Cheats" width="32%" />
</p>

### Editing the UI
Change files under `tools/remote-web`, keep `remote-web/` beside the DLL (or use the repo path), then hard-refresh the browser — no reinject. For offline layout work without the game:

```bash
cd tools/remote-web
python3 -m http.server 5500
```

Open `http://localhost:5500/?offline=1`.

## HTTP API

The injected DLL hosts a small HTTP server on your LAN (default port **8765**). The Web UI is just one client of that API — you can also call it from curl, scripts, or a custom app.

- Console prints the base URL and access token after inject (`http://IP:8765/?t=TOKEN`)
- All `/api/*` routes require the session token (`?t=`, `X-G2M-Token`, or `Authorization: Bearer`)
- Spawn / summon / cheat also require lobby **host** authority
- CORS is open so browser clients on another origin can connect

Full endpoint reference (auth, request/response shapes, cheat IDs, examples): **[docs/HTTP-API.md](docs/HTTP-API.md)**.

## GUI Usage
![GUI](GUIScreenshot.png)  

The simple GUI provides the following features:
### Settings
 - **Show Debug Console:** Shows/Hides the debug console.
 - **Global Cheat Mode:** Controls whether connected players are allowed to spawn items using chat commands.

### Item Spawner
#### Spawning via GUI
The player list tab will display connected players. This tab refreshes every 5 seconds (or 7 seconds if you're actively interacting with the GUI).  

The DataTable tab will display all internal data tables, which are basically groups that contain different items. Usually `Table_AllItems` is the one you want to use, unless you're experimenting.  

The ItemName tab will display all internal item names contained within the selected data table. You can search for items by typing in the "Filter" search box, however, the names can sometimes be unintuitive.  

The Item Count field allows you to specify how many items you want to spawn. By default it is set to 1, with maximum being hardcapped to 999.  

In order to spawn an item:
 1.  Select a player from the list who will receive the item.
 2.  Select a data table from the dropdown.
 3.  Select an item from the dropdown.  
 3.5 Optionally, you can specify the quantity.
 4.  Click the "Spawn Item" button.

#### Spawning via Chat Commands
It is possible to spawn items using the in-game chat, however, you must know the target item's internal name, in order to do so.  
Once you have that, you can use enter the following command into the chat:  
```
/spawnitem <item_name> [<quantity>]
```
`<item_name>` is the internal name of the item you want to spawn, and `<quantity>` is an optional parameter that specifies how many items you want to spawn (default is 1, maximum is 999).  
  
You **CANNOT** spawn items into other players' inventories via chat commands.  
  
Example: `/spawnitem DandelionPuff 10`

#### Spawning via CLI
Refer to [CLI Usage](#cli-usage).

### Summon
Internal `summon` CheatManager command for summoning internal classes.
Now works in multiplayer too!
Can easily crash the game when summoning weird stuff.
Choose a class from the list of and click the 'Summon' button.

## CLI Usage
The debug console can be used to execute the following commands:

| Command              | Description               |
| -------------------- | ------------------------- |
| `Help`               | Displays all available commands |
| `C_CullItemInstance` | Cull item by instance ID |
| `C_CullItemType`     | Cull all items of set type |
| `H_GetAuthority`     | Checks if you're the host |
| `F_ClassDump`        | Finds all classes containing a given string needle |
| `F_DataTableNeedle`  | Finds all data tables containing a given string needle |
| `F_FindItemTable`    | Finds all data tables containing a given item name |
| `F_FunctionDump`     | Finds all functions containing a given string needle |
| `F_EntryDump`        | Finds all entries within a given data table name |
| `I_SpawnItem`        | Spawns a selected item into a selected player's inventory |
| `P_ShowPlayers`      | Lists connected players |
| `S_SummonClass`      | Summons a selected class |
| `S_BuildAll`         | Finishes all building blueprints |
| `OPT_BuildAnywhere`  | Enables 'Build Anywhere' mode |
| `OPT_GetDodgeDistance` | Get player dodge distance |
| `OPT_SetDodgeDistance` | Set player dodge distance |
| `OPT_GetStaminaRegenRate` | Get player stamina regen rate |
| `OPT_SetStaminaRegenRate` | Set player stamina regen rate |
| `OPT_GetStaminaRegenDelay` | Get player stamina regen delay |
| `OPT_SetStaminaRegenDelay` | Set player stamina regen delay |
| `OPT_GetMaxActiveMutations` | Get max active mutations |
| `OPT_SetMaxActiveMutations` | Set max active mutations |
| `OPT_GetMaxCozinessLevelAchieved` | Get max coziness level achieved |
| `OPT_SetMaxCozinessLevelAchieved` | Set max coziness level achieved |
| `OPT_SetOmniToolLevel` | Set unlocked OmniTool level |
| `"OPT_SetPlayerDamageMultiplier` | Set player's output damage multiplayer |
| `OPT_GetDodgeDistance"` | Get player's dodge distance |
| `OPT_SetDodgeDistance` | Set player's dodge distance |
| `OPT_GetStaminaRegenRate` | Get player's stamina regeneration rate |
| `OPT_SetStaminaRegenRate` | Set player's stamina regeneration rate |
| `OPT_GetStaminaRegenDelay` | Get player's stamina regeneration delay |
| `OPT_SetStaminaRegenDelay` | Set player's stamina regeneration delay |
| `OPT_ToggleHandyGnat` | Force enable/disable Handy Gnat availability |
| `OPT_ToggleAutoCompleteBuildings` | Toggle auto-completion of building placements |
| `OPT_ToggleBuildingIntegrity` | Toggle building integrity checks |
| `<Item Name Needle>` | Searches for spawned items around the player by a given name needle (empty input displays all) |
| `X_HookInfo` | Show details on installed hooks |
| `X_DebugToggle`      | Toggles debug output (very spammy and performance heavy) |
| `X_GlobalCheatMode`  | Toggles Global Cheat Mode |
| `X_InitCheatManager` | Initializes CheatManager |
| `X_ToggleDebugPlayerReport` | Toggle automatic debug player report |
| `X_ReloadBinds` | Reloads key binds from configuration file |
| `X_ShowGameOptions` | Show current game options set by the tool | 
| `exit` or `quit`     | Unloads game hooks and exits the tool |

## Keybinds
As of right now, there are only 2 keybinds:
| Key   | Description               |
| ----- | ------------------------- |
| `F1`  | Completes all building blueprints (`BuildAll`) |
| `F3`  | Enabled/Disables "Build Anywhere" |

The trigger keys can be modified by editing `G2MinimalConfig.ini`, which will be created inside the directory where the game executable is located, after the tool has been loaded at least once.
The file is structured as follows:
```
BuildAll=0x70
BuildAnywhere=0x72
```
The hexadecimal numbers represent **Virtual Key Codes** which can be found here - [Microsoft Learn - Virtual Key Codes](https://learn.microsoft.com/en-us/windows/win32/inputdev/virtual-key-codes).
To change a specific key bind, simply change the original value to a desired hexadecimal value.
To reload keybinds while the tool/game is running, use the `X_ReloadBinds` console command.

## Building
To build the project, you need to have a valid SDK dump generated via [Dumper-7](https://github.com/Encryqed/Dumper-7).  
Once you have the SDK dump, place the contents of `CppSDK` directory into `Grounded2Minimal\Grounded2Minimal`, i.e. `$(ProjectDir)`.  
Here's a reference tree:
```
Grounded2Minimal [$(ProjectDir)]:
|   dllmain.cpp
|   blah blah blah cpp/hpp
|   NameCollisions.inl
|   PropertyFixup.hpp
|   SDK.hpp
|   UnrealContainers.hpp
|   UtfN.hpp
+---SDK/
|       sdk gen cpp/hpp
|       blah blah blah
```

C++17 or higher is required.  
  
**Note:**  
If one of the following offsets in `CppSdk\Basic.hpp` is `0` (`0x00000000`):
 - `GWorld`
 - `GNames`
 - `GObjects`  
  
\- use this additional dumper tool - [G2Dumper](https://github.com/x0reaxeax/G2Dumper), or find the offsets manually.  

## Notes
 - This tool is more of a proof of concept meme than a dependable tool. I have zero knowledge in OOP, and minimal knowledge of Unreal Engine, or non-C C++ features.
 - Please **BACKUP YOUR SAVE FILES** before using this tool, especially if you're experimenting with spawning random weird sheit.
 - Please note that if "Global Cheat Mode" or "Global C2 Authority" is enabled, all connected players can use the chat commands to spawn items or trigger C2Cycles, respectively, which means that players can **!!!EXECUTE CONTROLLED CODE ON YOUR MACHINE!!!**.  
  This code is controlled, but I cannot guarantee that it cannot be exploited, so please only use this tool with people you trust.
 - Crashes may occur when (re)loading saves, or backing out to the main menu.
 - Upon exiting the game, the tool sometimes keeps the game process running, so consider killing it manually.
 - The tool was only tested with 2 players, because I don't have friends (F).

## Extending
The code is a complete dog<bleep> mess, I have no idea what I'm doing when it comes to OOP and Unreal Engine, but I tried to keep it as modular as possible.  
File Index:

* `Command.cpp/hpp` - Command buffer processed inside the game thread via hooked process events.
* `CoreUtils.cpp/hpp` - Core/Standard utility functions.
* `HookManager.cpp/hpp` - Manages ProcessEvent hooks.
* `CheatManager.cpp/hpp` - CheatManager functions.
* `ItemSpawner.cpp/hpp` - Item Spawner implementation.
* `UnrealUtils.cpp/hpp` - Misc Unreal Engine helper utilities.
* `PlayerCache.cpp/hpp` - Caching system.
* `WinGUI.cpp/hpp` - The GUI "implementation" lol.
* `HttpRemote.cpp/hpp` - Phone/LAN HTTP remote (Winsock API + live static UI from bundled `remote-web/` / repo `tools/remote-web`). See [HTTP API](#http-api).
* `Interpreter.cpp/hpp` - Command line interpreter implementation.
* `Logging.cpp/hpp` - Logging utilities.
* `dllmain.cpp` - The main entry and command line interpreter implementation.

### Extending CheatManager
Cheat Manager functions can be added via the following steps:
1. Define a new `CheatManagerFunctionId` enum value for the wanted function in `CheatManager.hpp`.
2. Implement the function call in `CheatManagerExecute` (`CheatManager.cpp`).
3. Optionally, add a GUI button for the function inside `CheatButtonDefinition g_CheatButtons[]` in `WinGUI.cpp`, or a callable CLI command in `Interpreter.cpp`.  

## Credits
 - [Dumper-7](https://github.com/Encryqed/Dumper-7) - Used to generate the SDK dump.
 - [Unreal Engine Documentation](https://dev.epicgames.com/documentation/en-us/unreal-engine) - Misc UE stuff.
 - [MS Docs](https://learn.microsoft.com/en-us/windows/win32/learnwin32/learn-to-program-for-windows--sample-code) - GUI skeleton copypasta.

## FAQ

**Q:** Can I get banned for using this tool?  
**A:** No, there's no anti-cheat.  

**Q:** My Anti-Virus software detected this as a threat, what do I do?  
**A:** If you downloaded this tool from [GitHub Releases](https://github.com/x0reaxeax/Grounded2Minimal/releases) or [NexusMods](https://www.nexusmods.com/grounded2/mods/14), then this is a false positive, and you can ignore it.  

**Q:** How can I trust that?  
**A:** The tool is open-source, you can analyze the source code yourself, or ask AI to do so for you. Additionally, you can compile the tool yourself.  

**Q:** I am crashing when using the tool.  
**A:** Please submit a [bug report](https://github.com/x0reaxeax/Grounded2Minimal/issues/new).  

**Q:** Will an XYZ feature be added?  
**A:** Possibly! Check the [Trello Board](https://trello.com/b/On1YdILA/grounded2minimal-status-map)!

**Q:** The GUI is really small and I can't see shit.  
**A:** The GUI is indeed unfortunately total dogshit right now. Rework is WIP. For now, try adjusting your display scaling settings.  

## Disclaimer
This project is licensed under the [GNU General Public License v3.0](#license).  
The content of this repository exists purely for educational purposes, and the author is not responsible for any damages caused by this software.  

Distribution of this software without providing the source code is a violation of the GNU General Public License v3.0.  
Don't trust sketchy dipshits about claims of their modified versions having super-duper-secret features. You're probably looking at amateur malware. Yes, this is a dig.  

## License
    Grounded2Minimal - Debugging tool for Grounded 2
    Copyright (C) 2025  x0reaxeax

    This program is free software: you can redistribute it and/or modify
    it under the terms of the GNU General Public License as published by
    the Free Software Foundation, either version 3 of the License, or
    (at your option) any later version.

    This program is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU General Public License for more details.

    You should have received a copy of the GNU General Public License
    along with this program.  If not, see <https://www.gnu.org/licenses/>.
