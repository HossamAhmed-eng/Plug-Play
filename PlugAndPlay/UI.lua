--[[ PlugAndPlay window, dialogs and minimap button. Plain 3.3.5a widgets only; no ElvUI or libraries needed. ]]

local P = PlugAndPlay
local Print = P.Print

local C = {
	bg      = { 0.06, 0.06, 0.07, 0.97 },
	panel   = { 0.09, 0.09, 0.11, 1 },
	border  = { 0.20, 0.20, 0.23, 1 },
	btn     = { 0.13, 0.13, 0.16, 1 },
	btnHi   = { 0.18, 0.18, 0.22, 1 },
	accent  = { 0.20, 0.80, 0.60, 1 },
	sel     = { 0.20, 0.80, 0.60, 0.22 },
	hover   = { 1, 1, 1, 0.06 },
	danger  = { 0.85, 0.25, 0.25, 1 },
}
local WHITE = "Interface\\Buttons\\WHITE8X8"

local function Skin(f, bg, border)
	f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1, insets = { left = 0, right = 0, top = 0, bottom = 0 } })
	f:SetBackdropColor(unpack(bg or C.panel))
	f:SetBackdropBorderColor(unpack(border or C.border))
end

local function Size(f, w, h) f:SetWidth(w); f:SetHeight(h) end

local function Font(parent, template, justify)
	local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall")
	fs:SetJustifyH(justify or "LEFT")
	return fs
end

local function Tooltip(frame, title, text)
	frame:SetScript("OnEnter", function(self)
		if self.hoverBG then self.hoverBG:Show() end
		if not title then return end
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText(title, 1, 1, 1)
		if text then GameTooltip:AddLine(text, 0.8, 0.8, 0.8, 1) end
		GameTooltip:Show()
	end)
	frame:SetScript("OnLeave", function(self)
		if self.hoverBG then self.hoverBG:Hide() end
		GameTooltip:Hide()
	end)
end

local function MakeButton(parent, text, w, h, onClick, tipTitle, tipText, style)
	local b = CreateFrame("Button", nil, parent)
	Size(b, w, h)
	Skin(b, C.btn, style == "accent" and C.accent or (style == "danger" and C.danger or C.border))
	b.text = Font(b, "GameFontHighlightSmall", "CENTER")
	b.text:SetPoint("CENTER")
	b.text:SetText(text)
	local hv = b:CreateTexture(nil, "HIGHLIGHT")
	hv:SetTexture(WHITE); hv:SetAllPoints(); hv:SetVertexColor(1, 1, 1, 0.08)
	b:SetScript("OnClick", function(self) if onClick then onClick(self) end end)
	Tooltip(b, tipTitle, tipText)
	b.SetOn = function(self, on)
		if on then self:Enable(); self.text:SetTextColor(1, 1, 1) else self:Disable(); self.text:SetTextColor(0.4, 0.4, 0.4) end
	end
	return b
end

local function MakeEditBox(parent, name, w, h)
	local e = CreateFrame("EditBox", name, parent)
	Size(e, w, h)
	Skin(e, C.bg, C.border)
	e:SetFontObject(ChatFontNormal)
	e:SetTextInsets(6, 6, 0, 0)
	e:SetAutoFocus(false)
	e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	e:SetScript("OnEditFocusGained", function(self) self:SetBackdropBorderColor(unpack(C.accent)) end)
	e:SetScript("OnEditFocusLost", function(self) self:SetBackdropBorderColor(unpack(C.border)) end)
	return e
end

----------------------------------------------------------------------------- dialog (confirm / prompt / load summary)
local dialog
local function BuildDialog()
	local d = CreateFrame("Frame", "PlugAndPlayDialog", UIParent)
	Size(d, 470, 380)
	d:SetPoint("CENTER", 0, 40)
	d:SetFrameStrata("FULLSCREEN_DIALOG")
	d:SetToplevel(true)
	d:EnableMouse(true)
	d:SetMovable(true)
	d:RegisterForDrag("LeftButton")
	d:SetScript("OnDragStart", d.StartMoving)
	d:SetScript("OnDragStop", d.StopMovingOrSizing)
	d:SetClampedToScreen(true)
	Skin(d, C.bg, C.accent)
	d:Hide()
	tinsert(UISpecialFrames, "PlugAndPlayDialog")

	d.title = Font(d, "GameFontNormal")
	d.title:SetPoint("TOPLEFT", 14, -12)
	d.title:SetPoint("TOPRIGHT", -14, -12)

	local sf = CreateFrame("ScrollFrame", "PlugAndPlayDialogScroll", d, "UIPanelScrollFrameTemplate")
	sf:SetPoint("TOPLEFT", 14, -36)
	sf:SetPoint("BOTTOMRIGHT", -32, 84)
	local child = CreateFrame("Frame", nil, sf)
	Size(child, 420, 10)
	sf:SetScrollChild(child)
	d.text = Font(child, "GameFontHighlightSmall")
	d.text:SetPoint("TOPLEFT")
	d.text:SetWidth(415)
	d.text:SetJustifyV("TOP")
	d.text:SetSpacing(2)
	d.child, d.scroll = child, sf

	d.edit = MakeEditBox(d, "PlugAndPlayDialogEdit", 440, 24)
	d.edit:SetPoint("BOTTOMLEFT", 14, 48)
	d.edit:SetScript("OnEnterPressed", function() d.ok:Click() end)
	d.edit:SetScript("OnEscapePressed", function() d:Hide() end)

	d.ok = MakeButton(d, "OK", 150, 26, function()
		local o = d.opts
		if o.combatBlock and InCombatLockdown() then Print("|cffff5555Not in combat.|r"); return end
		local txt = d.edit:IsShown() and P.Trim(d.edit:GetText()) or nil
		d:Hide()
		if o.onOK then o.onOK(txt) end
	end, nil, nil, "accent")
	d.ok:SetPoint("BOTTOMRIGHT", -14, 12)
	d.cancel = MakeButton(d, "Cancel", 110, 26, function() d:Hide() end)
	d.cancel:SetPoint("RIGHT", d.ok, "LEFT", -8, 0)

	d.extra = MakeButton(d, "", 300, 24, function()
		local o = d.opts
		if not o.onExtra then return end
		d:SetBody(o.onExtra())
		d.extra.text:SetText(o.extra())
	end, "How to load WeakAuras", "Add missing: keeps every aura on this account and adds the ones it doesn't have.\nAdd + update: also gives auras that exist in both the preset's version.\nReplace all: removes this account's auras and uses only the preset's.")
	d.extra:SetPoint("BOTTOMLEFT", 14, 50)
	d.SetBody = function(self, text)
		self.text:SetText(text or "")
		local th = self.text.GetStringHeight and self.text:GetStringHeight() or self.text:GetHeight()
		self.child:SetHeight(math.max(10, (th or 0) + 10))
		self.scroll:SetVerticalScroll(0)
	end

	d.combatNote = Font(d, "GameFontHighlightSmall")
	d.combatNote:SetTextColor(1, 0.35, 0.35)
	d.combatNote:SetPoint("BOTTOMLEFT", 14, 20)
	d:SetScript("OnUpdate", function(self, el)
		self.t = (self.t or 0) + el
		if self.t < 0.25 then return end
		self.t = 0
		local blocked = self.opts and self.opts.combatBlock and InCombatLockdown()
		self.ok:SetOn(not blocked)
		self.combatNote:SetText(blocked and "In combat - wait until combat ends." or "")
	end)
	return d
end

-- opts: title, text, ok, cancel, onOK(text), input (bool), inputText, combatBlock
function P.ShowDialog(opts)
	dialog = dialog or BuildDialog()
	local d = dialog
	d.opts = opts
	d.title:SetText(opts.title or "PlugAndPlay")
	d:SetBody(opts.text)
	if opts.extra then d.extra.text:SetText(opts.extra()); d.extra:Show() else d.extra:Hide() end
	d.ok.text:SetText(opts.ok or "OK")
	d.cancel.text:SetText(opts.cancel or "Cancel")
	if opts.input then
		d.edit:Show()
		d.edit:SetText(opts.inputText or "")
		d.edit:HighlightText()
		d:SetHeight(opts.text and #opts.text > 160 and 380 or 220)
	else
		d.edit:Hide()
		d:SetHeight(opts.short and 220 or 380)
	end
	d:Show()
	d:Raise()
	if opts.input then d.edit:SetFocus() end
end

local function Prompt(title, text, default, okText, fn)
	P.ShowDialog({ title = title, text = text, input = true, inputText = default, ok = okText or "OK", onOK = function(t)
		if t and t ~= "" then fn(t) end
	end })
end

----------------------------------------------------------------------------- main window
local W, H = 800, 520
local ROWH, LEFT_ROWS, COMP_ROWS = 20, 18, 13
local UI = { selKey = nil, checks = {}, search = "" }
P.UIState = UI
local frame

local SCOPE_TAG = {
	char    = "|cff66dd66This character|r",
	account = "|cffffaa33Account-wide|r",
	mixed   = "|cffffaa33Account + character|r",
	pc      = "|cffffaa33Account / PC-wide|r",
}

local function Store() return P.LoadStore(P.storeBroken) end

-- the left list entries
local function BuildEntries(s)
	local e = {}
	local ck = P.CharKey()
	e[#e + 1] = { header = "FULL PRESETS" }
	local names, partial = {}, {}
	for k, p in pairs(s.presets) do if p.partial then partial[#partial + 1] = k else names[#names + 1] = k end end
	table.sort(names, function(a, b) return a:lower() < b:lower() end)
	table.sort(partial, function(a, b) return a:lower() < b:lower() end)
	for _, k in ipairs(names) do e[#e + 1] = { kind = "preset", name = k, key = "preset:"..k } end
	if #names == 0 then e[#e + 1] = { note = "None yet - click Save New" } end
	e[#e + 1] = { header = "PARTIAL SAVES" }
	e[#e + 1] = { kind = "live", key = "live", label = "|cff33ff99+|r Save only some parts..." }
	for _, k in ipairs(partial) do e[#e + 1] = { kind = "preset", partial = true, name = k, key = "preset:"..k } end
	e[#e + 1] = { header = "CUSTOM PRESETS" }
	local cn = {}
	for k in pairs(s.custom) do cn[#cn + 1] = k end
	table.sort(cn, function(a, b) return a:lower() < b:lower() end)
	for _, k in ipairs(cn) do e[#e + 1] = { kind = "custom", name = k, key = "custom:"..k, broken = not s.presets[s.custom[k].base] } end
	if #cn == 0 then e[#e + 1] = { note = "None yet" } end
	e[#e + 1] = { header = "THIS CHARACTER" }
	if s.backups[ck] then e[#e + 1] = { kind = "backup", key = "backup", label = "Original backup" } end
	if s.undo[ck] and not s.undo[ck].used then e[#e + 1] = { kind = "undo", key = "undo", label = "Undo last load" } end
	if not s.backups[ck] and not (s.undo[ck] and not s.undo[ck].used) then e[#e + 1] = { note = "No backup yet (made on first load)" } end
	return e
end

local function CurrentEntry()
	if not UI.entries then return nil end
	for _, e in ipairs(UI.entries) do if e.key and e.key == UI.selKey then return e end end
end

-- the preset that holds the data for the selected entry, and the default ticks
local function SourceOf(s, e)
	if not e then return nil end
	if e.kind == "live" then
		UI.live = UI.live or P.LiveSource(s)
		return UI.live, { kind = "live" }, "current setup", {}, "load"
	end
	local ref = { kind = e.kind, name = e.name }
	local p, mode, title, defaults = P.Resolve(s, ref)
	return p, ref, title, defaults, mode
end

local function ChecksFor(e, p, defaults)
	local c = UI.checks[e.key]
	if not c then
		c = {}
		for _, id in ipairs(P.ListComponents(p)) do
			if defaults then c[id] = defaults[id] and true or false else c[id] = true end
		end
		UI.checks[e.key] = c
	end
	return c
end

local function SelectedSet()
	local s = Store(); if not s then return nil end
	local e = CurrentEntry(); if not e then return nil end
	local p, ref, _, defaults = SourceOf(s, e)
	if not p then return nil end
	local c = ChecksFor(e, p, defaults)
	local set = {}
	for _, id in ipairs(P.ListComponents(p)) do if c[id] then set[id] = true end end
	return set, ref, p, e
end

local Refresh

local function UpdateLeft()
	local list = UI.entries or {}
	local off = FauxScrollFrame_GetOffset(frame.leftScroll)
	for i = 1, LEFT_ROWS do
		local row = frame.leftRows[i]
		local e = list[i + off]
		row.entry = e
		if e then
			row:Show()
			row.selBG:Hide()
			if e.header then
				row.text:SetText("|cff33ff99"..e.header.."|r")
				row.text:SetFontObject(GameFontNormalSmall)
				row:EnableMouse(false)
			elseif e.note then
				row.text:SetText("   |cff666666"..e.note.."|r")
				row.text:SetFontObject(GameFontHighlightSmall)
				row:EnableMouse(false)
			else
				local label = e.label or e.name
				if e.broken then label = label.." |cffff5555(missing)|r" end
				row.text:SetText("   "..label)
				row.text:SetFontObject(GameFontHighlightSmall)
				row:EnableMouse(true)
				if e.key == UI.selKey then row.selBG:Show() end
			end
		else
			row:Hide()
		end
	end
	FauxScrollFrame_Update(frame.leftScroll, #list, LEFT_ROWS, ROWH)
end

local function UpdateComps()
	local s = Store()
	local e = CurrentEntry()
	local rows = {}
	UI.compRows = rows
	local p, ref, title, defaults
	if s and e then p, ref, title, defaults = SourceOf(s, e) end
	if p then
		local checks = ChecksFor(e, p, defaults)
		local q = UI.search:lower()
		for _, id in ipairs(P.ListComponents(p)) do
			local label = P.CompLabel(id)
			if q == "" or label:lower():find(q, 1, true) then
				local tag = SCOPE_TAG[P.CompScope(p, id)] or ""
				if not P.CompInstalled(p, id) then tag = "|cff777777Not installed - skipped|r" end
				rows[#rows + 1] = { id = id, label = label, tag = tag, checked = checks[id] }
			end
		end
	end
	local off = FauxScrollFrame_GetOffset(frame.compScroll)
	for i = 1, COMP_ROWS do
		local row = frame.compRows[i]
		local r = rows[i + off]
		row.data = r
		if r then
			row:Show()
			row.label:SetText(r.label)
			row.tag:SetText(r.tag)
			if r.checked then row.check:Show() else row.check:Hide() end
		else
			row:Hide()
		end
	end
	FauxScrollFrame_Update(frame.compScroll, #rows, COMP_ROWS, ROWH)
	local nSel, nAll = 0, 0
	if p then
		local checks = ChecksFor(e, p, defaults)
		for _, id in ipairs(P.ListComponents(p)) do nAll = nAll + 1; if checks[id] then nSel = nSel + 1 end end
	end
	frame.count:SetText(nSel.." of "..nAll.." selected")
end

local function InfoText(s, e)
	if P.storeBroken then return "|cffff5555"..P.BROKEN_TEXT.."|r" end
	if not s then return "|cffff5555Couldn't load PlugAndPlay_Store.|r Make sure that folder is in Interface\\AddOns." end
	if not e then return "Pick a preset on the left, or click |cff33ff99Save New|r to save this character's whole setup." end
	local p, ref, title, defaults = SourceOf(s, e)
	if e.kind == "custom" then
		local c = s.custom[e.name]
		if not p then return "|cffffff00"..e.name.."|r  |cffff5555uses '"..tostring(c and c.base).."', which no longer exists.|r\nDelete it, or save a full preset with that name again." end
		local m = p.meta
		return "|cffffff00"..e.name.."|r  |cff888888custom preset|r\nUses the latest data of full preset |cffffff00"..c.base.."|r ("..m.name.." - "..m.realm..")"
			.."\n"..P.Count(c.comps).." parts ticked. Change the ticks and click |cff33ff99Update Selected|r to save the list."
			.."\n|cff888888Created "..(c.created or "?")..(c.modified and (", changed "..c.modified) or "").."|r"
	end
	if e.kind == "live" then
		return "|cffffff00Save only some parts|r\nTick what you want to keep from |cffffff00this character's current setup|r, then click |cff33ff99Save Ticked|r and give it a name."
			.."\n|cff888888It appears under PARTIAL SAVES with its own data, and can be loaded on any character.|r"
	end
	if not p then return "|cffff5555Not available.|r" end
	local m = p.meta
	if e.kind == "backup" then
		return "|cffffff00Original backup|r  |cff888888"..P.CharKey().."|r\nHow this character was before your first load, captured "..(m.date or "?")..". Never overwritten."
			.."\nTick parts and click |cff33ff99Load Selected|r to restore only those, or |cff33ff99Restore|r for everything."
	elseif e.kind == "undo" then
		return "|cffffff00Undo last load|r\nThe parts changed by your last load ("..(m.desc or "?")..") as they were before it, "..(m.date or "?")..".\nClick |cff33ff99Undo|r (or Load Selected) to put them back."
	end
	local deps = P.Dependents(s, e.name)
	local lines = "|cffffff00"..e.name.."|r  |cff888888"..(p.partial and "partial save" or "full preset").."|r\nSaved by "..m.name.." - "..m.realm.." ("..(m.class or "?")..") on "..(m.date or "?")
		..(m.updated and (", updated "..m.updated) or "")
		.."\n"..(#P.ListComponents(p)).." parts, "..(m.svCount or P.Count(p.packed)).." addon variables."
	if #deps > 0 then lines = lines.."\nUsed by custom: "..table.concat(deps, ", ") end
	return lines
end

local function UpdateButtons(s, e)
	local b = frame.buttons
	local ck = P.CharKey()
	local combat = InCombatLockdown()
	local kind = e and e.kind
	local okSource = false
	if s and e then okSource = SourceOf(s, e) ~= nil end
	b.load.text:SetText(kind == "live" and "Save Ticked" or "Load Selected")
	b.load:SetOn(okSource and not combat)
	b.saveNew:SetOn(s ~= nil and not combat)
	b.update:SetOn((kind == "preset" and not combat) or (kind == "custom" and okSource))
	b.custom:SetOn(okSource and (kind == "preset" or kind == "custom"))
	b.rename:SetOn(kind == "preset" or kind == "custom")
	b.delete:SetOn(kind == "preset" or kind == "custom")
	b.restore:SetOn(s ~= nil and s.backups[ck] ~= nil and not combat)
	b.undo:SetOn(s ~= nil and s.undo[ck] ~= nil and not s.undo[ck].used and not combat)
	frame.dup:SetOn(kind == "custom")
	if combat then
		frame.status:SetText("|cffff5555In combat - loading and saving are blocked until combat ends.|r")
	else
		local lo = s and s.loadedOn[ck]
		frame.status:SetText("|cff888888"..ck..(type(lo) == "table" and ("  -  last load: "..lo.title.." ("..lo.date..")") or "").."|r")
	end
end

Refresh = function()
	if not frame or not frame:IsShown() then return end
	UI.live = nil
	local s = Store()
	if s then
		UI.entries = BuildEntries(s)
		if not CurrentEntry() then
			UI.selKey = nil
			for _, e in ipairs(UI.entries) do if e.key then UI.selKey = e.key; break end end
		end
	else
		UI.entries = {}
	end
	local e = CurrentEntry()
	frame.info:SetText(InfoText(s, e))
	UpdateLeft()
	UpdateComps()
	UpdateButtons(s, e)
end
P.RefreshUI = Refresh

----------------------------------------------------------------------------- button actions
-- asks for a name and saves; set = only these parts, or nil for everything
local AskSave
function AskSave(title, text, default, set)
	Prompt(title, text, default, "Save & Reload", function(name)
		local s = Store(); if not s then return end
		local n, err = P.ValidName(name); if not n then Print(err); return end
		local can, why = P.CanSave(s, n, set ~= nil)
		if not can then
			P.ShowDialog({ title = "Can't use that name", short = true, text = why, ok = "Try again", onOK = function() AskSave(title, text, n, set) end })
			return
		end
		local existing = P.FindPreset(s, n)
		if existing then
			local deps = P.Dependents(s, existing)
			P.ShowDialog({ title = "Overwrite '"..existing.."'?", short = true, combatBlock = true, ok = "Overwrite",
				text = "'"..existing.."' already exists.\nOverwrite it with "..(set and "the ticked parts of " or "").."this character's current setup?"
					..((#deps > 0) and ("\n\nCustom presets using it: "..table.concat(deps, ", ")) or ""),
				onOK = function() P.SaveNew(existing, set) end })
		else
			P.SaveNew(n, set)
		end
	end)
end

local function DoLoadSelected()
	local set, ref, p, e = SelectedSet()
	if not set or not next(set) then Print("Tick at least one part."); return end
	if e.kind == "live" then
		local labels = {}
		for _, id in ipairs(P.ListComponents(p)) do if set[id] then labels[#labels + 1] = P.CompLabel(id) end end
		AskSave("Save only these parts", "Saves from this character: "..table.concat(labels, ", ")..".\nYour UI reloads to write it to disk.\n\nName:", "", set)
		return
	end
	P.ConfirmLoad(ref, set)
end

local function DoSaveNew()
	AskSave("Save new full preset", "Saves EVERYTHING on this character (all addons, keybinds, macros, bars, options, chat) as a new full preset.\nTo save only some parts, pick 'Save only some parts...' on the left.\nYour UI reloads to write it to disk.\n\nName:",
		P.Trim(UnitName("player")), nil)
end

local function DoUpdate()
	local set, ref, p, e = SelectedSet()
	if not e then return end
	if not set or not next(set) then Print("Tick at least one part."); return end
	local labels = {}
	for _, id in ipairs(P.ListComponents(p)) do if set[id] then labels[#labels + 1] = P.CompLabel(id) end end
	if e.kind == "custom" then
		P.ShowDialog({ title = "Update custom preset", short = true, ok = "Save list",
			text = "Save the ticked parts as the new list for '"..e.name.."'?\n\n"..table.concat(labels, ", "),
			onOK = function()
				local c = Store().custom[e.name]
				if P.SaveCustom(e.name, c.base, set, true) then Refresh() end
			end })
	else
		P.ShowDialog({ title = "Update '"..e.name.."'?", combatBlock = true, ok = "Update & Reload",
			text = "Overwrite these parts of '"..e.name.."' with this character's |cffffff00current|r setup?\n\n"
				..table.concat(labels, "\n").."\n\nEverything else in the preset stays as it is. Your UI reloads to write it to disk.",
			onOK = function() P.UpdateComponents(e.name, set) end })
	end
end

local function DoSaveCustom()
	local set, ref, p, e = SelectedSet()
	if not e then return end
	if not set or not next(set) then Print("Tick at least one part."); return end
	local s = Store()
	local base = e.kind == "custom" and s.custom[e.name].base or e.name
	Prompt("Save as custom preset", "A custom preset remembers the ticked parts and always uses the latest data of '"..base.."'.\n\nName:",
		"", "Create", function(name)
			local n, err = P.ValidName(name); if not n then Print(err); return end
			local existing = P.FindCustom(s, n)
			local function go()
				if P.SaveCustom(n, base, set, true) then
					local real = P.FindCustom(s, n)
					UI.selKey = "custom:"..real
					UI.checks[UI.selKey] = nil
					Refresh()
				end
			end
			if existing then
				P.ShowDialog({ title = "Replace '"..existing.."'?", short = true, ok = "Replace",
					text = "A custom preset called '"..existing.."' exists. Replace its list?", onOK = go })
			else
				go()
			end
		end)
end

local function DoRename()
	local e = CurrentEntry()
	if not e or (e.kind ~= "preset" and e.kind ~= "custom") then return end
	Prompt("Rename", "New name for '"..e.name.."':"..(e.kind == "preset" and "\n|cff888888Custom presets that use it are updated automatically.|r" or ""),
		e.name, "Rename", function(new)
			local n = P.Rename(e.kind, e.name, new)
			if n then
				local old = UI.checks[e.key]
				UI.selKey = e.kind..":"..n
				UI.checks[UI.selKey] = old
				Refresh()
			end
		end)
end

local function DoDuplicate()
	local e = CurrentEntry()
	if not e or e.kind ~= "custom" then return end
	local n = P.DuplicateCustom(e.name)
	if n then UI.selKey = "custom:"..n; Refresh() end
end

local function DoDelete()
	local e = CurrentEntry()
	if not e or (e.kind ~= "preset" and e.kind ~= "custom") then return end
	local s = Store()
	local text = "Delete the "..(e.kind == "custom" and "custom preset" or (e.partial and "partial save" or "full preset")).." '"..e.name.."'?"
	if e.kind == "preset" then
		local deps = P.Dependents(s, e.name)
		if #deps > 0 then
			text = text.."\n\n|cffffaa33These custom presets use it and will stop working:|r\n"..table.concat(deps, "\n")
		end
		text = text.."\n\nThis can't be undone (older copies stay in the PlugAndPlay_Backups folder if you ran the sync)."
	end
	P.ShowDialog({ title = "Delete preset?", text = text, ok = "Delete", short = e.kind == "custom", onOK = function()
		if P.Delete(e.kind, e.name) then UI.selKey = nil; Refresh() end
	end })
end

local function DoRestore()
	P.ConfirmLoad({ kind = "backup" }, nil)
end
local function DoUndo()
	P.ConfirmLoad({ kind = "undo" }, nil)
end

----------------------------------------------------------------------------- build window
local function MakeScrollList(parent, name, rows, rowH, x, y, w, onUpdate)
	local sf = CreateFrame("ScrollFrame", name, parent, "FauxScrollFrameTemplate")
	sf:SetPoint("TOPLEFT", x, y)
	Size(sf, w, rows * rowH)
	sf:SetScript("OnVerticalScroll", function(self, offset) FauxScrollFrame_OnVerticalScroll(self, offset, rowH, onUpdate) end)
	return sf
end

local function Build()
	local f = CreateFrame("Frame", "PlugAndPlayFrame", UIParent)
	frame = f
	Size(f, W, H)
	f:SetPoint("CENTER")
	f:SetFrameStrata("DIALOG")
	f:SetToplevel(true)
	f:EnableMouse(true)
	f:SetMovable(true)
	f:SetClampedToScreen(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		local point, _, rel, x, y = self:GetPoint()
		PlugAndPlayDB.framePos = { point, rel, x, y }
	end)
	Skin(f, C.bg, C.border)
	f:Hide()
	tinsert(UISpecialFrames, "PlugAndPlayFrame")
	local pos = PlugAndPlayDB.framePos
	if pos then f:ClearAllPoints(); f:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4]) end

	-- title bar
	local bar = CreateFrame("Frame", nil, f)
	bar:SetPoint("TOPLEFT", 1, -1); bar:SetPoint("TOPRIGHT", -1, -1); bar:SetHeight(28)
	Skin(bar, C.panel, C.panel)
	local accent = bar:CreateTexture(nil, "ARTWORK")
	accent:SetTexture(WHITE); accent:SetVertexColor(unpack(C.accent))
	accent:SetPoint("BOTTOMLEFT"); accent:SetPoint("BOTTOMRIGHT"); accent:SetHeight(1)
	local title = Font(bar, "GameFontNormal")
	title:SetPoint("LEFT", 12, 0)
	title:SetText("|cff33ff99Plug|rAndPlay  |cff666666v"..P.VERSION.."|r")
	local close = MakeButton(bar, "x", 22, 20, function() f:Hide() end, "Close", "Escape also closes this window.")
	close:SetPoint("RIGHT", -4, 0)
	local mm = MakeButton(bar, "Minimap button", 110, 20, function() P.ToggleMinimapButton() end, "Minimap button", "Show or hide the minimap button. /pnp always opens this window.")
	mm:SetPoint("RIGHT", close, "LEFT", -6, 0)

	-- left panel
	local left = CreateFrame("Frame", nil, f)
	left:SetPoint("TOPLEFT", 10, -38)
	Size(left, 230, LEFT_ROWS * ROWH + 12)
	Skin(left, C.panel)
	f.leftRows = {}
	for i = 1, LEFT_ROWS do
		local row = CreateFrame("Button", nil, left)
		Size(row, 206, ROWH)
		row:SetPoint("TOPLEFT", 6, -6 - (i - 1) * ROWH)
		row.text = Font(row)
		row.text:SetPoint("LEFT", 4, 0); row.text:SetPoint("RIGHT", -4, 0)
		row.selBG = row:CreateTexture(nil, "BACKGROUND")
		row.selBG:SetTexture(WHITE); row.selBG:SetAllPoints(); row.selBG:SetVertexColor(unpack(C.sel)); row.selBG:Hide()
		local hv = row:CreateTexture(nil, "HIGHLIGHT")
		hv:SetTexture(WHITE); hv:SetAllPoints(); hv:SetVertexColor(unpack(C.hover))
		row:SetScript("OnClick", function(self)
			if self.entry and self.entry.key then UI.selKey = self.entry.key; Refresh() end
		end)
		f.leftRows[i] = row
	end
	f.leftScroll = MakeScrollList(left, "PlugAndPlayLeftScroll", LEFT_ROWS, ROWH, 6, -6, 200, UpdateLeft)
	left:EnableMouseWheel(true)
	left:SetScript("OnMouseWheel", function(_, d)
		local sb = _G["PlugAndPlayLeftScrollScrollBar"]; sb:SetValue(sb:GetValue() - d * ROWH * 3)
	end)

	-- right panel: info
	local info = CreateFrame("Frame", nil, f)
	info:SetPoint("TOPLEFT", left, "TOPRIGHT", 10, 0)
	info:SetPoint("RIGHT", f, "RIGHT", -10, 0)
	info:SetHeight(78)
	Skin(info, C.panel)
	f.info = Font(info)
	f.info:SetPoint("TOPLEFT", 10, -8); f.info:SetPoint("BOTTOMRIGHT", -10, 8)
	f.info:SetJustifyV("TOP")
	f.info:SetSpacing(2)

	-- right panel: search + select all/none
	local tools = CreateFrame("Frame", nil, f)
	tools:SetPoint("TOPLEFT", info, "BOTTOMLEFT", 0, -8)
	tools:SetPoint("RIGHT", info, "RIGHT")
	tools:SetHeight(24)
	local search = MakeEditBox(tools, "PlugAndPlaySearch", 220, 22)
	search:SetPoint("LEFT")
	local ph = Font(search, "GameFontDisableSmall")
	ph:SetPoint("LEFT", 8, 0); ph:SetText("Search parts...")
	search:SetScript("OnTextChanged", function(self)
		UI.search = P.Trim(self:GetText())
		if UI.search == "" then ph:Show() else ph:Hide() end
		FauxScrollFrame_SetOffset(f.compScroll, 0)
		_G["PlugAndPlayCompScrollScrollBar"]:SetValue(0)
		UpdateComps()
	end)
	local function setAll(val)
		local s = Store(); local e = CurrentEntry(); if not s or not e then return end
		local p, _, _, defaults = SourceOf(s, e); if not p then return end
		local c = ChecksFor(e, p, defaults)
		local q = UI.search:lower()
		for _, id in ipairs(P.ListComponents(p)) do
			if q == "" or P.CompLabel(id):lower():find(q, 1, true) then c[id] = val end
		end
		UpdateComps()
	end
	local all = MakeButton(tools, "Select All", 80, 22, function() setAll(true) end, "Select All", "Ticks every part shown (respects the search).")
	all:SetPoint("LEFT", search, "RIGHT", 8, 0)
	local none = MakeButton(tools, "Select None", 80, 22, function() setAll(false) end, "Select None", "Unticks every part shown (respects the search).")
	none:SetPoint("LEFT", all, "RIGHT", 6, 0)
	local dup = MakeButton(tools, "Duplicate", 70, 22, DoDuplicate, "Duplicate custom preset", "Copies the selected custom preset.")
	dup:SetPoint("LEFT", none, "RIGHT", 6, 0)
	f.dup = dup
	f.count = Font(tools, "GameFontDisableSmall", "RIGHT")
	f.count:SetPoint("RIGHT", -2, 0)

	-- right panel: component checklist
	local list = CreateFrame("Frame", nil, f)
	list:SetPoint("TOPLEFT", tools, "BOTTOMLEFT", 0, -8)
	list:SetPoint("RIGHT", info, "RIGHT")
	list:SetPoint("BOTTOM", left, "BOTTOM")
	Skin(list, C.panel)
	f.compRows = {}
	for i = 1, COMP_ROWS do
		local row = CreateFrame("Button", nil, list)
		row:SetHeight(ROWH)
		row:SetPoint("TOPLEFT", 6, -6 - (i - 1) * ROWH)
		row:SetPoint("RIGHT", list, "RIGHT", -28, 0)
		local box = CreateFrame("Frame", nil, row)
		Size(box, 14, 14); box:SetPoint("LEFT", 4, 0)
		Skin(box, C.bg, C.border)
		row.check = box:CreateTexture(nil, "OVERLAY")
		row.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
		Size(row.check, 20, 20); row.check:SetPoint("CENTER", 1, 0)
		row.label = Font(row)
		row.label:SetPoint("LEFT", box, "RIGHT", 8, 0)
		row.tag = Font(row, "GameFontHighlightSmall", "RIGHT")
		row.tag:SetPoint("RIGHT", -6, 0)
		local hv = row:CreateTexture(nil, "HIGHLIGHT")
		hv:SetTexture(WHITE); hv:SetAllPoints(); hv:SetVertexColor(unpack(C.hover))
		row:SetScript("OnClick", function(self)
			local d = self.data; if not d then return end
			local s = Store(); local e = CurrentEntry(); if not s or not e then return end
			local p, _, _, defaults = SourceOf(s, e); if not p then return end
			local c = ChecksFor(e, p, defaults)
			c[d.id] = not c[d.id]
			UpdateComps()
		end)
		f.compRows[i] = row
	end
	f.compScroll = MakeScrollList(list, "PlugAndPlayCompScroll", COMP_ROWS, ROWH, 6, -6, 1, UpdateComps)
	f.compScroll:SetPoint("RIGHT", list, "RIGHT", -28, 0)
	list:EnableMouseWheel(true)
	list:SetScript("OnMouseWheel", function(_, d)
		local sb = _G["PlugAndPlayCompScrollScrollBar"]; sb:SetValue(sb:GetValue() - d * ROWH * 3)
	end)

	-- status + buttons
	f.status = Font(f, "GameFontHighlightSmall")
	f.status:SetPoint("BOTTOMLEFT", 12, 44)
	f.status:SetPoint("BOTTOMRIGHT", -12, 44)

	local defs = {
		{ "load",    "Load Selected",  DoLoadSelected, "Load Selected", "Loads only the ticked parts onto this character (or saves them, if you picked 'Save only some parts...'). Shows a summary first. Unticked parts stay untouched.", "accent" },
		{ "saveNew", "Save New",       DoSaveNew,      "Save New", "Saves everything on this character as a new full preset." },
		{ "update",  "Update Selected", DoUpdate,      "Update Selected", "Full preset: re-saves only the ticked parts from this character.\nCustom preset: saves the ticked list." },
		{ "custom",  "Save as Custom", DoSaveCustom,   "Save as Custom Preset", "Saves the ticked parts as a custom preset that always uses this full preset's latest data." },
		{ "rename",  "Rename",         DoRename,       "Rename", "Renames the selected preset. Custom presets follow a renamed full preset." },
		{ "delete",  "Delete",         DoDelete,       "Delete", "Deletes the selected preset (asks first, and lists custom presets that use it).", "danger" },
		{ "restore", "Restore",        DoRestore,      "Restore", "Puts this character back exactly how it was before your first load (everything).\nTo restore only some parts, select 'Original backup' on the left." },
		{ "undo",    "Undo",           DoUndo,         "Undo last load", "Puts back the parts your last load changed." },
	}
	f.buttons = {}
	local bw = (W - 20 - 7 * 6) / 8
	for i, d in ipairs(defs) do
		local b = MakeButton(f, d[2], bw, 26, d[3], d[4], d[5], d[6])
		b:SetPoint("BOTTOMLEFT", 10 + (i - 1) * (bw + 6), 10)
		f.buttons[d[1]] = b
	end

	f:SetScript("OnShow", function() Refresh() end)
	f:RegisterEvent("PLAYER_REGEN_DISABLED")
	f:RegisterEvent("PLAYER_REGEN_ENABLED")
	f:SetScript("OnEvent", function() Refresh() end)
	return f
end

function P.ToggleUI()
	if not frame then Build() end
	if frame:IsShown() then frame:Hide() else frame:Show() end
end

----------------------------------------------------------------------------- minimap button
local mmb
local function PositionMinimap()
	local a = math.rad(PlugAndPlayDB.minimap.angle or 215)
	local r = (Minimap:GetWidth() / 2) + 8
	mmb:ClearAllPoints()
	mmb:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
end

function P.CreateMinimapButton()
	if mmb or not Minimap then return end
	PlugAndPlayDB.minimap = PlugAndPlayDB.minimap or { angle = 215 }
	mmb = CreateFrame("Button", "PlugAndPlayMinimapButton", Minimap)
	Size(mmb, 31, 31)
	mmb:SetFrameStrata("MEDIUM")
	mmb:SetFrameLevel(8)
	mmb:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
	local icon = mmb:CreateTexture(nil, "BACKGROUND")
	icon:SetTexture("Interface\\Icons\\INV_Misc_Gear_01")
	Size(icon, 20, 20)
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	icon:SetPoint("TOPLEFT", 6, -5)
	local border = mmb:CreateTexture(nil, "OVERLAY")
	border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
	Size(border, 53, 53)
	border:SetPoint("TOPLEFT")
	mmb:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	mmb:RegisterForDrag("LeftButton")
	mmb:SetScript("OnClick", function(self, button)
		if button == "RightButton" then P.ToggleMinimapButton() else P.ToggleUI() end
	end)
	mmb:SetScript("OnDragStart", function(self)
		self:SetScript("OnUpdate", function()
			local mx, my = Minimap:GetCenter()
			local px, py = GetCursorPosition()
			local sc = Minimap:GetEffectiveScale()
			PlugAndPlayDB.minimap.angle = math.deg(math.atan2(py / sc - my, px / sc - mx))
			PositionMinimap()
		end)
	end)
	mmb:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
	mmb:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:SetText("PlugAndPlay", 0.2, 0.8, 0.6)
		GameTooltip:AddLine("Left-click: open / close", 1, 1, 1)
		GameTooltip:AddLine("Drag: move", 1, 1, 1)
		GameTooltip:AddLine("Right-click: hide (bring back with /pnp minimap)", 1, 1, 1)
		GameTooltip:Show()
	end)
	mmb:SetScript("OnLeave", function() GameTooltip:Hide() end)
	PositionMinimap()
	if PlugAndPlayDB.minimap.hide then mmb:Hide() end
end

function P.ToggleMinimapButton()
	if not mmb then P.CreateMinimapButton() end
	if not mmb then return end
	local db = PlugAndPlayDB.minimap
	db.hide = not db.hide
	if db.hide then mmb:Hide(); Print("Minimap button hidden. /pnp minimap brings it back.") else mmb:Show(); Print("Minimap button shown.") end
end
