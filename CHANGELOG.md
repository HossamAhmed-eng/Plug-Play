# Changelog

## 2.2

### New
- **Partial saves.** Save only the parts you tick from the current character, in their own category
  (pick "Save only some parts..." on the left, or `/pnp save <name> : WeakAuras, keybinds`). They can
  be loaded, updated, renamed, deleted and used by custom presets like full presets.
- **WeakAuras are merged instead of overwritten.** Loading keeps every aura on the account and adds
  the ones that are missing. The summary shows the numbers and has a button to switch between
  *Add missing* (default), *Add + update* and *Replace all*.

### Fixed
- **BindPad:** loading wiped the BindPad binds of the account's other characters, and didn't give
  yours to the new character.
- **Shared profile lists** (DBM, MSBT, KeyBindingsProfiler, ActionBarSaver): profiles that exist only
  on this account are kept. A profile with the same name still takes the preset's version.

## 2.1.1

### Fixed
- **Wrong macros on the action bars.** When several macros share a name (for example all named with
  just a space), every button got the first of them. Buttons are now matched by macro name and text.
  Presets saved earlier work without saving them again.

## 2.1

### Fixed
- **Presets, backups and undo disappearing after a load.** Two presets plus a backup and an undo made
  a 47 MB file, which WoW couldn't read back. Data is now stored packed, and identical data only
  once: the same file is about 3 MB. Older presets are converted automatically.
- **The UI not reloading after a save or load.** The reload now happens directly on your click or
  key press, with a "Reload now" button as a fallback.

### New
- If WoW can't read the preset file, PlugAndPlay says so and explains how to get it back, instead of
  showing an empty list. `/pnp resetstore` starts over.
- Saving or loading is refused, with nothing changed, if the presets would grow past 10 MB.
  `/pnp list` shows the space used.

### Changed
- Skada's fight history (`SkadaCharDB`) is no longer saved. Skada's settings still are.
- When a load has to enable addons first, step 2 now needs one click ("Finish & Reload").

## 2.0

### New
- **Window** (`/pnp` or the minimap button): full and custom presets on the left, preset info and a
  searchable checklist of parts on the right, Select All / Select None, and Load Selected, Save New,
  Update Selected, Save as Custom, Rename, Delete, Restore, Undo and Duplicate buttons. Dark theme,
  movable, closes with Escape, doesn't need ElvUI.
- **Load only some parts.** Presets are split into Keybinds, Macros, Action Bars, Interface Options,
  Chat, Enabled Addons and one part per addon (all DBM modules count as one part). Unticked parts
  aren't touched.
- **Load summary.** Before anything changes you see what will change, which parts are shared by the
  whole account, which addons get enabled, what is skipped (not installed) and warnings, then one
  Apply & Reload button.
- **Dependency warnings**, for example action bars using macros you didn't select, keybinds using
  missing macros or buttons, macros replaced without action bars, unknown spells, a different class,
  or an ElvUI plugin selected without ElvUI.
- **Update Selected** re-saves only the ticked parts of an existing preset. It records which
  character each part came from, so name remapping stays correct.
- **Custom presets**: a saved checklist pointing at a full preset, always using its latest data.
  You can create, edit, rename, duplicate, delete and load them. Renaming a full preset updates the
  custom presets that use it, and deleting one warns you first.
- **Undo last load** puts back exactly the parts your last load changed.
- **Restore some parts** from the original backup (select "Original backup" in the window, or
  `/pnp restore : macros`).
- **New slash commands**: `load <name> : parts`, `update`, `custom`, `restore : parts`, `undo`,
  `parts`, `rename`, `minimap`, `help`.
- **!!PlugAndPlay_Early** makes PlugAndPlay load before other addons. After a reload it checks each
  addon's settings the moment that addon loads, and puts them back if the addon overwrote them while
  logging out.

### Changed
- **Profile addons (ElvUI, Skada, Postal and others using AceDB)** now get your profile added
  instead of the whole database being replaced. The owner's other characters keep their own profiles.
- **The original backup is never overwritten.** Version 1 could replace it after a restore.
- `/pnp` with nothing after it opens the window. `/pnp help` lists the commands.
- **Restoring** now also empties settings that didn't exist before (they used to be left in place).

### Compatible
- Presets saved with 1.0 load unchanged and show their parts in the window.
- The sync `.bat` files and `Sync.ps1` are unchanged. Custom presets sync along with presets.

## 1.0

- First release: save everything as a preset, load it on any character, automatic backup and
  restore, and the sync scripts that copy presets to every account.
