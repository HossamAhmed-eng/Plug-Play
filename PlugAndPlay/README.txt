PlugAndPlay 2.2 - your whole setup, or only the parts you want, on any character
==================================================================================

INSTALL
  Copy these three folders into Interface\AddOns:
    PlugAndPlay            the addon and its window
    PlugAndPlay_Store      holds your presets (only loaded when you use PlugAndPlay)
    !!PlugAndPlay_Early    makes PlugAndPlay load first, so loaded settings survive reloads
  Put "PlugAndPlay Sync.bat" and "PlugAndPlay AutoSync.bat" in the main WoW folder.

THE WINDOW  (/pnp, or the gear button on the minimap)
  Left:   full presets, custom presets, and this character's original backup and undo.
  Right:  info about the selected preset and a searchable checklist of its parts
          (Select All / Select None). Each part shows whether it affects only this
          character or every character on the account.
  Buttons:
    Load Selected   load only the ticked parts (shows a summary + warnings first)
    Save New        save EVERYTHING on this character as a new full preset
    Update Selected full preset: re-save only the ticked parts from this character
                    custom preset: save the ticked list
    Save as Custom  turn the ticked parts into a custom preset
    Rename / Delete (Delete warns about custom presets that use a full preset)
    Restore         put this character back to how it was before your first load
    Undo            undo your last load
    Duplicate       (next to the search box) copy a custom preset
  The window moves by dragging the title bar and closes with Escape.

PARTS
  Keybinds, Macros, Action Bars, Interface Options, Chat, Enabled Addons,
  and one part per addon (ElvUI, WeakAuras, Skada, Clique... all DBM modules are one "DBM" part).
  Unticked parts stay exactly as they are.

PARTIAL SAVES
  Pick "+ Save only some parts..." on the left, tick what you want from this character and click
  "Save Ticked". Only those parts are saved, with their own data.
  (A custom preset is different: it has no data of its own, only a checklist for a full preset.)

WEAKAURAS
  Auras are shared by the whole account, so loading merges them. The button in the load summary picks:
    Add missing    keep every aura here, add the ones that are missing (default)
    Add + update   also give auras that exist in both the preset's version
    Replace all    remove this account's auras and use only the preset's
  Undo and Restore always put the account's auras back exactly as they were.

CUSTOM PRESETS
  A saved checklist that points at a full preset, e.g. "Raid UI" = ElvUI + WeakAuras + Keybinds
  from "main". It always uses the latest data of "main", so updating "main" updates it too.

BACKUP AND UNDO
  * The first time you load anything onto a character, its whole setup is backed up.
    That backup is never overwritten, even after many (partial) loads.
  * Before every load, the parts about to change are saved: "Undo" puts them back.
  * Restore everything with Restore, or select "Original backup" on the left and
    tick only the parts you want back.

SLASH COMMANDS  (/pnp or /preset)
  /pnp                                   open/close the window
  /pnp save <name>                       save everything as a full preset
  /pnp save <name> : WeakAuras, bars     save only some parts
  /pnp load <name>                       load a full or custom preset
  /pnp load <name> : ElvUI, keybinds     load only some parts
  /pnp update <name> : WeakAuras         re-save only some parts of a full preset
  /pnp custom <new> = <full> : ElvUI, WeakAuras, keybinds    create / replace a custom preset
  /pnp restore                           restore everything from the original backup
  /pnp restore : macros, keybinds        restore only some parts
  /pnp undo                              undo your last load
  /pnp list | info <name> | parts <name> | delete <name> | rename <old> = <new>
  /pnp minimap                           show/hide the minimap button
  /pnp exclude <Var> | include <Var> | addvar <Var>
  /pnp help
  Part names: keybinds, macros, bars, options, chat, addons, or the addon's name.

OTHER ACCOUNTS
  WoW keeps addon data per account. After saving, run "PlugAndPlay Sync.bat" (or keep
  "PlugAndPlay AutoSync.bat" open) to copy your presets AND custom presets to every account.
  The last 15 versions are kept in "<WoW folder>\PlugAndPlay_Backups".

GOOD TO KNOW
  * ElvUI, Skada, Postal and other "profile" addons: your profile is ADDED to the other
    person's settings and only this character uses it. Their other characters keep theirs.
  * WeakAuras, DBM, account macros and interface options are shared by every character on
    the account (the window marks these "Account-wide"). Restore/Undo puts them back.
  * Keybinds are saved character-specific; the owner's account-wide binds aren't touched.
  * Spells the character doesn't know leave that bar slot empty (the summary tells you).
  * Not saved by default (caches/logs): Questie, WeakAuras archive + spell cache, Auctionator
    prices, Gatherer/GatherMate nodes, coolstats cache, BugGrabber, NLM logs, loot/fight history.
    /pnp include <Var> to save one anyway.
  * WoW can't read back very large files, so presets are stored packed, with a 10 MB limit.
    /pnp list shows the space used. If you get near it, delete a preset you don't need.
  * If you see "WoW couldn't read your preset file": close WoW, run the sync, log back in.
  * Nothing can be loaded or saved in combat.
