--[[ PlugAndPlay merging: loading shared (account-wide) settings without wiping what other
  characters on the account use. WeakAuras is merged aura by aura. ]]

PlugAndPlay = PlugAndPlay or {}
local P = PlugAndPlay

-- add:     keep every aura already here, add the ones that are missing
-- update:  same, but auras that exist in both take the preset's version
-- replace: the preset's auras replace everything
P.WA_MODES = { "add", "update", "replace" }
P.WA_LABEL = { add = "Add missing", update = "Add + update", replace = "Replace all" }

local function Same(a, b, depth)
	if type(a) ~= "table" or type(b) ~= "table" then return a == b end
	if (depth or 0) > 60 then return true end
	for k, v in pairs(a) do if not Same(v, b[k], (depth or 0) + 1) then return false end end
	for k in pairs(b) do if a[k] == nil then return false end end
	return true
end

local function HasClassLimit(d)
	local l = d.load
	return type(l) == "table" and (l.use_class ~= nil or l.use_name ~= nil or l.use_namerealm ~= nil or l.use_spellknown ~= nil
		or l.use_talent ~= nil or l.use_class_and_spec ~= nil or l.use_never ~= nil)
end

-- res: this account's WeakAurasSaved (changed in place), src: the preset's.
-- returns res, stats { added, updated, kept (same aura, other settings), same, open (added without class limit) }
function P.MergeWA(res, src, mode)
	local st = { added = 0, updated = 0, kept = 0, same = 0, open = 0 }
	res.displays = type(res.displays) == "table" and res.displays or {}
	local cur, new = res.displays, src.displays or {}
	local byUid = {}
	for id, d in pairs(cur) do if d.uid then byUid[d.uid] = id end end

	-- 1) which of the preset's auras are already here (uid stays the same when an aura is renamed)
	local map, added = {}, {} -- map: name in the preset -> name here
	for id, d in pairs(new) do
		local here = d.uid and byUid[d.uid] or nil
		if not here and cur[id] and (not d.uid or not cur[id].uid) then here = id end
		map[id] = here
	end
	for id in pairs(new) do
		if not map[id] then
			local name, i = id, 2
			while cur[name] or (name ~= id and new[name]) or added[name] do name = id.." "..i; i = i + 1 end -- another aura has this name
			map[id] = name
			added[name] = id
		end
	end
	local addedFrom = {}
	for _, id in pairs(added) do addedFrom[id] = true end

	-- 2) copy
	local function fixAnchor(d)
		local a = d.anchorFrameFrame
		if type(a) == "string" and a:sub(1, 10) == "WeakAuras:" and map[a:sub(11)] then d.anchorFrameFrame = "WeakAuras:"..map[a:sub(11)] end
	end
	for id, d in pairs(new) do
		local name = map[id]
		if addedFrom[id] then
			d.id = name
			fixAnchor(d)
			if d.parent then d.parent = map[d.parent] end
			cur[name] = d
			st.added = st.added + 1
			if not d.controlledChildren and not HasClassLimit(d) then st.open = st.open + 1 end
		else
			local old = cur[name]
			local oldId, oldParent, oldKids = old.id, old.parent, old.controlledChildren
			local id2, parent2, kids2 = d.id, d.parent, d.controlledChildren
			-- compare settings only, not the name or the place in a group
			d.id, d.parent, d.controlledChildren, old.id, old.parent, old.controlledChildren = nil, nil, nil, nil, nil, nil
			local same = Same(old, d)
			old.id, old.parent, old.controlledChildren = oldId, oldParent, oldKids
			if same then st.same = st.same + 1
			elseif mode == "update" and (oldKids ~= nil) == (kids2 ~= nil) then
				d.id, d.parent, d.controlledChildren = oldId, oldParent, oldKids
				fixAnchor(d)
				cur[name] = d
				st.updated = st.updated + 1
			else st.kept = st.kept + 1 end
			if cur[name] ~= d then d.id, d.parent, d.controlledChildren = id2, parent2, kids2 end
		end
	end

	-- 3) group links. Added groups keep only children that really are in them here
	for name in pairs(added) do
		local d = cur[name]
		if d.controlledChildren then
			local kids, had = {}, #d.controlledChildren
			for _, c in ipairs(d.controlledChildren) do
				local cn = map[c]
				if cn and added[cn] and cur[cn] and cur[cn].parent == name then kids[#kids + 1] = cn end
			end
			d.controlledChildren = kids
			if had > 0 and #kids == 0 then d.pnpEmpty = true end
		end
	end
	-- a group whose auras all live in other groups here (it was renamed or split): don't add an empty shell
	local again = true
	while again do
		again = false
		for name in pairs(added) do
			local d = cur[name]
			if d and d.pnpEmpty then
				local par = d.parent and cur[d.parent]
				cur[name] = nil; added[name] = nil
				st.added = st.added - 1
				again = true
				if par and added[d.parent] and par.controlledChildren then
					for i = #par.controlledChildren, 1, -1 do if par.controlledChildren[i] == name then table.remove(par.controlledChildren, i) end end
					if #par.controlledChildren == 0 then par.pnpEmpty = true end
				end
				break
			end
		end
	end
	-- added auras that belong in a group that was already here: append them, in the preset's order
	for id, d in pairs(new) do
		local g = map[id]
		if not addedFrom[id] and cur[g] and cur[g].controlledChildren then
			local list = {}
			for _, c in ipairs((d ~= cur[g] and d.controlledChildren) or {}) do list[#list + 1] = map[c] end
			local seen = {}
			for _, c in ipairs(cur[g].controlledChildren) do seen[c] = true end
			for _, c in ipairs(list) do
				if added[c] and cur[c] and cur[c].parent == g and not seen[c] then
					seen[c] = true
					table.insert(cur[g].controlledChildren, c)
				end
			end
		end
	end
	for name in pairs(added) do
		local d = cur[name]
		local par = d.parent and cur[d.parent]
		if d.parent and (not par or not par.controlledChildren) then d.parent = nil
		elseif par then
			local found = false
			for _, c in ipairs(par.controlledChildren) do if c == name then found = true break end end
			if not found then table.insert(par.controlledChildren, name) end
		end
	end
	for k, v in pairs(src) do if res[k] == nil then res[k] = v end end
	return res, st
end

-- Tables holding named sets (profiles, one entry per character...): the preset's entries win,
-- entries that exist only on this account are kept. The number is how many levels down that goes.
local KEEP = { BindPadVars = 0, saved_keybindings = 0, DBM_AllSavedOptions = 0, DBT_AllPersistentOptions = 0,
	MSBTProfiles_SavedVars = 1, ActionBarSaverDB = 2 }
local function KeepDepth(var)
	if KEEP[var] then return KEEP[var] end
	if var:find("^DBM.+_AllSavedVars$") then return 0 end
end
local function Fill(res, cur, depth)
	for k, v in pairs(cur) do
		if res[k] == nil then res[k] = v
		elseif depth > 0 and type(res[k]) == "table" and type(v) == "table" then Fill(res[k], v, depth - 1) end
	end
end

-- src: the preset's value, already remapped. cur: a copy of this account's value. o/n: old and new character
function P.MergeShared(var, src, cur, o, n)
	if var == "BindPadVars" then
		local mine, new = "PROFILE_"..o.realm.."_"..o.name, "PROFILE_"..n.realm.."_"..n.name
		if src[mine] ~= nil and mine ~= new then src[new] = P.Copy(src[mine]) end
		if type(cur) == "table" then
			for k in pairs(src) do
				if type(k) == "string" and k:sub(1, 8) == "PROFILE_" and k ~= new and cur[k] ~= nil then src[k] = cur[k] end
			end
		end
	end
	local depth = KeepDepth(var)
	if depth and type(cur) == "table" then Fill(src, cur, depth) end
	return src
end
