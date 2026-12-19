--[[ PlugAndPlay  (WoW 3.3.5a)
  Save EVERYTHING (all addon settings, ElvUI/WeakAuras/Skada/DBM..., keybinds,
  macros, action bars, CVars, chat setup, enabled addons) as a named preset,
  and load it on any character, on any account.

  /pnp save <name>      save current setup as a preset (then reloads so it is written to disk)
  /pnp load <name>      load a preset onto this character (backs up the current setup first)
  /pnp restore          put this character back exactly how it was before your first /pnp load
  /pnp list             list presets and backups
  /pnp info <name>      show what a preset contains
  /pnp delete <name>    delete a preset
  /pnp exclude <Var>    never save/load this SavedVariable (e.g. a huge cache)
  /pnp include <Var>    undo an exclude (also re-enables the default-excluded caches)
  /pnp addvar <Var>     also save a global variable that isn't in the auto-generated list
]]

local ADDON       = "PlugAndPlay"
local STORE_ADDON = "PlugAndPlay_Store"

-- Big caches / logs that are NOT settings. Saving them would make presets huge.
-- Use /pnp include <Var> to save one anyway.
local DEFAULT_EXCLUDE = {
	PlugAndPlayStore = true, PlugAndPlayDB = true,
	QuestieConfig = true, QuestieConfigCharacter = true,            -- Questie quest DB cache (~15 MB) + quest progress
	WeakAurasArchive = true, WeakAurasOptionsSaved = true,          -- WA archive + spell/icon cache (not your auras)
	AUCTIONATOR_PRICE_DATABASE = true, AUCTIONATOR_PRICING_HISTORY = true, AUCTIONATOR_MEAN_PRICE_DATABASE = true,
	GatherItems = true, GatherDrops = true, Gatherer_DropRates = true, LibSwagData = true,
	GatherMateHerbDB = true, GatherMateMineDB = true, GatherMateFishDB = true, GatherMateGasDB = true, GatherMateTreasureDB = true,
	coolstatsCacheDB = true, BugGrabberDB = true,
	NLM_Raids = true, NLM_Players = true, RCLootCouncilLootDB = true, SkadaStorageDB = true,
}

local CVARS = {
	"autoLootDefault","autoSelfCast","autoDismount","autoDismountFlying","autoClearAFK","autoQuestWatch","autoQuestProgress",
	"lootUnderMouse","interactOnLeftClick","blockTrades","deselectOnClick","stopAutoAttackOnTargetChange","assistAttack",
	"autoRangedCombat","ActionButtonUseKeyDown","lockActionBars","alwaysShowActionBars","secureAbilityToggle",
	"cameraDistanceMax","cameraDistanceMaxFactor","cameraDistanceMoveSpeed","cameraSmoothStyle","cameraYawMoveSpeed",
	"cameraPitchMoveSpeed","cameraWaterCollision","cameraTerrainTilt","cameraBobbing","mouseSpeed","mouseInvertPitch",
	"uiScale","useUiScale",
	"nameplateShowEnemies","nameplateShowFriends","nameplateShowEnemyGuardians","nameplateShowEnemyPets","nameplateShowEnemyTotems",
	"nameplateShowFriendlyGuardians","nameplateShowFriendlyPets","nameplateShowFriendlyTotems","nameplateAllowOverlap","spreadnameplates",
	"showTargetOfTarget","targetOfTargetMode","showTargetCastbar","showVKeyCastbar","fullSizeFocusFrame",
	"UnitNameOwn","UnitNameNPC","UnitNamePlayerGuild","UnitNamePlayerPVPTitle","UnitNameFriendlyPlayerName","UnitNameEnemyPlayerName",
	"UnitNameFriendlyPetName","UnitNameEnemyPetName","UnitNameFriendlyGuardianName","UnitNameFriendlyTotemName",
	"UnitNameEnemyGuardianName","UnitNameEnemyTotemName",
	"CombatDamage","CombatHealing","CombatLogPeriodicSpells","PetMeleeDamage","enableCombatText","combatTextFloatMode",
	"fctCombatState","fctDodgeParryMiss","fctDamageReduction","fctRepChanges","fctReactives","fctFriendlyHealers","fctComboPoints",
	"fctLowManaHealth","fctEnergyGains","fctPeriodicEnergyGains","fctHonorGains","fctAuras","fctSpellMechanics","fctSpellMechanicsOther",
	"chatStyle","chatBubbles","chatBubblesParty","profanityFilter","showTimestamps","WholeChatWindowClickable","conversationMode",
	"whisperMode","removeChatDelay","chatMouseScroll",
	"buffDurations","consolidateBuffs","showPartyBackground","hidePartyInRaid","showRaidRange","showArenaEnemyFrames",
	"showPartyPets","showDispelDebuffs","showCastableBuffs","displaySpellActivationOverlays","spellActivationOverlayOpacity",
	"rotateMinimap","statusBarText","statusText","xpBarText","showNewbieTips","showTutorials","showGameTips",
	"threatShowNumeric","threatPlaySounds","threatWarning","colorblindMode","movieSubtitle","emphasizeMySpellEffects",
	"UberTooltips","showLootSpam","scriptErrors","ShowClassColorInNameplate","showPlayerTitles","showQuestTrackingTooltips",
}

----------------------------------------------------------------------------- helpers
local function Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cff33ff99PlugAndPlay|r: "..tostring(msg)) end

local timers = CreateFrame("Frame")
local pendingTimers = {}
timers:SetScript("OnUpdate", function(self, el)
	for i = #pendingTimers, 1, -1 do
		local t = pendingTimers[i]
		t.left = t.left - el
		if t.left <= 0 then table.remove(pendingTimers, i); t.fn() end
	end
end)
local function After(sec, fn) pendingTimers[#pendingTimers + 1] = { left = sec, fn = fn } end

local function Copy(v, seen)
	local tv = type(v)
	if tv ~= "table" then
		if tv == "string" or tv == "number" or tv == "boolean" then return v end
		return nil -- functions / userdata / frames can't be saved
	end
	seen = seen or {}
	if seen[v] then return seen[v] end
	local r = {}
	seen[v] = r
	for k, val in pairs(v) do
		local kt = type(k)
		if kt == "string" or kt == "number" or kt == "boolean" then
			local c = Copy(val, seen)
			if c ~= nil then r[k] = c end
		end
	end
	return r
end

local function CharInfo()
	local _, class = UnitClass("player")
	local _, race = UnitRace("player")
	return { name = UnitName("player"), realm = GetRealmName(), class = class, race = race,
		faction = UnitFactionGroup("player") or "Neutral" }
end
local function CharKey(c) c = c or CharInfo(); return c.name.." - "..c.realm end

local function Installed(addon)
	if not addon then return false end
	local name, _, _, _, _, reason = GetAddOnInfo(addon)
	return name ~= nil and reason ~= "MISSING"
end

-- make sure an addon's saved variables are in memory (load-on-demand addons)
local function EnsureLoaded(addon, allowEnable)
	if not addon then return false end
	if IsAddOnLoaded(addon) then return true end
	if not Installed(addon) or not IsAddOnLoadOnDemand(addon) then return false end
	local _, _, _, enabled = GetAddOnInfo(addon)
	if not enabled then
		if not allowEnable then return false end
		EnableAddOn(addon)
	end
	local ok = LoadAddOn(addon)
	return ok and true or false
end

----------------------------------------------------------------------------- store
local function LoadStore()
	if not IsAddOnLoaded(STORE_ADDON) then
		local ok, reason = LoadAddOn(STORE_ADDON)
		if not ok then
			EnableAddOn(STORE_ADDON)
			ok, reason = LoadAddOn(STORE_ADDON)
		end
		if not ok then
			Print("|cffff4444Can't load "..STORE_ADDON.." ("..tostring(reason).."). Make sure that folder is in Interface\\AddOns and enabled.|r")
			return nil
		end
	end
	PlugAndPlayStore = PlugAndPlayStore or {}
	local s = PlugAndPlayStore
	s.presets  = s.presets  or {}
	s.backups  = s.backups  or {}
	s.loadedOn = s.loadedOn or {}
	s.exclude  = s.exclude  or {}  -- [var] = true (excluded) / false (force include)
	s.extraVars = s.extraVars or {}
	s.pnpStoreStamp = s.pnpStoreStamp or 0
	return s
end
-- the sync script copies the store with the highest stamp to every account
local function Touch(s) s.pnpStoreStamp = math.max(time(), (s.pnpStoreStamp or 0) + 1) end

local function FindPreset(s, name)
	if not name or name == "" then return nil end
	if s.presets[name] then return name, s.presets[name] end
	local l = name:lower()
	for k, v in pairs(s.presets) do if k:lower() == l then return k, v end end
end

local function IsExcluded(s, var)
	if s.exclude[var] ~= nil then return s.exclude[var] end
	return DEFAULT_EXCLUDE[var] or false
end

local function ParseVarList(str, into)
	if not str then return end
	for v in str:gmatch("[^,%s]+") do into[#into + 1] = v end
end

-- every SavedVariable we know about: { var, addon, pc }
local function GatherVars(s)
	local list, seen = {}, {}
	local function add(var, addon, pc)
		if seen[var] or IsExcluded(s, var) then return end
		seen[var] = true
		list[#list + 1] = { var = var, addon = addon, pc = pc }
	end
	local known = PlugAndPlay_SVList or {}
	for addon, e in pairs(known) do
		if Installed(addon) then
			for _, v in ipairs(e.sv or {}) do add(v, addon, false) end
			for _, v in ipairs(e.pc or {}) do add(v, addon, true) end
		end
	end
	-- addons installed after the list was generated (best effort)
	for i = 1, GetNumAddOns() do
		local name = GetAddOnInfo(i)
		if name and not known[name] then
			local ok, a = pcall(GetAddOnMetadata, name, "SavedVariables")
			local ok2, b = pcall(GetAddOnMetadata, name, "SavedVariablesPerCharacter")
			local t1, t2 = {}, {}
			if ok then ParseVarList(a, t1) end
			if ok2 then ParseVarList(b, t2) end
			for _, v in ipairs(t1) do add(v, name, false) end
			for _, v in ipairs(t2) do add(v, name, true) end
		end
	end
	for v in pairs(s.extraVars) do add(v, nil, false) end
	return list
end

----------------------------------------------------------------------------- keybinds
local ALL_KEYS
local function AllKeys()
	if ALL_KEYS then return ALL_KEYS end
	local base = {}
	for c in ("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"):gmatch(".") do base[#base + 1] = c end
	for i = 1, 19 do base[#base + 1] = "F"..i end
	for i = 0, 9 do base[#base + 1] = "NUMPAD"..i end
	for i = 1, 31 do base[#base + 1] = "BUTTON"..i end
	for _, k in ipairs({ "NUMPADDIVIDE","NUMPADMULTIPLY","NUMPADMINUS","NUMPADPLUS","NUMPADDECIMAL","NUMLOCK","ENTER","SPACE",
		"TAB","ESCAPE","BACKSPACE","INSERT","DELETE","HOME","END","PAGEUP","PAGEDOWN","UP","DOWN","LEFT","RIGHT","PRINTSCREEN",
		"SCROLLLOCK","PAUSE","CAPSLOCK","MOUSEWHEELUP","MOUSEWHEELDOWN","`","-","=","[","]","\\",";","'",",",".","/" }) do
		base[#base + 1] = k
	end
	ALL_KEYS = {}
	for _, mod in ipairs({ "", "ALT-", "CTRL-", "SHIFT-", "ALT-CTRL-", "ALT-SHIFT-", "CTRL-SHIFT-", "ALT-CTRL-SHIFT-" }) do
		for _, k in ipairs(base) do ALL_KEYS[#ALL_KEYS + 1] = mod..k end
	end
	return ALL_KEYS
end

local function CurrentBindings()
	local map = {}
	for _, key in ipairs(AllKeys()) do
		local a = GetBindingAction(key)
		if a and a ~= "" then map[key] = a end
	end
	for i = 1, GetNumBindings() do
		local t = { GetBinding(i) }
		local cmd = t[1]
		for j = 2, #t do
			local key = t[j]
			if key and key ~= "" and cmd and cmd:sub(1, 7) ~= "HEADER_" then map[key] = cmd end
		end
	end
	return map
end

local function SaveBindingsData()
	return { set = GetCurrentBindingSet(), map = CurrentBindings() }
end

local function BindKey(key, cmd)
	local f, b = cmd:match("^CLICK (.+):([^:]+)$")
	if f then return SetBindingClick(key, f, b) end
	local x = cmd:match("^SPELL (.+)$");  if x then return SetBindingSpell(key, x) end
	x = cmd:match("^ITEM (.+)$");         if x then return SetBindingItem(key, x) end
	x = cmd:match("^MACRO (.+)$");        if x then return SetBindingMacro(key, x) end
	return SetBinding(key, cmd)
end

local function ApplyBindings(data, setToUse)
	if not data or not data.map then return 0 end
	local cur, n = CurrentBindings(), 0
	for key, cmd in pairs(cur) do
		if data.map[key] ~= cmd then SetBinding(key) end -- unbind keys the preset doesn't use
	end
	for key, cmd in pairs(data.map) do
		if cur[key] ~= cmd then pcall(BindKey, key, cmd) end
		n = n + 1
	end
	local set = setToUse or 2 -- 2 = character specific: never touches the account-wide set
	if set == 1 then LoadBindings(1) end
	SaveBindings(set)
	return n
end

----------------------------------------------------------------------------- macros
local NUM_ACC  = MAX_ACCOUNT_MACROS or 36
local NUM_CHAR = MAX_CHARACTER_MACROS or 18

local function SaveMacros()
	local m = { account = {}, char = {} }
	for i = 1, NUM_ACC do
		local name, tex, body = GetMacroInfo(i)
		if name then m.account[#m.account + 1] = { name = name, icon = tex, body = body or "" } end
	end
	for i = NUM_ACC + 1, NUM_ACC + NUM_CHAR do
		local name, tex, body = GetMacroInfo(i)
		if name then m.char[#m.char + 1] = { name = name, icon = tex, body = body or "" } end
	end
	return m
end

local function ApplyMacros(m)
	if not m then return 0 end
	if MacroFrame and MacroFrame:IsShown() then HideUIPanel(MacroFrame) end
	local icons = {}
	for i = 1, GetNumMacroIcons() do
		local tex = GetMacroIconInfo(i)
		if tex then icons[tex:lower()] = icons[tex:lower()] or i end
	end
	local function iconIndex(tex)
		if not tex then return 1 end
		tex = tex:lower()
		return icons[tex] or icons["interface\\icons\\"..tex] or 1
	end
	for i = NUM_ACC + NUM_CHAR, 1, -1 do
		if GetMacroInfo(i) then DeleteMacro(i) end
	end
	local n = 0
	for _, e in ipairs(m.account or {}) do
		if pcall(CreateMacro, e.name, iconIndex(e.icon), e.body, nil, nil) then n = n + 1 end
	end
	for _, e in ipairs(m.char or {}) do
		-- 4th/5th arg = per-character (covers both CreateMacro signatures)
		if pcall(CreateMacro, e.name, iconIndex(e.icon), e.body, 1, 1) then n = n + 1 end
	end
	return n
end

----------------------------------------------------------------------------- action bars
local MAX_SLOT = 144

local function SaveActions()
	local a = {}
	for slot = 1, MAX_SLOT do
		if HasAction(slot) then
			local t, id, sub, extra = GetActionInfo(slot)
			if t == "spell" then
				local name, rank = GetSpellName(id, BOOKTYPE_SPELL)
				if not name and extra then name, rank = GetSpellInfo(extra) end
				if name then a[slot] = { t = "spell", name = name, rank = rank } end
			elseif t == "item" then
				a[slot] = { t = "item", id = id }
			elseif t == "macro" then
				local name, _, body = GetMacroInfo(id)
				if name then a[slot] = { t = "macro", name = name, body = body } end
			elseif t == "companion" then
				a[slot] = { t = "companion", sub = sub, sid = extra }
			elseif t == "equipmentset" then
				a[slot] = { t = "equipmentset", name = id }
			end
		end
	end
	local b1, b2, s1, s2, always = GetActionBarToggles()
	local function f(x) return x and 1 or 0 end
	return { slots = a, toggles = { f(b1), f(b2), f(s1), f(s2), f(always) } }
end

local function ApplyActions(data)
	if not data or not data.slots then return 0, 0 end
	local book = {}
	local i = 1
	while true do
		local name, rank = GetSpellName(i, BOOKTYPE_SPELL)
		if not name then break end
		book[name] = book[name] or {}
		table.insert(book[name], { i = i, rank = rank })
		i = i + 1
	end
	local placed, missed = 0, 0
	for slot = 1, MAX_SLOT do
		ClearCursor()
		local e = data.slots[slot]
		if e then
			if e.t == "spell" then
				local list = book[e.name]
				if list then
					local pick = list[#list].i -- highest rank by default
					for _, r in ipairs(list) do if r.rank == e.rank then pick = r.i end end
					PickupSpell(pick, BOOKTYPE_SPELL)
				end
			elseif e.t == "item" then
				PickupItem(e.id)
			elseif e.t == "macro" then
				local idx = GetMacroIndexByName(e.name)
				if idx and idx > 0 then PickupMacro(idx) end
			elseif e.t == "companion" and e.sub then
				for c = 1, GetNumCompanions(e.sub) do
					local _, _, sid = GetCompanionInfo(e.sub, c)
					if sid == e.sid then PickupCompanion(e.sub, c); break end
				end
			elseif e.t == "equipmentset" then
				PickupEquipmentSetByName(e.name)
			end
			if GetCursorInfo() then
				PlaceAction(slot); placed = placed + 1
			else
				missed = missed + 1
				if HasAction(slot) then PickupAction(slot) end -- clear: don't leave the old char's action there
			end
		elseif HasAction(slot) then
			PickupAction(slot)
		end
		ClearCursor()
	end
	if data.toggles then
		local t = data.toggles
		local function f(x) if x == 1 then return 1 end end
		pcall(SetActionBarToggles, f(t[1]), f(t[2]), f(t[3]), f(t[4]), f(t[5]))
		if MultiActionBar_Update then pcall(MultiActionBar_Update) end
	end
	return placed, missed
end

----------------------------------------------------------------------------- cvars / chat / addon states
local function SaveCVars()
	local c = {}
	for _, name in ipairs(CVARS) do
		local ok, v = pcall(GetCVar, name)
		if ok and v ~= nil then c[name] = v end
	end
	return c
end
local function ApplyCVars(c)
	for name, v in pairs(c or {}) do pcall(SetCVar, name, v) end
end

local function SaveChat()
	local out = {}
	for i = 1, (NUM_CHAT_WINDOWS or 10) do
		local name, size, _, _, _, _, shown, locked, docked = GetChatWindowInfo(i)
		if name then
			out[i] = { name = name, size = size, shown = shown and true or false, docked = docked,
				msgs = { GetChatWindowMessages(i) }, chans = { GetChatWindowChannels(i) } }
		end
	end
	return out
end
local function ApplyChat(chat)
	if not chat then return end
	for i, e in pairs(chat) do
		local f = _G["ChatFrame"..i]
		if f and (e.shown or e.docked) then
			pcall(function()
				if e.name and e.name ~= "" and FCF_SetWindowName then FCF_SetWindowName(f, e.name) end
				ChatFrame_RemoveAllMessageGroups(f)
				for _, g in ipairs(e.msgs or {}) do ChatFrame_AddMessageGroup(f, g) end
				if ChatFrame_RemoveAllChannels then ChatFrame_RemoveAllChannels(f) end
				for j = 1, #(e.chans or {}), 2 do ChatFrame_AddChannel(f, e.chans[j]) end
			end)
		end
	end
end

local SELF = { [ADDON] = true, [STORE_ADDON] = true }
local function SaveAddonStates()
	local t = {}
	for i = 1, GetNumAddOns() do
		local name, _, _, enabled = GetAddOnInfo(i)
		if name and not SELF[name] then t[name] = enabled and true or false end
	end
	return t
end
local function ApplyAddonStates(t)
	if not t then return end
	for name, en in pairs(t) do
		if not SELF[name] and Installed(name) then
			if en then EnableAddOn(name) else DisableAddOn(name) end
		end
	end
end

----------------------------------------------------------------------------- character remapping
-- Makes saved data that was keyed to the old character also apply to the new one:
-- AceDB (ElvUI, Skada, Postal, Mapster...): profileKeys / char / realm / class sections,
-- plus generic  t["Name - Realm"], t["Name-Realm"], t[Realm][Name]  patterns.
local function Remap(root, o, n)
	if type(root) ~= "table" then return end
	local oKey, nKey = o.name.." - "..o.realm, n.name.." - "..n.realm
	local oKey2, nKey2 = o.name.."-"..o.realm, n.name.."-"..n.realm
	local sameChar = (oKey == nKey)
	local visited = {}
	local function cp(t, ko, kn)
		if ko and kn and ko ~= kn and t[ko] ~= nil then t[kn] = Copy(t[ko]) end
	end
	local function walk(t, depth)
		if visited[t] or depth > 50 then return end
		visited[t] = true
		if type(t.profileKeys) == "table" then
			local pk = t.profileKeys
			if not sameChar then
				if pk[oKey] ~= nil then pk[nKey] = pk[oKey]
				elseif type(t.profiles) == "table" and t.profiles[oKey] ~= nil then pk[nKey] = oKey end
			end
			local function sec(name, ko, kn) if type(t[name]) == "table" then cp(t[name], ko, kn) end end
			sec("char", oKey, nKey)
			sec("realm", o.realm, n.realm)
			sec("class", o.class, n.class)
			sec("race", o.race, n.race)
			sec("faction", o.faction, n.faction)
			sec("factionrealm", o.faction.." - "..o.realm, n.faction.." - "..n.realm)
		elseif not sameChar then
			cp(t, oKey, nKey)
			cp(t, oKey2, nKey2)
			local rt = rawget(t, o.realm)
			if type(rt) == "table" and rt[o.name] ~= nil then
				if t[n.realm] == nil then t[n.realm] = {} end
				if type(t[n.realm]) == "table" then t[n.realm][n.name] = Copy(rt[o.name]) end
			end
		end
		local kids = {}
		for _, v in pairs(t) do if type(v) == "table" then kids[#kids + 1] = v end end
		for k = 1, #kids do walk(kids[k], depth + 1) end
	end
	walk(root, 0)
end

----------------------------------------------------------------------------- build / apply preset
local function BuildPreset(s, label)
	local p = { meta = CharInfo(), sv = {}, svInfo = {} }
	p.meta.time = time()
	p.meta.date = date("%Y-%m-%d %H:%M")
	p.meta.label = label
	local count = 0
	for _, e in ipairs(GatherVars(s)) do
		if e.addon and not IsAddOnLoaded(e.addon) then EnsureLoaded(e.addon, false) end
		local v = _G[e.var]
		if v ~= nil then
			p.sv[e.var] = Copy(v)
			p.svInfo[e.var] = { addon = e.addon, pc = e.pc }
			count = count + 1
		end
	end
	p.bindings = SaveBindingsData()
	p.macros   = SaveMacros()
	p.actions  = SaveActions()
	p.cvars    = SaveCVars()
	p.chat     = SaveChat()
	p.addons   = SaveAddonStates()
	p.meta.svCount = count
	return p
end

-- addons the preset has settings for that are enabled now but only get loaded after a reload
local function NeedsSecondPass(p)
	for _, info in pairs(p.svInfo or {}) do
		local a = info.addon
		if a and Installed(a) and not IsAddOnLoaded(a) and not IsAddOnLoadOnDemand(a) then
			local _, _, _, enabled = GetAddOnInfo(a)
			if enabled then return true end
		end
	end
end

local prepared -- [var] = table ready to be written on logout
local logoutFrame
local function ReapplyOnLogout()
	if not prepared then return end
	for var, val in pairs(prepared) do _G[var] = val end
end

local function ApplySavedVariables(p)
	local o, n = p.meta, CharInfo()
	prepared = {}
	local count = 0
	for var, data in pairs(p.sv) do
		local info = p.svInfo[var] or {}
		if info.addon then EnsureLoaded(info.addon, true) end
		if not info.addon or IsAddOnLoaded(info.addon) then
			local val = Copy(data)
			if type(val) == "table" then Remap(val, o, n) end
			prepared[var] = val
			_G[var] = val
			count = count + 1
		end
	end
	-- registered last = runs after other addons' logout code, so our data is what gets written
	logoutFrame = logoutFrame or CreateFrame("Frame")
	logoutFrame:UnregisterAllEvents()
	logoutFrame:RegisterEvent("PLAYER_LOGOUT")
	logoutFrame:SetScript("OnEvent", ReapplyOnLogout)
	return count
end

----------------------------------------------------------------------------- commands
local function Notice(msg) PlugAndPlayDB = PlugAndPlayDB or {}; PlugAndPlayDB.notice = msg end

local function DoSave(name)
	if InCombatLockdown() then return Print("Not in combat.") end
	local s = LoadStore(); if not s then return end
	name = (name and name ~= "") and name or UnitName("player")
	local existing = FindPreset(s, name)
	if existing then name = existing end
	Print("Saving preset |cffffff00"..name.."|r ... (the game may freeze for a few seconds)")
	local p = BuildPreset(s, name)
	s.presets[name] = p
	Touch(s)
	local msg = string.format("Saved preset |cffffff00%s|r: %d addon variables, %d keybinds, %d macros, action bars, CVars, chat.",
		name, p.meta.svCount, (function() local c = 0; for _ in pairs(p.bindings.map) do c = c + 1 end; return c end)(),
		#p.macros.account + #p.macros.char)
	Notice(msg.." Written to disk. (Run 'PlugAndPlay Sync.bat' to copy it to your other accounts.)")
	Print(msg.." Reloading to write it to disk...")
	After(1, ReloadUI)
end

local function DoLoad(name, opts)
	opts = opts or {}
	PlugAndPlayDB = PlugAndPlayDB or {}
	if InCombatLockdown() then return Print("Not in combat.") end
	local s = LoadStore(); if not s then return end
	local ck = CharKey()
	local p, realName
	if opts.isRestore then
		p = s.backups[ck]; realName = "backup of "..ck
		if not p then return Print("No backup exists for "..ck..".") end
	else
		realName, p = FindPreset(s, name)
		if not p then return Print("No preset called '"..tostring(name).."'. Type /pnp list") end
	end

	if not opts.phase2 then
		-- 1) back up this character first (only the ORIGINAL setup, never a preset we loaded on top)
		if not opts.isRestore and not s.loadedOn[ck] then
			Print("Backing up this character's current setup first...")
			s.backups[ck] = BuildPreset(s, "backup")
			Touch(s)
		end
		-- 2) enabled/disabled addons
		ApplyAddonStates(p.addons)
		if NeedsSecondPass(p) then
			PlugAndPlayDB.pending = { char = ck, name = realName, isRestore = opts.isRestore, t = time() }
			Notice("Step 1/2 done (addons enabled). Applying the rest...")
			Print("Enabling addons first, reloading, then finishing automatically...")
			After(1, ReloadUI)
			return
		end
	end

	local nMacros = ApplyMacros(p.macros)
	local placed, missed = ApplyActions(p.actions)
	local nBinds = ApplyBindings(p.bindings, opts.isRestore and p.bindings and p.bindings.set or 2)
	ApplyCVars(p.cvars)
	ApplyChat(p.chat)
	local nVars = ApplySavedVariables(p)

	if opts.isRestore then s.loadedOn[ck] = nil else s.loadedOn[ck] = realName end
	Touch(s)
	PlugAndPlayDB.pending = nil
	local msg = string.format("Loaded |cffffff00%s|r: %d addon variables, %d keybinds, %d macros, %d action slots%s.",
		realName, nVars, nBinds, nMacros, placed, missed > 0 and (" (|cffff8800"..missed.." spells/items this character doesn't have|r)") or "")
	if not opts.isRestore then msg = msg.." Original setup is backed up: /pnp restore" end
	Notice(msg)
	Print(msg.." Reloading...")
	After(1, ReloadUI)
end

local function Confirm(text, fn)
	StaticPopupDialogs["PLUGANDPLAY_CONFIRM"] = StaticPopupDialogs["PLUGANDPLAY_CONFIRM"] or {
		text = "%s", button1 = YES, button2 = NO, timeout = 0, whileDead = 1, hideOnEscape = 1,
		OnAccept = function(self) if self.data then self.data() end end,
	}
	local d = StaticPopup_Show("PLUGANDPLAY_CONFIRM", text)
	if d then d.data = fn end
end

local function Count(t) local c = 0; for _ in pairs(t or {}) do c = c + 1 end; return c end

local function DoList()
	local s = LoadStore(); if not s then return end
	local names = {}
	for k in pairs(s.presets) do names[#names + 1] = k end
	table.sort(names)
	Print("Presets ("..#names.."):")
	for _, k in ipairs(names) do
		local m = s.presets[k].meta
		Print("  |cffffff00"..k.."|r - from "..m.name.." ("..m.realm..", "..(m.class or "?")..") "..(m.date or ""))
	end
	if Count(s.backups) > 0 then
		Print("Backups (one per character, used by /pnp restore):")
		for ck, b in pairs(s.backups) do
			Print("  "..ck.." - "..(b.meta.date or "")..(s.loadedOn[ck] and (" |cffff8800(currently wearing '"..s.loadedOn[ck].."')|r") or ""))
		end
	end
end

local function DoInfo(name)
	local s = LoadStore(); if not s then return end
	local real, p = FindPreset(s, name)
	if not p then return Print("No preset '"..tostring(name).."'.") end
	local m = p.meta
	Print("|cffffff00"..real.."|r: "..m.name.." - "..m.realm.." ("..(m.race or "?").." "..(m.class or "?")..") saved "..(m.date or ""))
	local vars = {}
	for v in pairs(p.sv) do vars[#vars + 1] = v end
	table.sort(vars)
	Print(#vars.." addon variables: "..table.concat(vars, ", "))
	Print(Count(p.bindings and p.bindings.map).." keybinds, "..(#p.macros.account).." account + "..(#p.macros.char).." character macros, "
		..Count(p.actions and p.actions.slots).." action slots, "..Count(p.cvars).." CVars.")
end

local function Help()
	Print("Commands (/pnp or /preset):")
	Print("  /pnp save <name>  - save everything as a preset (reloads UI)")
	Print("  /pnp load <name>  - load a preset onto this character (auto-backup, reloads UI)")
	Print("  /pnp restore      - put this character back to how it was before /pnp load")
	Print("  /pnp list | info <name> | delete <name>")
	Print("  /pnp exclude <Var> | include <Var> | addvar <Var>")
end

SLASH_PLUGANDPLAY1 = "/pnp"
SLASH_PLUGANDPLAY2 = "/preset"
SlashCmdList["PLUGANDPLAY"] = function(input)
	input = (input or ""):gsub("^%s+", ""):gsub("%s+$", "")
	local cmd, rest = input:match("^(%S+)%s*(.*)$")
	cmd = (cmd or ""):lower()
	if cmd == "save" then
		DoSave(rest)
	elseif cmd == "load" then
		if rest == "" then return Print("Usage: /pnp load <name>") end
		Confirm("Load preset '"..rest.."' onto this character?\n\nThis replaces ALL addon settings, keybinds, macros and action bars. "
			.."The current setup is backed up first (/pnp restore).\nYour UI will reload.", function() DoLoad(rest) end)
	elseif cmd == "restore" then
		Confirm("Restore this character's original setup from its backup?\nYour UI will reload.", function() DoLoad(nil, { isRestore = true }) end)
	elseif cmd == "list" or cmd == "ls" then
		DoList()
	elseif cmd == "info" then
		DoInfo(rest)
	elseif cmd == "delete" or cmd == "del" then
		local s = LoadStore(); if not s then return end
		local real = FindPreset(s, rest)
		if not real then return Print("No preset '"..rest.."'.") end
		s.presets[real] = nil; Touch(s)
		Print("Deleted '"..real.."'. It is removed from disk at your next reload/logout.")
	elseif cmd == "exclude" or cmd == "include" or cmd == "addvar" then
		local s = LoadStore(); if not s then return end
		if rest == "" then return Print("Usage: /pnp "..cmd.." <VariableName>") end
		if cmd == "exclude" then s.exclude[rest] = true
		elseif cmd == "include" then s.exclude[rest] = false
		else s.extraVars[rest] = true end
		Touch(s)
		Print(cmd.." "..rest..": ok (applies to future saves).")
	else
		Help()
	end
end

----------------------------------------------------------------------------- login
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_ENTERING_WORLD")
	PlugAndPlayDB = PlugAndPlayDB or {}
	local db = PlugAndPlayDB
	if db.notice then
		local n = db.notice; db.notice = nil
		After(3, function() Print(n) end)
	end
	local pend = db.pending
	if pend then
		if pend.char ~= CharKey() or (time() - (pend.t or 0)) > 600 then
			db.pending = nil
		else
			After(4, function()
				local function go() DoLoad(pend.name, { phase2 = true, isRestore = pend.isRestore }) end
				if InCombatLockdown() then
					Print("Will finish loading the preset after combat.")
					local f = CreateFrame("Frame")
					f:RegisterEvent("PLAYER_REGEN_ENABLED")
					f:SetScript("OnEvent", function(fr) fr:UnregisterAllEvents(); go() end)
				else
					go()
				end
			end)
		end
	end
end)
