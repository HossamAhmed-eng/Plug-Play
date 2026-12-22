# PlugAndPlay (WoW 3.3.5a / WotLK)

Save your setup as presets and load **all of it or only the parts you pick** on any character, on
any account. Presets cover all addon settings (ElvUI, WeakAuras, Skada, DBM, ...), keybinds, macros,
action bars, interface options, chat tabs and which addons are enabled.

## Install
Updating from an older version? Close WoW completely first and copy all three folders again. Your
presets are kept and converted automatically.

1. Copy `PlugAndPlay`, `PlugAndPlay_Store` and `!!PlugAndPlay_Early` into `World of Warcraft\Interface\AddOns\`.
2. Copy the two `.bat` files from `tools/` into your main `World of Warcraft` folder (next to `Wow.exe`).

## Using it
Type `/pnp` or click the minimap button.

- **Left:** full presets, partial saves, custom presets, and this character's original backup and undo.
- **Right:** preset info and a searchable checklist of parts (Keybinds, Macros, Action Bars,
  Interface Options, Chat, Enabled Addons, one entry per addon). Each part is marked as affecting
  only this character or the whole account.
- **Load Selected:** shows a summary of changes, skipped addons and warnings, then applies only the
  ticked parts and reloads.
- **Partial saves:** save only the parts you tick, in their own category.
- **WeakAuras merging:** loading adds the missing auras and keeps the account's own, so a warrior and
  a hunter preset don't overwrite each other. *Add + update* and *Replace all* are one click away.
- **Custom presets:** saved checklists like "Raid UI" = ElvUI + WeakAuras + Keybinds. They always
  use the latest data of the full preset they point to.
- **Backup / Undo:** the first load on a character backs up its whole setup, and that backup is
  never overwritten. Restore all of it or only some parts. Undo puts back what your last load changed.

## Commands (`/pnp` or `/preset`)
| Command | What it does |
|---|---|
| `/pnp` | Open/close the window |
| `/pnp save <name> [: part, part]` | Save everything as a full preset, or only some parts |
| `/pnp load <name> [: part, part]` | Load a full or custom preset, optionally only some parts |
| `/pnp update <name> : part, part` | Re-save only some parts of a full preset |
| `/pnp custom <new> = <full> : part, part` | Create or replace a custom preset |
| `/pnp restore [: part, part]` | Restore this character from its original backup |
| `/pnp undo` | Undo the last load |
| `/pnp list` / `info` / `parts` / `delete` / `rename <old> = <new>` | Manage presets |
| `/pnp minimap` | Show/hide the minimap button |
| `/pnp exclude/include/addvar <Var>` | Fine-tune which SavedVariables are saved |

Part names: `keybinds`, `macros`, `bars`, `options`, `chat`, `addons`, or an addon's name.

## Other accounts
WoW stores addon data per account. After saving, run **PlugAndPlay Sync.bat** (or keep
**PlugAndPlay AutoSync.bat** open) to copy presets and custom presets to every account in
`WTF\Account`. The last 15 versions are kept in `PlugAndPlay_Backups\`.

## How loads stay safe
- **ElvUI, Skada, Postal and other AceDB addons:** your profile is *added* to the other person's
  settings and only this character uses it. Their other characters keep their own profiles.
- **Shared settings:** WeakAuras, DBM, account macros and interface options are shared by the
  whole account, and the window marks them "Account-wide".
- **Reload survival:** `!!PlugAndPlay_Early` loads PlugAndPlay first. After a reload it checks every
  loaded addon's settings before that addon starts, and puts them back if the addon overwrote them
  while logging out.
- **Size:** WoW can't read back very large SavedVariables files, so presets are stored packed and
  without duplicates, with a 10 MB limit.
- **Combat:** nothing can be loaded or saved in combat.

See `CHANGELOG.md` for what's new and `TESTING.md` for the in-game test checklist.

## License
MIT, see `LICENSE`.
