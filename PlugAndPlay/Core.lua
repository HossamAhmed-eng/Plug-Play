--[[ PlugAndPlay 2.0  (WoW 3.3.5a)
  Save your whole setup as presets and load all of it, or only the parts you pick, on any
  character and account. This file is the engine and the slash commands; UI.lua is the window.
]]

PlugAndPlay = PlugAndPlay or {}
local P = PlugAndPlay
P.VERSION = "2.2"

local ADDON       = "PlugAndPlay"
local STORE_ADDON = "PlugAndPlay_Store"
P.ADDON, P.STORE_ADDON = ADDON, STORE_ADDON

-- Big caches / logs that are NOT settings. /pnp include <Var> to save one anyway.
local DEFAULT_EXCLUDE = {
	PlugAndPlayStore = true, PlugAndPlayDB = true,
	QuestieConfig = true, QuestieConfigCharacter = true,
	WeakAurasArchive = true, WeakAurasOptionsSaved = true,
	AUCTIONATOR_PRICE_DATABASE = true, AUCTIONATOR_PRICING_HISTORY = true, AUCTIONATOR_MEAN_PRICE_DATABASE = true,
	GatherItems = true, GatherDrops = true, Gatherer_DropRates = true, LibSwagData = true,
	GatherMateHerbDB = true, GatherMateMineDB = true, GatherMateFishDB = true, GatherMateGasDB = true, GatherMateTreasureDB = true,
	coolstatsCacheDB = true, BugGrabberDB = true,
	NLM_Raids = true, NLM_Players = true, RCLootCouncilLootDB = true, SkadaStorageDB = true, SkadaCharDB = true,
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

-- The fixed components. scope: char = only this character, mixed = account + character, pc = account/computer-wide
local CORE = {
	{ id = "keybinds",   label = "Keybinds",          field = "bindings", scope = "char",  aliases = { "binds", "keys", "bindings", "keybind" } },
	{ id = "macros",     label = "Macros",            field = "macros",   scope = "mixed", aliases = { "macro" } },
	{ id = "actionbars", label = "Action Bars",       field = "actions",  scope = "char",  aliases = { "bars", "actions", "action bars", "actionbar" } },
	{ id = "cvars",      label = "Interface Options", field = "cvars",    scope = "pc",    aliases = { "options", "interface", "interface options", "cvar" } },
	{ id = "chat",       label = "Chat",              field = "chat",     scope = "char",  aliases = { "chat windows", "chats" } },
	{ id = "addons",     label = "Enabled Addons",    field = "addons",   scope = "char",  aliases = { "enabled", "enabled addons", "addonlist", "addon list" } },
}
local CORE_BY_ID = {}
for _, c in ipairs(CORE) do CORE_BY_ID[c.id] = c end
P.CORE, P.CORE_BY_ID = CORE, CORE_BY_ID

----------------------------------------------------------------------------- helpers
local function Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cff33ff99PlugAndPlay|r: "..tostring(msg)) end
P.Print = Print

local timerFrame = CreateFrame("Frame")
local timers = {}
timerFrame:SetScript("OnUpdate", function(self, el)
	for i = #timers, 1, -1 do
		local t = timers[i]
		t.left = t.left - el
		if t.left <= 0 then table.remove(timers, i); t.fn() end
	end
end)
local function After(sec, fn) timers[#timers + 1] = { left = sec, fn = fn } end
P.After = After

-- Deep copy as a plain tree (the same shape WoW writes to disk). Skips functions/frames and loops.
local function Copy(v, path)
	local tv = type(v)
	if tv ~= "table" then
		if tv == "string" or tv == "number" or tv == "boolean" then return v end
		return nil
	end
	path = path or {}
	if path[v] then return nil end
	path[v] = true
	local r = {}
	for k, x in pairs(v) do
		local kt = type(k)
		if kt == "string" or kt == "number" or kt == "boolean" then
			local c = Copy(x, path)
			if c ~= nil then r[k] = c end
		end
	end
	path[v] = nil
	return r
end
P.Copy = Copy

-- Content fingerprint (keys, value types, strings, booleans, rounded numbers). Order-independent,
-- and it survives WoW's save/load round trip unchanged.
local M = 2147483629
local function StrHash(str)
	local h, n = #str, math.min(#str, 48)
	for i = 1, n do h = (h * 31 + str:byte(i)) % M end
	return h
end
local function Repr(x)
	local t = type(x)
	if t == "number" then return "n"..string.format("%.6g", x) end
	if t == "string" then return "s"..x end
	if t == "boolean" then return x and "T" or "F" end
	return t
end
local function Fingerprint(v)
	if type(v) ~= "table" then return v == nil and "nil" or Repr(v) end
	local c, sum = 0, 0
	local function walk(t, d)
		if d > 80 then return end
		for k, x in pairs(t) do
			c = c + 1
			local tx = type(x)
			sum = (sum + StrHash(d.."|"..Repr(k).."|"..(tx == "table" and "{" or Repr(x)))) % M
			if tx == "table" then walk(x, d + 1) end
		end
	end
	walk(v, 0)
	return "t"..c..":"..sum
end
P.Fingerprint = Fingerprint

local function Count(t) local c = 0; for _ in pairs(t or {}) do c = c + 1 end; return c end
P.Count = Count

local function CharInfo()
	local _, class = UnitClass("player")
	local _, race = UnitRace("player")
	return { name = UnitName("player"), realm = GetRealmName(), class = class, race = race,
		faction = UnitFactionGroup("player") or "Neutral" }
end
local function CharKey(c) c = c or CharInfo(); return c.name.." - "..c.realm end
P.CharInfo, P.CharKey = CharInfo, CharKey

local function Installed(addon)
	if not addon then return false end
	local name, _, _, _, _, reason = GetAddOnInfo(addon)
	return name ~= nil and reason ~= "MISSING"
end
P.Installed = Installed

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

-- ReloadUI only works straight from a click or key press on this client, so it is called directly.
-- If the client still blocks it, a button appears that reloads on click.
function P.Reload()
	ReloadUI()
	After(0.3, function()
		if P.ShowDialog then
			P.ShowDialog({ title = "Reload needed", short = true, ok = "Reload now", text = "Click to reload your UI and finish.", onOK = function() ReloadUI() end })
		else
			Print("Type /reload to finish.")
		end
	end)
end

local function Trim(s) return ((s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end
P.Trim = Trim

----------------------------------------------------------------------------- store
-- Total size allowed for the stored settings. 12 MB files were read back fine, 24 MB ones weren't.
P.LIMIT = 10 * 1000 * 1000
P.BROKEN_TEXT = "WoW couldn't read your preset file, so nothing can be saved or loaded right now. Your presets are still in the copies made by the sync: "
	.."close WoW completely, run 'PlugAndPlay Sync.bat' and log back in. To start over with no presets instead: /pnp resetstore"

local function MarkStore(s)
	if PlugAndPlayDB then PlugAndPlayDB.hasPresets = (next(s.presets) or next(s.backups)) and true or nil end
end

local function LoadStore(quiet)
	if not IsAddOnLoaded(STORE_ADDON) then
		local ok, reason = LoadAddOn(STORE_ADDON)
		if not ok then
			EnableAddOn(STORE_ADDON)
			ok, reason = LoadAddOn(STORE_ADDON)
		end
		if not ok then
			if not quiet then
				Print("|cffff4444Can't load "..STORE_ADDON.." ("..tostring(reason).."). Make sure that folder is in Interface\\AddOns.|r")
			end
			return nil
		end
	end
	-- The preset file exists but came back empty: WoW couldn't read it. Say so, and don't start a new one.
	if PlugAndPlayStore == nil and PlugAndPlayDB and PlugAndPlayDB.hasPresets then P.storeBroken = true end
	if P.storeBroken then
		if not quiet then Print("|cffff4444"..P.BROKEN_TEXT.."|r") end
		return nil
	end
	PlugAndPlayStore = PlugAndPlayStore or {}
	local s = PlugAndPlayStore
	s.presets   = s.presets   or {}
	s.custom    = s.custom    or {}
	s.backups   = s.backups   or {}
	s.undo      = s.undo      or {}
	s.loadedOn  = s.loadedOn  or {}
	s.exclude   = s.exclude   or {}
	s.extraVars = s.extraVars or {}
	s.pnpStoreStamp = s.pnpStoreStamp or 0
	s.pool      = s.pool      or {}
	s.schema = 3
	if P.PackOld(s) > 0 then P.Collect(s) end -- presets from older versions
	MarkStore(s)
	return s
end
P.LoadStore = LoadStore
local function Touch(s)
	s.pnpStoreStamp = math.max(time(), (s.pnpStoreStamp or 0) + 1)
	MarkStore(s)
end
-- true if the store still fits; prints why not otherwise
local function Fits(s)
	local size = P.Collect(s)
	if size <= P.LIMIT then return true end
	Print(string.format("|cffff4444Not enough room:|r your presets would take %.1f MB and WoW can only read back about %.0f MB. Nothing was changed. Delete a preset you don't need and try again.",
		size / 1000000, P.LIMIT / 1000000))
	return false
end
P.Touch = Touch

local function FindIn(t, name)
	if not name or name == "" then return nil end
	if t[name] then return name, t[name] end
	local l = name:lower()
	for k, v in pairs(t) do if k:lower() == l then return k, v end end
end
function P.FindPreset(s, name) return FindIn(s.presets, name) end
function P.FindCustom(s, name) return FindIn(s.custom, name) end
function P.NameTaken(s, name, except)
	local a = P.FindPreset(s, name); local b = P.FindCustom(s, name)
	if a and a ~= except then return a end
	if b and b ~= except then return b end
end
function P.ValidName(name)
	name = Trim(name)
	if name == "" then return nil, "The name can't be empty." end
	if name:find("[:=|]") then return nil, "Names can't contain : = or |" end
	if #name > 40 then return nil, "Keep the name under 40 characters." end
	return name
end
-- custom presets that point at a full preset
function P.Dependents(s, fullName)
	local list = {}
	for name, c in pairs(s.custom) do if c.base == fullName then list[#list + 1] = name end end
	table.sort(list)
	return list
end

local function IsExcluded(s, var)
	if s.exclude[var] ~= nil then return s.exclude[var] end
	return DEFAULT_EXCLUDE[var] or false
end

local function ParseVarList(str, into)
	if not str then return end
	for v in str:gmatch("[^,%s]+") do into[#into + 1] = v end
end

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

----------------------------------------------------------------------------- components
-- All DBM modules are one component; every other addon folder is its own component.
function P.Family(addon)
	if not addon then return "Other" end
	if addon == "DBM" or addon:find("^DBM%-") then return "DBM" end
	return addon
end
local function CompOfVar(p, var)
	local info = (p.svInfo and p.svInfo[var]) or (p.nilVars and p.nilVars[var])
	return "addon:"..P.Family(info and info.addon)
end
P.CompOfVar = CompOfVar

local function IsAce(t) return type(t) == "table" and type(t.profileKeys) == "table" end
P.IsAce = IsAce

function P.ListComponents(p)
	local out, seen = {}, {}
	for _, c in ipairs(CORE) do if p[c.field] then out[#out + 1] = c.id end end
	local addons = {}
	local function add(var) local id = CompOfVar(p, var); if not seen[id] then seen[id] = true; addons[#addons + 1] = id end end
	for var in pairs(p.packed or {}) do add(var) end
	for var in pairs(p.nilVars or {}) do add(var) end
	table.sort(addons, function(a, b) return a:lower() < b:lower() end)
	for _, id in ipairs(addons) do out[#out + 1] = id end
	return out
end

function P.CompLabel(id)
	if CORE_BY_ID[id] then return CORE_BY_ID[id].label end
	local fam = id:gsub("^addon:", "")
	if fam == "DBM" then return "DBM (all modules)" end
	if fam == "Other" then return "Other variables" end
	return fam
end

-- "char" / "account" / "mixed" / "pc"
function P.CompScope(p, id)
	if CORE_BY_ID[id] then return CORE_BY_ID[id].scope end
	local any, acc = false, false
	for var, info in pairs(p.svInfo or {}) do
		if CompOfVar(p, var) == id then
			any = true
			if not info.pc and not info.ace then acc = true end
		end
	end
	return acc and "account" or "char"
end

-- addon folders that belong to a component in this preset
function P.CompAddons(p, id)
	local list, seen = {}, {}
	local function add(info)
		local a = info and info.addon
		if a and not seen[a] then seen[a] = true; list[#list + 1] = a end
	end
	for var, info in pairs(p.svInfo or {}) do if CompOfVar(p, var) == id then add(info) end end
	for var, info in pairs(p.nilVars or {}) do if CompOfVar(p, var) == id then add(info) end end
	table.sort(list)
	return list
end

function P.CompInstalled(p, id)
	if CORE_BY_ID[id] or id == "addon:Other" then return true end
	for _, a in ipairs(P.CompAddons(p, id)) do if Installed(a) then return true end end
	return false
end

-- text like "ElvUI, keybinds, action bars" -> set of component ids
function P.MatchComponents(p, spec)
	local set, unknown = {}, {}
	local avail = P.ListComponents(p)
	for tok in (spec or ""):gmatch("[^,]+") do
		local t = Trim(tok):lower()
		if t ~= "" then
			local hit
			if t == "all" or t == "everything" then
				for _, id in ipairs(avail) do set[id] = true end
				hit = true
			end
			for _, id in ipairs(avail) do
				if not hit then
					local c = CORE_BY_ID[id]
					if id == t or P.CompLabel(id):lower() == t or id:gsub("^addon:", ""):lower() == t then hit = id end
					if not hit and c then for _, a in ipairs(c.aliases) do if a == t then hit = id end end end
					if hit and hit ~= true then set[hit] = true end
				end
			end
			if not hit then unknown[#unknown + 1] = Trim(tok) end
		end
	end
	return set, unknown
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

local function SaveBindingsData() return { set = GetCurrentBindingSet(), map = CurrentBindings() } end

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
		if data.map[key] ~= cmd then SetBinding(key) end
	end
	for key, cmd in pairs(data.map) do
		if cur[key] ~= cmd then pcall(BindKey, key, cmd) end
		n = n + 1
	end
	local set = setToUse or 2 -- 2 = character specific: the account-wide set is never touched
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
				local name, tex, body = GetMacroInfo(id)
				if name then a[slot] = { t = "macro", name = name, body = body or "", icon = tex } end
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

local function SpellBook()
	local book, i = {}, 1
	while true do
		local name, rank = GetSpellName(i, BOOKTYPE_SPELL)
		if not name then break end
		book[name] = book[name] or {}
		table.insert(book[name], { i = i, rank = rank })
		i = i + 1
	end
	return book
end

-- All macros by name. Several macros can share a name (many people name them all " "),
-- so buttons are matched on name AND text.
local function MacrosByName()
	local t = {}
	for i = 1, NUM_ACC + NUM_CHAR do
		local name, tex, body = GetMacroInfo(i)
		if name then
			t[name] = t[name] or {}
			table.insert(t[name], { i = i, body = Trim(body), icon = tex })
		end
	end
	return t
end
-- returns the macro's index; or nil and whether macros with that name exist
local function FindMacro(macros, e)
	local list = macros[e.name]
	if not list then return nil, false end
	if e.body then
		local want, first = Trim(e.body), nil
		for _, m in ipairs(list) do
			if m.body == want then
				if e.icon and m.icon == e.icon then return m.i, true end
				first = first or m.i
			end
		end
		if first then return first, true end
	end
	if #list == 1 then return list[1].i, true, e.body ~= nil end -- same name, text was changed
	return nil, true -- several with this name and none has the right text: don't guess
end

local function ApplyActions(data)
	if not data or not data.slots then return 0, 0 end
	local book, macros = SpellBook(), MacrosByName()
	local placed, missed = 0, 0
	for slot = 1, MAX_SLOT do
		ClearCursor()
		local e = data.slots[slot]
		if e then
			if e.t == "spell" then
				local list = book[e.name]
				if list then
					local pick = list[#list].i
					for _, r in ipairs(list) do if r.rank == e.rank then pick = r.i end end
					PickupSpell(pick, BOOKTYPE_SPELL)
				end
			elseif e.t == "item" then
				PickupItem(e.id)
			elseif e.t == "macro" then
				local idx = FindMacro(macros, e)
				if idx then PickupMacro(idx) end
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
				if HasAction(slot) then PickupAction(slot) end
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
local function ApplyCVars(c) for name, v in pairs(c or {}) do pcall(SetCVar, name, v) end end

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

local SELF = { [ADDON] = true, [STORE_ADDON] = true, ["!!PlugAndPlay_Early"] = true }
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
-- Copies data keyed to the saving character so it also applies to the new one:
-- AceDB profileKeys / char / realm / class sections, and t["Name - Realm"], t["Name-Realm"], t[Realm][Name].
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
P.Remap = Remap

-- AceDB merge: puts the preset's profile into THIS account's database and points only this
-- character at it, so the owner's other characters keep their own profiles.
local ACE_SECTIONS = { profileKeys = true, profiles = true, namespaces = true, char = true, realm = true,
	class = true, race = true, faction = true, factionrealm = true, global = true }

local function ProfileTaken(res, name, nKey)
	if type(res.profiles) ~= "table" or res.profiles[name] == nil then return false end
	if name == "Default" then return true end
	for k, v in pairs(res.profileKeys or {}) do if k ~= nKey and v == name then return true end end
	return false
end

local function MergeAce(res, src, o, n, forcedName, forcedSrcPk)
	local oKey, nKey = o.name.." - "..o.realm, n.name.." - "..n.realm
	local srcPk = forcedSrcPk
	if not srcPk then
		srcPk = type(src.profileKeys) == "table" and src.profileKeys[oKey] or nil
		if srcPk == nil and type(src.profiles) == "table" and src.profiles[oKey] ~= nil then srcPk = oKey end
		if srcPk == nil then srcPk = "Default" end
	end
	local name = forcedName
	if not name then
		name = srcPk
		if ProfileTaken(res, name, nKey) then name = srcPk.." (PlugAndPlay)" end
	end
	if type(res.profiles) ~= "table" then res.profiles = {} end
	if type(res.profileKeys) ~= "table" then res.profileKeys = {} end
	local prof = type(src.profiles) == "table" and src.profiles[srcPk] or nil
	if type(prof) == "table" then Remap(prof, o, n) end
	res.profiles[name] = prof or {}
	res.profileKeys[nKey] = name
	local function sec(secName, ko, kn)
		local st = src[secName]
		local v = type(st) == "table" and st[ko] or nil
		if type(v) == "table" then Remap(v, o, n) end
		if v ~= nil or secName == "char" then
			if type(res[secName]) ~= "table" then res[secName] = {} end
			res[secName][kn] = v
		end
	end
	sec("char", oKey, nKey)
	sec("realm", o.realm, n.realm)
	sec("class", o.class, n.class)
	sec("race", o.race, n.race)
	sec("faction", o.faction, n.faction)
	sec("factionrealm", o.faction.." - "..o.realm, n.faction.." - "..n.realm)
	if src.global ~= nil then
		if type(src.global) == "table" then Remap(src.global, o, n) end
		res.global = src.global
	end
	if type(src.namespaces) == "table" then
		if type(res.namespaces) ~= "table" then res.namespaces = {} end
		for ns, sns in pairs(src.namespaces) do
			if type(sns) == "table" then
				local rns = type(res.namespaces[ns]) == "table" and res.namespaces[ns] or {}
				res.namespaces[ns] = MergeAce(rns, sns, o, n, name, srcPk)
			end
		end
	end
	for k, v in pairs(src) do
		if not ACE_SECTIONS[k] then
			if type(v) == "table" then Remap(v, o, n) end
			res[k] = v
		end
	end
	return res
end
P.MergeAce = MergeAce

-- the value to write for one saved variable when LOADING a preset
local function Prepare(var, data, cur, o, n, waMode)
	local src = data -- always a fresh copy from P.GetVar
	if type(src) ~= "table" then return src end
	if IsAce(src) and IsAce(cur) then return MergeAce(Copy(cur), src, o, n) end
	if var == "WeakAurasSaved" and waMode ~= "replace" and type(cur) == "table" and type(cur.displays) == "table" and next(cur.displays) then
		return (P.MergeWA(Copy(cur), src, waMode))
	end
	Remap(src, o, n)
	return P.MergeShared(var, src, Copy(cur), o, n)
end
P.Prepare = Prepare

-- how WeakAuras are loaded; the choice in the summary window is remembered
function P.WAMode()
	local m = PlugAndPlayDB and PlugAndPlayDB.waMode
	return P.WA_LABEL[m] and m or "add"
end
function P.NextWAMode()
	local cur = P.WAMode()
	for i, m in ipairs(P.WA_MODES) do if m == cur then PlugAndPlayDB.waMode = P.WA_MODES[i % #P.WA_MODES + 1]; return end end
end

local function CompMeta(p, comp) return (p.compMeta and p.compMeta[comp]) or p.meta end

----------------------------------------------------------------------------- capture
-- comps = set of component ids, or nil for everything.
-- opts.snapshot: also remember variables that were empty, so a restore can empty them again.
function P.Capture(s, comps, opts)
	opts = opts or {}
	local function want(id) return comps == nil or comps[id] end
	local p = { meta = CharInfo(), packed = {}, svInfo = {} }
	p.meta.time = time()
	p.meta.date = date("%Y-%m-%d %H:%M")
	p.meta.label = opts.label
	if want("keybinds")   then p.bindings = SaveBindingsData() end
	if want("macros")     then p.macros   = SaveMacros() end
	if want("actionbars") then p.actions  = SaveActions() end
	if want("cvars")      then p.cvars    = SaveCVars() end
	if want("chat")       then p.chat     = SaveChat() end
	if want("addons")     then p.addons   = SaveAddonStates() end
	local count = 0
	for _, e in ipairs(GatherVars(s)) do
		local comp = "addon:"..P.Family(e.addon)
		if want(comp) then
			if e.addon and not IsAddOnLoaded(e.addon) then EnsureLoaded(e.addon, false) end
			local v = _G[e.var]
			if v ~= nil then
				local ids = P.Pack(s, v)
				if ids then
					p.packed[e.var] = ids
					p.svInfo[e.var] = { addon = e.addon, pc = e.pc, ace = IsAce(v) or nil }
					count = count + 1
				end
			elseif opts.snapshot and (not e.addon or IsAddOnLoaded(e.addon)) then
				p.nilVars = p.nilVars or {}
				p.nilVars[e.var] = { addon = e.addon, pc = e.pc }
			end
		end
	end
	p.meta.svCount = count
	return p
end

-- a stand-in preset that only lists the parts this character has right now (for "save only some parts")
function P.LiveSource(s)
	local p = { live = true, meta = CharInfo(), packed = {}, svInfo = {} }
	for _, c in ipairs(CORE) do p[c.field] = {} end
	for _, e in ipairs(GatherVars(s)) do
		local v = _G[e.var]
		local _, _, _, enabled = GetAddOnInfo(e.addon or "")
		if v ~= nil or (e.addon and not IsAddOnLoaded(e.addon) and IsAddOnLoadOnDemand(e.addon) and enabled) then
			p.packed[e.var] = ""
			p.svInfo[e.var] = { addon = e.addon, pc = e.pc, ace = IsAce(v) or nil }
		end
	end
	return p
end

----------------------------------------------------------------------------- resolve / plan
-- ref = { kind = "preset"|"custom"|"backup"|"undo", name = ... }
-- returns preset, mode ("load" = merge onto this character, "exact" = put back as it was), title, defaultComps
function P.Resolve(s, ref, allowUsedUndo)
	local ck = CharKey()
	if ref.kind == "preset" then
		local real, p = P.FindPreset(s, ref.name)
		if not p then return nil, "No full preset called '"..tostring(ref.name).."'." end
		return p, "load", (p.partial and "partial save '" or "preset '")..real.."'", nil, real
	elseif ref.kind == "custom" then
		local real, c = P.FindCustom(s, ref.name)
		if not c then return nil, "No custom preset called '"..tostring(ref.name).."'." end
		local base = s.presets[c.base]
		if not base then return nil, "Custom preset '"..real.."' uses '"..tostring(c.base).."', which no longer exists." end
		return base, "load", "custom preset '"..real.."' (from '"..c.base.."')", c.comps, real
	elseif ref.kind == "backup" then
		local p = s.backups[ck]
		if not p then return nil, "There is no original backup for "..ck.."." end
		return p, "exact", "original backup of "..ck
	elseif ref.kind == "undo" then
		local p = s.undo[ck]
		if not p or (p.used and not allowUsedUndo) then return nil, "Nothing to undo on this character." end
		return p, "exact", "undo of your last load"
	end
	if ref.kind == "live" then return P.LiveSource(s), "load", "this character's current setup", {} end
	return nil, "Unknown source."
end

-- find a full or custom preset by name
function P.RefByName(s, name)
	local real = P.FindPreset(s, name)
	if real then return { kind = "preset", name = real } end
	real = P.FindCustom(s, name)
	if real then return { kind = "custom", name = real } end
end

-- Works out what a load will do, without changing anything.
function P.Plan(s, ref, comps)
	local p, mode, title, defaults = P.Resolve(s, ref)
	if not p then return nil, mode end
	local avail = {}
	for _, id in ipairs(P.ListComponents(p)) do avail[id] = true end
	local sel = {}
	for id in pairs(comps or defaults or avail) do if avail[id] then sel[id] = true end end
	if not next(sel) then return nil, "Nothing selected (or the selected parts aren't in this preset)." end

	local plan = { ref = ref, p = p, mode = mode, title = title, comps = sel, enable = {}, skipped = {},
		warnings = {}, account = {}, needsTwo = false, info = {} }
	local W = plan.warnings
	local willEnable = {}
	if sel.addons and p.addons then for a, en in pairs(p.addons) do if en then willEnable[a] = true end end end

	-- addon components
	for var, info in pairs(p.svInfo or {}) do
		local comp = CompOfVar(p, var)
		local a = info.addon
		if sel[comp] and a then
			if not Installed(a) then
				plan.skipped[a] = true
			elseif not IsAddOnLoaded(a) and not IsAddOnLoadOnDemand(a) then
				local _, _, _, enabled = GetAddOnInfo(a)
				if not enabled and not willEnable[a] then plan.enable[a] = true end
				if sel.addons and p.addons and p.addons[a] == false then
					W[#W + 1] = a.." has settings selected, but Enabled Addons turns it off."
				else
					plan.needsTwo = true
				end
			end
		end
	end
	if mode == "exact" and p.nilVars then
		for var, info in pairs(p.nilVars) do
			local a = info.addon
			if sel[CompOfVar(p, var)] and a and not IsAddOnLoaded(a) and Installed(a) and not IsAddOnLoadOnDemand(a) then
				plan.needsTwo = true
			end
		end
	end

	-- whole-component skips
	for id in pairs(sel) do
		if not P.CompInstalled(p, id) then plan.skipped[P.CompLabel(id)] = true; sel[id] = nil end
	end
	if not next(sel) then return nil, "None of the selected addons are installed here." end

	-- account-wide parts
	for id in pairs(sel) do
		local sc = P.CompScope(p, id)
		if sc == "account" or sc == "pc" or sc == "mixed" then plan.account[#plan.account + 1] = P.CompLabel(id) end
	end
	table.sort(plan.account)

	-- dependencies between parts
	local macros = MacrosByName()
	if sel.actionbars and p.actions and not sel.macros then
		local missing, differ = {}, {}
		for _, e in pairs(p.actions.slots or {}) do
			if e.t == "macro" then
				local label = Trim(e.name) ~= "" and e.name or "(unnamed macro)"
				local idx, _, changed = FindMacro(macros, e)
				if not idx then missing[label] = true
				elseif changed then differ[label] = true end
			end
		end
		local function names(t) local l = {}; for k in pairs(t) do l[#l + 1] = k end; table.sort(l); return table.concat(l, ", ") end
		if next(missing) then W[#W + 1] = "Action Bars use macros you didn't select that don't exist here; those buttons stay empty: "..names(missing) end
		if next(differ) then W[#W + 1] = "Action Bars use macros with the same name as this character's, but different text: "..names(differ) end
	end
	if sel.macros and not sel.actionbars then
		local uses = 0
		for slot = 1, MAX_SLOT do if HasAction(slot) and GetActionInfo(slot) == "macro" then uses = uses + 1 end end
		if uses > 0 then W[#W + 1] = "Replacing macros without Action Bars: "..uses.." of this character's buttons use macros and may point to the wrong one afterwards." end
	end
	if sel.keybinds and p.bindings and p.bindings.map then
		local missingMacro, missingFrame = {}, {}
		for key, cmd in pairs(p.bindings.map) do
			local m = cmd:match("^MACRO (.+)$")
			if m and not sel.macros and not macros[m] then missingMacro[#missingMacro + 1] = m end
			local f = cmd:match("^CLICK (.+):[^:]+$")
			if f and not _G[f] then missingFrame[#missingFrame + 1] = f end
		end
		if #missingMacro > 0 then W[#W + 1] = #missingMacro.." keybinds use macros you didn't select that don't exist here (e.g. "..missingMacro[1]..")." end
		if #missingFrame > 0 then W[#W + 1] = #missingFrame.." keybinds point at buttons that don't exist right now (e.g. "..missingFrame[1].."). They start working once that addon/bar exists." end
	end
	if sel.actionbars and p.actions then
		local book, gone = SpellBook(), 0
		for _, e in pairs(p.actions.slots or {}) do if e.t == "spell" and not book[e.name] then gone = gone + 1 end end
		if gone > 0 then W[#W + 1] = gone.." action bar spells aren't known by this character; those buttons stay empty." end
	end
	local me = CharInfo()
	if p.meta and p.meta.class and p.meta.class ~= me.class and (sel.actionbars or sel.keybinds) and mode == "load" then
		W[#W + 1] = "The preset was saved on a "..p.meta.class..", this character is a "..me.class.."."
	end
	for id in pairs(sel) do
		local fam = id:match("^addon:(.+)$")
		local base = fam and fam:match("^(.-)_")
		if base and base ~= "" and avail["addon:"..base] and not sel["addon:"..base] then
			W[#W + 1] = fam.." is selected without "..base.."; its settings may depend on "..base.."'s profile."
		end
	end
	return plan
end

function P.PlanText(s, plan)
	local L = {}
	local function add(x) L[#L + 1] = x end
	local p, sel = plan.p, plan.comps
	add("|cff33ff99Source:|r "..plan.title)
	if p.meta then add("|cff888888Saved by "..(p.meta.name or "?").." - "..(p.meta.realm or "?").." ("..(p.meta.class or "?")..") "..(p.meta.date or "").."|r") end
	add(" ")
	add("|cff33ff99Will change:|r")
	for _, id in ipairs(P.ListComponents(p)) do
		if sel[id] then
			local extra = ""
			if id == "keybinds" and p.bindings then extra = " ("..Count(p.bindings.map).." binds)"
			elseif id == "macros" and p.macros then extra = " ("..(#p.macros.account).." account, "..(#p.macros.char).." character)"
			elseif id == "actionbars" and p.actions then extra = " ("..Count(p.actions.slots).." slots)" end
			add("  - "..P.CompLabel(id)..extra)
		end
	end
	add("|cff888888Everything else stays exactly as it is.|r")
	if #plan.account > 0 then
		add(" ")
		add("|cffffaa33Shared by every character on this account:|r "..table.concat(plan.account, ", "))
	end
	if plan.wa then
		local st = plan.wa
		add(" ")
		add("|cff33ff99WeakAuras ("..P.WA_LABEL[P.WAMode()].."):|r")
		if st.replace then
			add("  - Replaces all "..st.here.." auras and groups on this account with the preset's "..st.preset..".")
			if st.lost > 0 then add("  - |cffffaa33"..st.lost.." of them aren't in the preset and will be removed.|r") end
		else
			add("  - "..st.added.." added, "..st.same.." already here and identical. Nothing is removed.")
			if st.updated > 0 then add("  - "..st.updated.." exist here with other settings: they get the preset's version.") end
			if st.kept > 0 then add("  - "..st.kept.." exist here with other settings: yours stay as they are.") end
			if st.open > 0 then add("  - "..st.open.." of the added auras have no class or character limit, so they may also show on your other characters.") end
		end
	end
	if next(plan.enable) then
		local l = {}; for a in pairs(plan.enable) do l[#l + 1] = a end; table.sort(l)
		add(" ")
		add("|cff33ff99Will be enabled (needed for their settings):|r "..table.concat(l, ", "))
	end
	if next(plan.skipped) then
		local l = {}; for a in pairs(plan.skipped) do l[#l + 1] = a end; table.sort(l)
		add(" ")
		add("|cff888888Skipped (not installed on this PC):|r "..table.concat(l, ", "))
	end
	if #plan.warnings > 0 then
		add(" ")
		add("|cffffaa33Warnings:|r")
		for _, w in ipairs(plan.warnings) do add("  - "..w) end
	end
	add(" ")
	local ck = CharKey()
	if plan.ref.kind == "preset" or plan.ref.kind == "custom" then
		if s.backups[ck] then add("|cff888888This character's original backup already exists and is kept as it is.|r")
		else add("|cff33ff99This character's current setup is backed up first (kept forever, for /pnp restore).|r") end
	end
	if plan.ref.kind ~= "undo" then add("|cff888888You can undo this load afterwards (Undo button or /pnp undo).|r") end
	if plan.needsTwo then add("|cffffaa33Some addons have to be enabled first: the UI reloads twice, and you click once more in between.|r")
	else add("|cff888888Your UI reloads to finish.|r") end
	return table.concat(L, "\n")
end

----------------------------------------------------------------------------- apply
local prepared, preparedNil
local logoutFrame
local function ReapplyOnLogout()
	if prepared then for var, val in pairs(prepared) do _G[var] = val end end
	if preparedNil then for var in pairs(preparedNil) do _G[var] = nil end end
end
local function ArmLogout()
	logoutFrame = logoutFrame or CreateFrame("Frame")
	logoutFrame:UnregisterAllEvents()
	logoutFrame:RegisterEvent("PLAYER_LOGOUT") -- registered last, so it runs after other addons' logout code
	logoutFrame:SetScript("OnEvent", ReapplyOnLogout)
end

-- the part of a full snapshot that covers only some components (no second capture needed)
local function Subset(p, comps)
	local u = { meta = Copy(p.meta), packed = {}, svInfo = {} }
	for _, c in ipairs(CORE) do if comps[c.id] then u[c.field] = Copy(p[c.field]) end end
	for var, ids in pairs(p.packed) do
		if comps[CompOfVar(p, var)] then u.packed[var] = ids; u.svInfo[var] = Copy(p.svInfo[var]) end
	end
	for var, info in pairs(p.nilVars or {}) do
		if comps[CompOfVar(p, var)] then u.nilVars = u.nilVars or {}; u.nilVars[var] = Copy(info) end
	end
	u.meta.svCount = Count(u.packed)
	u.meta.label = "undo"
	return u
end

local function ApplyVars(s, p, sel, mode, ref)
	local me = CharInfo()
	prepared, preparedNil = prepared or {}, preparedNil or {}
	local verify = { char = CharKey(me), ref = ref, mode = mode, vars = {}, t = time(), waMode = P.WAMode() }
	local count = 0
	for var in pairs(p.packed or {}) do
		local comp = CompOfVar(p, var)
		if sel[comp] then
			local info = p.svInfo[var] or {}
			if info.addon then EnsureLoaded(info.addon, true) end
			local good, data
			if not info.addon or IsAddOnLoaded(info.addon) then
				good, data = pcall(P.GetVar, s, p, var)
				if not good then Print("|cffff4444"..var.." is damaged in this preset and was skipped.|r") end
			end
			if good then
				local val
				if mode == "exact" then val = data else val = Prepare(var, data, _G[var], CompMeta(p, comp), me, verify.waMode) end
				prepared[var] = val; preparedNil[var] = nil
				_G[var] = val
				verify.vars[var] = { addon = info.addon, fp = Fingerprint(val) }
				count = count + 1
			end
		end
	end
	if mode == "exact" and p.nilVars then
		for var, info in pairs(p.nilVars) do
			if sel[CompOfVar(p, var)] and (not info.addon or IsAddOnLoaded(info.addon)) then
				_G[var] = nil
				prepared[var] = nil; preparedNil[var] = true
				verify.vars[var] = { addon = info.addon, fp = "nil" }
			end
		end
	end
	PlugAndPlayDB.verify = verify
	ArmLogout()
	return count
end

local function Notice(msg) PlugAndPlayDB = PlugAndPlayDB or {}; PlugAndPlayDB.notice = msg end
P.Notice = Notice

local function SetCopy(t) local r = {}; for k, v in pairs(t or {}) do r[k] = v end; return r end

-- Does the whole load. comps = set of ids (nil = the source's default).
function P.Execute(ref, comps, opts)
	opts = opts or {}
	PlugAndPlayDB = PlugAndPlayDB or {}
	if InCombatLockdown() then Print("|cffff5555Can't load in combat.|r"); return false end
	local s = LoadStore(); if not s then return false end
	local plan, err = P.Plan(s, ref, comps)
	if not plan then Print(err); return false end
	local p, sel, ck = plan.p, plan.comps, CharKey()

	if not opts.phase2 then
		-- original backup: taken once, never overwritten
		local newBackup, oldUndo = nil, s.undo[ck]
		if (ref.kind == "preset" or ref.kind == "custom") and not s.backups[ck] then
			Print("Backing up this character's original setup (one time only)...")
			newBackup = P.Capture(s, nil, { snapshot = true, label = "backup" })
			s.backups[ck] = newBackup
		end
		-- undo snapshot of exactly the parts that are about to change
		if ref.kind ~= "undo" then
			local snapComps = SetCopy(sel)
			if sel.addons or next(plan.enable) then snapComps.addons = true end
			local u = newBackup and Subset(newBackup, snapComps) or P.Capture(s, snapComps, { snapshot = true, label = "undo" })
			u.meta.desc = plan.title
			s.undo[ck] = u
		end
		if not Fits(s) then
			s.undo[ck] = oldUndo
			if newBackup then s.backups[ck] = nil end
			P.Collect(s)
			return false
		end
		Touch(s)
		if sel.addons and p.addons then ApplyAddonStates(p.addons) end
		for a in pairs(plan.enable) do EnableAddOn(a) end
		if plan.needsTwo then
			PlugAndPlayDB.pending = { char = ck, ref = ref, comps = SetCopy(sel), t = time() }
			Notice("Step 1 of 2 done (addons enabled). Finishing the load...")
			Print("Enabling addons first. After the reload, click Finish & Reload.")
			P.Reload()
			return true
		end
	end

	local nMacros, placed, missed, nBinds = 0, 0, 0, 0
	if sel.macros then nMacros = ApplyMacros(p.macros) end
	if sel.actionbars then placed, missed = ApplyActions(p.actions) end
	if sel.keybinds then nBinds = ApplyBindings(p.bindings, plan.mode == "exact" and p.bindings and p.bindings.set or 2) end
	if sel.cvars then ApplyCVars(p.cvars) end
	if sel.chat then ApplyChat(p.chat) end
	local nVars = ApplyVars(s, p, sel, plan.mode, ref)

	if ref.kind == "undo" then s.undo[ck].used = true end
	s.loadedOn[ck] = { title = plan.title, date = date("%Y-%m-%d %H:%M") }
	Touch(s)
	PlugAndPlayDB.pending = nil
	local labels = {}
	for _, id in ipairs(P.ListComponents(p)) do if sel[id] then labels[#labels + 1] = P.CompLabel(id) end end
	local msg = "Loaded "..plan.title..": "..table.concat(labels, ", ").."."
	if missed > 0 then msg = msg.." |cffff8800"..missed.." spells/items this character doesn't have.|r" end
	if ref.kind ~= "undo" then msg = msg.." Changed your mind? /pnp undo" end
	Notice(msg)
	Print(msg.." Reloading...")
	P.Reload()
	return true
end

----------------------------------------------------------------------------- save / update / custom / rename / delete
-- full presets and partial saves share one list of names; one kind can't overwrite the other
function P.CanSave(s, name, partial)
	if P.FindCustom(s, name) then return nil, "A custom preset is already called '"..name.."'." end
	local real, p = P.FindPreset(s, name)
	if real and (p.partial or false) ~= (partial or false) then
		return nil, "'"..real.."' is already the name of a "..(p.partial and "partial save" or "full preset")..". Pick another name."
	end
	return true
end

-- comps = nil: everything (full preset). Otherwise only those parts (partial save).
function P.SaveNew(name, comps)
	if InCombatLockdown() then Print("|cffff5555Not in combat.|r"); return end
	local s = LoadStore(); if not s then return end
	local n, err = P.ValidName(name); if not n then Print(err); return end
	if comps and not next(comps) then Print("Tick at least one part."); return end
	local can, why = P.CanSave(s, n, comps ~= nil)
	if not can then Print(why); return end
	local existing = P.FindPreset(s, n)
	if existing then n = existing end
	Print("Saving preset |cffffff00"..n.."|r ... (the game may freeze for a few seconds)")
	local p = P.Capture(s, comps, { label = n })
	if comps then p.partial = true end
	local old = s.presets[n]
	s.presets[n] = p
	if not Fits(s) then s.presets[n] = old; P.Collect(s); return end
	Touch(s)
	local msg
	if comps then
		local labels = {}
		for _, id in ipairs(P.ListComponents(p)) do labels[#labels + 1] = P.CompLabel(id) end
		msg = "Saved partial |cffffff00"..n.."|r: "..table.concat(labels, ", ").."."
	else
		msg = string.format("Saved preset |cffffff00%s|r: %d addon variables, %d keybinds, %d macros, action bars, options, chat.",
			n, p.meta.svCount, Count(p.bindings.map), #p.macros.account + #p.macros.char)
	end
	Notice(msg.." (Run 'PlugAndPlay Sync.bat' to copy it to your other accounts.)")
	Print(msg.." Reloading to write it to disk...")
	P.Reload()
end

-- re-save only some components of an existing full preset from this character
function P.UpdateComponents(name, comps)
	if InCombatLockdown() then Print("|cffff5555Not in combat.|r"); return end
	local s = LoadStore(); if not s then return end
	local real, p = P.FindPreset(s, name)
	if not p then Print("No full preset called '"..tostring(name).."'."); return end
	if not comps or not next(comps) then Print("Nothing selected."); return end
	local cap = P.Capture(s, comps, { label = real })
	local before = p
	p = Copy(p) -- work on a copy, so running out of room changes nothing
	s.presets[real] = p
	p.compMeta = p.compMeta or {}
	local done = {}
	for id in pairs(comps) do
		local core = CORE_BY_ID[id]
		if core then
			p[core.field] = cap[core.field]
		else
			for var in pairs(p.packed) do if CompOfVar(p, var) == id then p.packed[var] = nil; p.svInfo[var] = nil end end
			for var, ids in pairs(cap.packed) do
				if CompOfVar(cap, var) == id then p.packed[var] = ids; p.svInfo[var] = cap.svInfo[var] end
			end
		end
		p.compMeta[id] = { name = cap.meta.name, realm = cap.meta.realm, class = cap.meta.class, race = cap.meta.race,
			faction = cap.meta.faction, date = cap.meta.date }
		done[#done + 1] = P.CompLabel(id)
	end
	p.meta.updated = cap.meta.date
	p.meta.svCount = Count(p.packed)
	if not Fits(s) then s.presets[real] = before; P.Collect(s); return end
	Touch(s)
	table.sort(done)
	local msg = "Updated |cffffff00"..real.."|r: "..table.concat(done, ", ").."."
	Notice(msg)
	Print(msg.." Reloading to write it to disk...")
	P.Reload()
end

function P.SaveCustom(name, base, comps, replace)
	local s = LoadStore(); if not s then return false end
	local n, err = P.ValidName(name); if not n then Print(err); return false end
	if P.FindPreset(s, n) then Print("A full preset is already called '"..n.."'."); return false end
	local existing = P.FindCustom(s, n)
	if existing and not replace then Print("A custom preset called '"..existing.."' already exists."); return false end
	if existing then n = existing end
	local realBase = P.FindPreset(s, base)
	if not realBase then Print("No full preset called '"..tostring(base).."'."); return false end
	if not comps or not next(comps) then Print("Pick at least one component."); return false end
	local old = s.custom[n]
	s.custom[n] = { base = realBase, comps = SetCopy(comps), created = old and old.created or date("%Y-%m-%d %H:%M"),
		modified = date("%Y-%m-%d %H:%M") }
	Touch(s)
	Print((old and "Updated" or "Created").." custom preset |cffffff00"..n.."|r ("..Count(comps).." parts of '"..realBase.."'). Saved to disk at your next reload or logout.")
	return true
end

function P.DuplicateCustom(name)
	local s = LoadStore(); if not s then return end
	local real, c = P.FindCustom(s, name); if not c then return end
	local n, i = real.." (copy)", 2
	while P.NameTaken(s, n) do n = real.." (copy "..i..")"; i = i + 1 end
	s.custom[n] = { base = c.base, comps = SetCopy(c.comps), created = date("%Y-%m-%d %H:%M"), modified = date("%Y-%m-%d %H:%M") }
	Touch(s)
	Print("Duplicated as |cffffff00"..n.."|r.")
	return n
end

function P.Rename(kind, old, new)
	local s = LoadStore(); if not s then return end
	local n, err = P.ValidName(new); if not n then Print(err); return end
	local tbl = kind == "custom" and s.custom or s.presets
	local real = FindIn(tbl, old)
	if not real then Print("Nothing called '"..tostring(old).."'."); return end
	local taken = P.NameTaken(s, n, real)
	if taken then Print("'"..taken.."' already exists."); return end
	tbl[n] = tbl[real]
	if n ~= real then tbl[real] = nil end
	if kind ~= "custom" then for _, c in pairs(s.custom) do if c.base == real then c.base = n end end end
	Touch(s)
	Print("Renamed '"..real.."' to |cffffff00"..n.."|r. Saved to disk at your next reload or logout.")
	return n
end

function P.Delete(kind, name)
	local s = LoadStore(); if not s then return end
	local tbl = kind == "custom" and s.custom or s.presets
	local real = FindIn(tbl, name)
	if not real then Print("Nothing called '"..tostring(name).."'."); return end
	tbl[real] = nil
	P.Collect(s)
	Touch(s)
	Print("Deleted '"..real.."'. Saved to disk at your next reload or logout.")
	return true
end

----------------------------------------------------------------------------- guard: survive addons that overwrite settings on reload
-- After a load, every applied variable's fingerprint is kept. When its addon loads after the reload,
-- the data on disk is compared BEFORE that addon runs; if it overwrote our data on logout, it is put back.
local guardFixed, guardLate = {}, {}

local function FixVar(var, entry, v)
	local s = LoadStore(true); if not s then return false end
	local p, mode = P.Resolve(s, v.ref, true)
	if not p then return false end
	local val
	if entry.fp == "nil" then
		val = nil
	elseif P.HasVar(p, var) then
		local comp = CompOfVar(p, var)
		local good, data = pcall(P.GetVar, s, p, var)
		if not good then return false end
		if v.mode == "exact" then val = data else val = Prepare(var, data, _G[var], CompMeta(p, comp), CharInfo(), v.waMode or "replace") end
	else
		return false
	end
	_G[var] = val
	return true
end

function P.GuardCheck(addon, late)
	local db = PlugAndPlayDB
	local v = db and db.verify
	if not v or not v.vars then return end
	if v.char ~= CharKey() then return end
	for var, entry in pairs(v.vars) do
		if entry.addon == addon and not entry.checked then
			entry.checked = true
			if Fingerprint(_G[var]) ~= entry.fp then
				if FixVar(var, entry, v) then
					if late then guardLate[addon] = true else guardFixed[addon] = true end
					if late then -- the addon already started with the wrong data: write ours on the next reload
						prepared = prepared or {}; preparedNil = preparedNil or {}
						if _G[var] == nil then preparedNil[var] = true else prepared[var] = _G[var] end
						ArmLogout()
					end
				end
			end
		end
	end
end

----------------------------------------------------------------------------- slash commands
local function SplitSpec(rest)
	local name, spec = rest:match("^(.-)%s*:%s*(.*)$")
	if name then return Trim(name), spec end
	return Trim(rest), nil
end

local function Confirm(title, text, okText, fn)
	if P.ShowDialog then
		P.ShowDialog({ title = title, text = text, ok = okText or "OK", onOK = fn, combatBlock = true })
	else
		fn()
	end
end
P.Confirm = Confirm

-- shows the summary and loads on confirm (used by the UI and the slash commands)
function P.ConfirmLoad(ref, comps)
	if InCombatLockdown() then Print("|cffff5555Can't load in combat.|r"); return end
	local s = LoadStore(); if not s then return end
	local plan, err = P.Plan(s, ref, comps)
	if not plan then Print(err); return end
	-- WeakAuras: work out what the merge would do, so the summary can say it
	local cur = WeakAurasSaved
	local wa = plan.mode == "load" and plan.comps["addon:WeakAuras"] and P.HasVar(plan.p, "WeakAurasSaved")
		and type(cur) == "table" and type(cur.displays) == "table" and next(cur.displays)
	local cache = {}
	local function text()
		if wa then
			local m = P.WAMode()
			if not cache[m] then
				local good, src = pcall(P.GetVar, s, plan.p, "WeakAurasSaved")
				if good and m == "replace" then
					local st = { replace = true, here = Count(cur.displays), preset = Count(src.displays), lost = 0 }
					local uids = {}
					for _, d in pairs(src.displays or {}) do if d.uid then uids[d.uid] = true end end
					for id, d in pairs(cur.displays) do if not (d.uid and uids[d.uid]) and not (src.displays or {})[id] then st.lost = st.lost + 1 end end
					cache[m] = st
				elseif good then
					local _, st = P.MergeWA(Copy(cur), src, m)
					cache[m] = st
				end
			end
			plan.wa = cache[m]
		end
		return P.PlanText(s, plan)
	end
	if not P.ShowDialog then P.Execute(ref, plan.comps); return end
	local opts = { title = "Load "..plan.title.."?", ok = "Apply & Reload", combatBlock = true, text = text(),
		onOK = function() P.Execute(ref, plan.comps) end }
	if wa then
		opts.extra = function() return "WeakAuras: "..P.WA_LABEL[P.WAMode()].."  (click to change)" end
		opts.onExtra = function() P.NextWAMode(); return text() end
	end
	P.ShowDialog(opts)
end

local function PrintList()
	local s = LoadStore(); if not s then return end
	local names, partial = {}, {}
	for k, p in pairs(s.presets) do if p.partial then partial[#partial + 1] = k else names[#names + 1] = k end end
	table.sort(names); table.sort(partial)
	Print("Full presets ("..#names.."):")
	for _, k in ipairs(names) do
		local m = s.presets[k].meta
		Print("  |cffffff00"..k.."|r - "..m.name.." ("..m.realm..", "..(m.class or "?")..") "..(m.date or "")..(m.updated and (", updated "..m.updated) or ""))
	end
	if #partial > 0 then
		Print("Partial saves ("..#partial.."):")
		for _, k in ipairs(partial) do
			local m = s.presets[k].meta
			Print("  |cffffff00"..k.."|r - "..#P.ListComponents(s.presets[k]).." parts, "..m.name.." ("..m.realm..") "..(m.updated or m.date or ""))
		end
	end
	local cn = {}
	for k in pairs(s.custom) do cn[#cn + 1] = k end
	table.sort(cn)
	if #cn > 0 then
		Print("Custom presets ("..#cn.."):")
		for _, k in ipairs(cn) do
			local c = s.custom[k]
			local ok = s.presets[c.base] and "" or " |cffff5555(missing!)|r"
			Print("  |cffffff00"..k.."|r -> "..c.base..ok..": "..Count(c.comps).." parts")
		end
	end
	if next(s.backups) then
		Print("Original backups (one per character, never overwritten):")
		for ck, b in pairs(s.backups) do Print("  "..ck.." - "..(b.meta.date or "")) end
	end
	Print(string.format("Space used: %.1f of %.0f MB.", P.Collect(s) / 1000000, P.LIMIT / 1000000))
	local u = s.undo[CharKey()]
	if u and not u.used then Print("Undo available: "..(u.meta.desc or "last load").." ("..(u.meta.date or "")..")") end
end

local function PrintInfo(name)
	local s = LoadStore(); if not s then return end
	local ref = P.RefByName(s, name)
	if not ref then Print("No preset '"..tostring(name).."'."); return end
	local p, _, title, defaults = P.Resolve(s, ref)
	if not p then Print(_); return end
	local m = p.meta
	Print("|cffffff00"..title.."|r: "..m.name.." - "..m.realm.." ("..(m.race or "?").." "..(m.class or "?")..") saved "..(m.date or ""))
	for _, id in ipairs(P.ListComponents(p)) do
		if not defaults or defaults[id] then
			local sc = P.CompScope(p, id)
			local tag = (sc == "char") and "this character" or "account-wide"
			if not P.CompInstalled(p, id) then tag = "not installed" end
			Print("  "..P.CompLabel(id).." |cff888888("..tag..")|r")
		end
	end
end

local function Help()
	Print("v"..P.VERSION.." commands (/pnp or /preset). /pnp alone opens the window.")
	Print("  /pnp save <name>  - save everything as a full preset")
	Print("  /pnp save <name> : WeakAuras, keybinds  - save only some parts")
	Print("  /pnp load <name>  - load a full or custom preset")
	Print("  /pnp load <name> : ElvUI, keybinds  - load only some parts")
	Print("  /pnp update <name> : WeakAuras  - re-save only some parts of a full preset")
	Print("  /pnp custom <new> = <full preset> : ElvUI, WeakAuras, keybinds  - create/replace a custom preset")
	Print("  /pnp restore  |  /pnp restore : macros  - put this character back (all or some parts)")
	Print("  /pnp undo  - undo your last load")
	Print("  /pnp list | info <name> | parts <name> | delete <name> | rename <old> = <new>")
	Print("  /pnp minimap  - show/hide the minimap button")
	Print("  /pnp exclude <Var> | include <Var> | addvar <Var>")
	Print("  Part names: keybinds, macros, bars, options, chat, addons, or an addon name (ElvUI, WeakAuras, DBM...)")
end

local function ParseParts(s, ref, spec)
	if not spec or Trim(spec) == "" then return nil end
	local p = P.Resolve(s, ref, true)
	if not p then return nil end
	local set, unknown = P.MatchComponents(p, spec)
	if #unknown > 0 then Print("|cffffaa33Not in this preset:|r "..table.concat(unknown, ", ").." (see /pnp parts <name>)") end
	return set, #unknown
end

SLASH_PLUGANDPLAY1 = "/pnp"
SLASH_PLUGANDPLAY2 = "/preset"
SlashCmdList["PLUGANDPLAY"] = function(input)
	input = Trim(input)
	local cmd, rest = input:match("^(%S+)%s*(.*)$")
	cmd = (cmd or ""):lower()
	rest = rest or ""
	if cmd == "" or cmd == "ui" or cmd == "show" then
		if P.ToggleUI then P.ToggleUI() else Help() end
	elseif cmd == "help" or cmd == "?" then
		Help()
	elseif cmd == "save" then
		local name, spec = SplitSpec(rest)
		if name == "" then name = UnitName("player") end
		local s = LoadStore(); if not s then return end
		local parts
		if spec then
			parts = ParseParts(s, { kind = "live" }, spec)
			if not parts or not next(parts) then Print("Usage: /pnp save <name> : part, part"); return end
		end
		local can, why = P.CanSave(s, name, parts ~= nil)
		if not can then Print(why); return end
		local existing = P.FindPreset(s, name)
		if existing then
			Confirm("Overwrite '"..existing.."'?", "Overwrite the "..(parts and "partial save" or "full preset").." '"..existing.."' with this character's current setup?\nCustom presets using it will use the new data.", "Overwrite", function() P.SaveNew(existing, parts) end)
		else
			P.SaveNew(name, parts)
		end
	elseif cmd == "load" then
		local name, spec = SplitSpec(rest)
		if name == "" then Print("Usage: /pnp load <name> [: part, part]"); return end
		local s = LoadStore(); if not s then return end
		local ref = P.RefByName(s, name)
		if not ref then Print("No preset called '"..name.."'. Type /pnp list"); return end
		local parts, bad = ParseParts(s, ref, spec)
		if spec and (not parts or not next(parts)) then if not bad or bad == 0 then Print("No parts matched.") end return end
		P.ConfirmLoad(ref, parts)
	elseif cmd == "restore" then
		local s = LoadStore(); if not s then return end
		local ref = { kind = "backup" }
		if not s.backups[CharKey()] then Print("There is no original backup for this character."); return end
		local _, spec = SplitSpec(":"..rest:gsub("^%s*:", ""))
		local parts = ParseParts(s, ref, spec)
		if spec and Trim(spec) ~= "" and (not parts or not next(parts)) then return end
		P.ConfirmLoad(ref, parts)
	elseif cmd == "undo" then
		P.ConfirmLoad({ kind = "undo" })
	elseif cmd == "update" then
		local name, spec = SplitSpec(rest)
		local s = LoadStore(); if not s then return end
		local real = P.FindPreset(s, name)
		if not real then Print("Usage: /pnp update <full preset> : part, part"); return end
		local parts = ParseParts(s, { kind = "preset", name = real }, spec)
		if not parts or not next(parts) then
			-- allow parts this preset doesn't have yet (e.g. a newly installed addon)
			parts = {}
			for tok in (spec or ""):gmatch("[^,]+") do
				local t = Trim(tok)
				for _, c in ipairs(CORE) do if c.id == t:lower() or c.label:lower() == t:lower() then parts[c.id] = true end end
				if t ~= "" and not parts[t:lower()] and Installed(t) then parts["addon:"..P.Family(t)] = true end
			end
		end
		if not next(parts) then Print("Usage: /pnp update <full preset> : part, part"); return end
		local labels = {}; for id in pairs(parts) do labels[#labels + 1] = P.CompLabel(id) end; table.sort(labels)
		Confirm("Update '"..real.."'?", "Overwrite these parts of '"..real.."' with this character's current setup?\n\n"..table.concat(labels, "\n").."\n\nEverything else in the preset stays as it is. Your UI reloads.", "Update & Reload",
			function() P.UpdateComponents(real, parts) end)
	elseif cmd == "custom" then
		local name, after = rest:match("^(.-)%s*=%s*(.*)$")
		if not name then Print("Usage: /pnp custom <new name> = <full preset> : part, part"); return end
		local base, spec = SplitSpec(after)
		local s = LoadStore(); if not s then return end
		local realBase = P.FindPreset(s, base)
		if not realBase then Print("No full preset called '"..base.."'."); return end
		local parts = ParseParts(s, { kind = "preset", name = realBase }, spec)
		if not parts or not next(parts) then Print("Give the parts after ':'  e.g. /pnp custom Raid UI = main : ElvUI, WeakAuras, keybinds"); return end
		P.SaveCustom(Trim(name), realBase, parts, true)
	elseif cmd == "parts" or cmd == "components" then
		local s = LoadStore(); if not s then return end
		local ref = P.RefByName(s, rest)
		if not ref then Print("No preset '"..rest.."'."); return end
		local p = P.Resolve(s, ref)
		if not p then return end
		local l = {}
		for _, id in ipairs(P.ListComponents(p)) do l[#l + 1] = P.CompLabel(id) end
		Print("Parts: "..table.concat(l, ", "))
	elseif cmd == "list" or cmd == "ls" then
		PrintList()
	elseif cmd == "info" then
		PrintInfo(rest)
	elseif cmd == "rename" then
		local old, new = rest:match("^(.-)%s*=%s*(.*)$")
		if not old then Print("Usage: /pnp rename <old> = <new>"); return end
		local s = LoadStore(); if not s then return end
		local ref = P.RefByName(s, Trim(old))
		if not ref then Print("No preset '"..old.."'."); return end
		P.Rename(ref.kind, ref.name, new)
		if P.RefreshUI then P.RefreshUI() end
	elseif cmd == "delete" or cmd == "del" then
		local s = LoadStore(); if not s then return end
		local ref = P.RefByName(s, rest)
		if not ref then Print("No preset '"..rest.."'."); return end
		local text = "Delete '"..ref.name.."'?"
		if ref.kind == "preset" then
			local deps = P.Dependents(s, ref.name)
			if #deps > 0 then text = text.."\n\n|cffffaa33These custom presets use it and will stop working:|r\n"..table.concat(deps, "\n") end
		end
		Confirm("Delete preset?", text, "Delete", function() P.Delete(ref.kind, ref.name); if P.RefreshUI then P.RefreshUI() end end)
	elseif cmd == "resetstore" then
		if not P.storeBroken then Print("Your preset file is fine, nothing to reset."); return end
		Confirm("Start over?", "Only do this if you don't want your old presets back.\n\nThis starts a new, empty preset file on this account.", "Start over", function()
			P.storeBroken = nil
			PlugAndPlayDB.hasPresets = nil
			LoadStore()
			Print("Started a new, empty preset file.")
			if P.RefreshUI then P.RefreshUI() end
		end)
	elseif cmd == "minimap" then
		if P.ToggleMinimapButton then P.ToggleMinimapButton() end
	elseif cmd == "exclude" or cmd == "include" or cmd == "addvar" then
		local s = LoadStore(); if not s then return end
		if rest == "" then Print("Usage: /pnp "..cmd.." <VariableName>"); return end
		if cmd == "exclude" then s.exclude[rest] = true
		elseif cmd == "include" then s.exclude[rest] = false
		else s.extraVars[rest] = true end
		Touch(s)
		Print(cmd.." "..rest..": ok (applies to future saves).")
	else
		Help()
	end
end

----------------------------------------------------------------------------- events
local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("PLAYER_LOGOUT")
ev:SetScript("OnEvent", function(self, event, arg1)
	if event == "ADDON_LOADED" then
		if arg1 == ADDON then
			PlugAndPlayDB = PlugAndPlayDB or {}
			PlugAndPlayDB.minimap = PlugAndPlayDB.minimap or { angle = 215 }
			-- addons that loaded before us (if !!PlugAndPlay_Early is missing): check them now
			local v = PlugAndPlayDB.verify
			if v and v.vars then
				for _, entry in pairs(v.vars) do
					if entry.addon and entry.addon ~= ADDON and IsAddOnLoaded(entry.addon) then P.GuardCheck(entry.addon, true) end
				end
			end
		elseif PlugAndPlayDB then
			P.GuardCheck(arg1, false)
		end
	elseif event == "PLAYER_LOGIN" then
		if P.CreateMinimapButton then P.CreateMinimapButton() end
	elseif event == "PLAYER_ENTERING_WORLD" then
		self:UnregisterEvent("PLAYER_ENTERING_WORLD")
		local db = PlugAndPlayDB
		if db.notice then
			local n = db.notice; db.notice = nil
			After(3, function() Print(n) end)
		end
		if next(guardFixed) then
			local l = {}; for a in pairs(guardFixed) do l[#l + 1] = a end; table.sort(l)
			After(3.5, function() Print("Put your settings back for "..table.concat(l, ", ").." (it overwrote them while reloading).") end)
		end
		if next(guardLate) then
			local l = {}; for a in pairs(guardLate) do l[#l + 1] = a end; table.sort(l)
			After(4, function()
				local text = table.concat(l, ", ").." overwrote the loaded settings and started before PlugAndPlay could fix it. One more reload finishes the job."
				if P.ShowDialog then P.ShowDialog({ title = "One more reload needed", text = text, ok = "Reload now", onOK = ReloadUI })
				else Print(text.." Type /reload") end
			end)
		end
		local pend = db.pending
		if pend then
			if pend.char ~= CharKey() or (time() - (pend.t or 0)) > 600 then
				db.pending = nil
			else
				-- step 2 needs a click: WoW only allows a reload straight from a click or key press
				local function ask()
					P.ShowDialog({ title = "Finish loading", short = true, combatBlock = true, ok = "Finish & Reload",
						text = "Step 2 of 2: the addons are enabled now. Click to apply the rest of the preset and reload.",
						onOK = function() P.Execute(pend.ref, pend.comps, { phase2 = true }) end })
				end
				After(3, function()
					if InCombatLockdown() then
						Print("Will finish loading the preset after combat.")
						local f = CreateFrame("Frame")
						f:RegisterEvent("PLAYER_REGEN_ENABLED")
						f:SetScript("OnEvent", function(fr) fr:UnregisterAllEvents(); ask() end)
					else
						ask()
					end
				end)
			end
		end
	elseif event == "PLAYER_LOGOUT" then
		-- the verify list lives for exactly one reload after the load
		local v = PlugAndPlayDB and PlugAndPlayDB.verify
		if v and v.char == CharKey() then
			if v.armed then PlugAndPlayDB.verify = nil else v.armed = true end
		end
	end
end)
