# In-game test checklist (PlugAndPlay 2.2)

Use a spare character, or one of your own accounts, for the risky steps. Tick each box as you go.
If something fails, note the step number, and run `/console scriptErrors 1` (or open BugSack) to
copy the error.

## A. Install and startup
- [ ] 1. The AddOns list at the character screen shows **PlugAndPlay**, **PlugAndPlay Store** and
      **PlugAndPlay Early Loader**, all enabled.
- [ ] 2. Log in: no Lua errors. A gear button sits on the minimap edge.
- [ ] 3. `/pnp` opens the window and `/pnp` again closes it. **Escape** closes it, and so does the
      **x** in the corner.
- [ ] 4. Drag the title bar to move the window, then `/reload`: it reopens in the same place.
- [ ] 5. Left-click the minimap button to toggle the window. Drag the button around the minimap.
      Right-click hides it, and `/pnp minimap` brings it back.
- [ ] 6. With ElvUI **disabled**, the window still opens and works.

## B. Old presets still work
- [ ] 7. Presets saved with version 1 appear under FULL PRESETS with their parts listed.
- [ ] 8. `/pnp list`, `/pnp info <old preset>` and `/pnp parts <old preset>` work.

## C. Saving
- [ ] 9. **Save New** with a new name: the UI reloads, and chat says "Saved preset ...".
- [ ] 10. **Save New** with an existing name asks to overwrite.
- [ ] 11. Change one WeakAura, tick only WeakAuras, then **Update Selected**: it reloads. Loading
      that preset elsewhere shows the changed aura, and the other parts are unchanged.

## D. Partial load (on a second character)
- [ ] 12. Select your preset, click **Select None**, then tick **ElvUI** and **Keybinds** and click
      **Load Selected**. The summary lists only those two parts, plus the backup and undo lines.
- [ ] 13. Apply: the UI reloads, ElvUI looks like yours and your binds work. WeakAuras, macros and
      action bars are still this character's.
- [ ] 14. Log another character on the **same account**: their ElvUI is still their own.
- [ ] 15. The left list now shows **Original backup** and **Undo last load** under THIS CHARACTER.

## E. Warnings
- [ ] 16. Tick only **Action Bars** on a preset whose bars use your macros: the summary warns that
      those macros aren't selected.
- [ ] 17. Tick only **Macros**: it warns that this character's macro buttons may point to the wrong
      macro.
- [ ] 18. Tick an ElvUI plugin (e.g. ElvUI_Enhanced) without ElvUI: you get the plugin warning.
- [ ] 19. Account-wide parts (WeakAuras, DBM, Macros, Interface Options) are orange in the list and
      named in the summary.
- [ ] 20. An addon from the preset that isn't installed shows "Not installed - skipped".

## F. Custom presets
- [ ] 21. Tick ElvUI + WeakAuras + Keybinds and click **Save as Custom**, naming it `Raid UI`. It
      appears under CUSTOM PRESETS with exactly those 3 ticked.
- [ ] 22. Load `Raid UI`: only those 3 parts change.
- [ ] 23. Change the ticks on `Raid UI` and click **Update Selected**: the list is saved. Reselect
      it to confirm.
- [ ] 24. **Duplicate** creates `Raid UI (copy)`. **Rename** it, then **Delete** it (asks first).
- [ ] 25. Rename the full preset `Raid UI` uses: `Raid UI` still loads, and its info shows the new
      name.
- [ ] 26. Delete that full preset: the dialog names `Raid UI`. Cancel. (If you confirm, `Raid UI`
      shows "(missing)".)

## G. Undo and restore
- [ ] 27. After a load, click **Undo**: exactly the parts from that load go back. The Undo entry
      disappears.
- [ ] 28. Do two loads in a row, then **Restore**: the character is exactly as before the FIRST
      load. The backup date never changed.
- [ ] 29. Select **Original backup**, tick only Keybinds and click **Load Selected**: only the
      binds go back.
- [ ] 30. `/pnp restore : macros` and `/pnp undo` work from chat.

## H. Enabling addons
- [ ] 31. On a character where e.g. Skada is **disabled**, load a preset with only Skada ticked.
      The summary says Skada will be enabled. After the first reload, click **Finish & Reload**.
      Skada then has your settings.

## I. Reload survival
- [ ] 32. After any load, `/reload` twice more: the loaded settings are still there.
- [ ] 33. Optional: disable **PlugAndPlay Early Loader** and repeat a load. If an addon overwrote
      its settings, you get a "One more reload needed" window. Re-enable the loader afterwards.

## J. Combat and slash commands
- [ ] 34. In combat: the window shows a red notice, load/save buttons are greyed out, and a summary
      left open can't be applied. They work again after combat.
- [ ] 35. `/pnp load <name> : ElvUI, keybinds`, `/pnp update <name> : WeakAuras`,
      `/pnp custom Test = <name> : bars, macros`, `/pnp rename Test = Test2` and `/pnp delete Test2`
      all work.
- [ ] 36. Old commands still work: `/pnp save`, `/pnp load`, `/pnp restore`, `/pnp list`,
      `/pnp info`, `/pnp delete`, `/pnp exclude/include/addvar`.

## K. Sync
- [ ] 37. Log out to the login screen and run **PlugAndPlay Sync.bat**: it copies to the other
      accounts.
- [ ] 38. On another account: presets **and custom presets** are in the window.

## L. The 2.1 fix (do this one first)
- [ ] 39. `/pnp list` shows your presets and "Space used".
- [ ] 40. Load a full preset, let it reload, open `/pnp`: all presets, **Original backup** and
      **Undo last load** are still there.
- [ ] 41. `/reload` twice more and check again.

## M. New in 2.2
- [ ] 42. **Save only some parts...**: tick two parts, **Save Ticked**, name it. After the reload it is
      under PARTIAL SAVES with only those parts, and loads.
- [ ] 43. On a hunter, load a warrior preset with only WeakAuras ticked. The summary says how many are
      added and that nothing is removed. After the reload `/wa` shows both sets, groups intact.
- [ ] 44. Log the warrior on the same account: both sets are there without loading anything.
- [ ] 45. The WeakAuras button in the summary switches modes and the numbers change.
- [ ] 46. **Undo** removes the added auras again.
