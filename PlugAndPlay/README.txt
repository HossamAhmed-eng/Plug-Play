PlugAndPlay - your whole setup on any character
=================================================

WHAT IT SAVES
  * Every addon's settings (ElvUI + plugins, WeakAuras, Skada, DBM incl. boss mods,
    Clique, xCT+, Postal, Mapster, BindPad, PallyPower, ... all 85 addons that save anything)
  * Keybinds (including ElvUI bar binds), account + character macros, action bars (all pages)
  * Interface options (CVars), chat window tabs/channels, which addons are enabled

IN GAME  (/pnp or /preset)
  /pnp save main        save everything as preset "main" (UI reloads so it hits the disk)
  /pnp load main        load "main" onto THIS character (asks first, backs up this
                        character, reloads). ElvUI/AceDB profiles are re-pointed to the new
                        character name, so you never get the "profile not found" problem.
  /pnp restore          put the character back exactly how its owner had it
  /pnp list             presets + backups
  /pnp info main        what is inside a preset
  /pnp delete main
  /pnp exclude SomeVar  / include SomeVar  / addvar SomeVar   (fine tuning)

USING IT ON SOMEONE ELSE'S ACCOUNT
  WoW keeps addon data separately for each account, so the preset has to be copied over:
    1. /pnp save main on your account
    2. Double-click "PlugAndPlay Sync.bat" in the WoW folder (or keep
       "PlugAndPlay AutoSync.bat" open the whole time - it does this automatically)
    3. Log into the other account and type /pnp load main
  The sync also keeps the last 15 versions of all your presets in
  "<WoW folder>\PlugAndPlay_Backups" - copy one back to
  WTF\Account\<ACCOUNT>\SavedVariables\PlugAndPlay_Store.lua if your settings ever vanish.

NOT SAVED BY DEFAULT (they are caches/logs, not settings, and are huge)
  Questie (QuestieConfig, QuestieConfigCharacter), WeakAurasArchive, WeakAurasOptionsSaved (spell cache),
  Auctionator price data, Gatherer/GatherMate node data, coolstats cache, BugGrabber errors,
  NLM raid/player logs, RCLootCouncil loot history, SkadaStorage fight history.
  Want one anyway? /pnp include QuestieConfig

GOOD TO KNOW
  * WeakAuras and account macros are account-wide, so loading changes them for the whole
    borrowed account until you /pnp restore.
  * Keybinds are written as character-specific binds, so the owner's account-wide binds stay untouched.
  * Spells the character doesn't know (different class/talents) leave that bar slot empty.
  * Can't be used in combat.
