# PlugAndPlay (WoW 3.3.5a / WotLK)

Save your **entire** setup as a named preset and load it on any character, on any account:
all addon settings (ElvUI, WeakAuras, Skada, DBM, ...), keybinds, macros, action bars,
interface options, chat tabs and enabled addons.

## Install
1. Copy `PlugAndPlay` and `PlugAndPlay_Store` into `World of Warcraft\Interface\AddOns\`.
2. Copy the two `.bat` files from `tools/` into your main `World of Warcraft` folder (next to `Wow.exe`).

## Commands (`/pnp` or `/preset`)
| Command | What it does |
|---|---|
| `/pnp save <name>` | Save everything as a preset (reloads UI so it is written to disk) |
| `/pnp load <name>` | Load a preset on this character (backs it up first, reloads UI) |
| `/pnp restore` | Put the character back how it was before the first load |
| `/pnp list` / `info <name>` / `delete <name>` | Manage presets |
| `/pnp exclude/include/addvar <Var>` | Fine-tune which SavedVariables are saved |

ElvUI / AceDB profiles are re-pointed to the new character's name and realm on load, so
the profile is found even when the character name differs.

## Using presets on another account
WoW stores addon data per account. After `/pnp save`, run **PlugAndPlay Sync.bat**
(or keep **PlugAndPlay AutoSync.bat** open) to copy presets to every account in `WTF\Account`.
The sync also keeps the last 15 versions in `PlugAndPlay_Backups\`.

## Not saved by default
Caches and logs (Questie DB, Auctionator prices, Gatherer/GatherMate nodes, WeakAuras archive
and spell cache, loot/fight logs). Use `/pnp include <Var>` to save one anyway.

## Notes
- WeakAuras and account macros are account-wide, so loading affects the whole borrowed account until `/pnp restore`.
- Keybinds are saved as character-specific binds; the owner's account-wide binds stay untouched.
- Not usable in combat.
- `PlugAndPlay/SVList.lua` is generated from your installed addons and is refreshed every time you run the sync script.
