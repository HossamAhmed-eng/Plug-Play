--[[ PlugAndPlay storage. WoW 3.3.5a fails to read back very large SavedVariables files (12 MB was
  fine, 24 MB and 47 MB came back empty), so addon settings are stored as short text chunks in a
  shared pool, and every piece of text only once in a word list. Identical data is stored once,
  however many presets, backups and undos use it.

  Tokens:  {  }  T  F  N<number>;  Q<2 characters>  R<3 characters>   (Q and R point into the word list) ]]

PlugAndPlay = PlugAndPlay or {}
local P = PlugAndPlay

local CUT_SMALL, CUT_BIG = 4000, 48000
local HUGE = 1 / 0

-- word ids as 2 or 3 characters; none of these characters is itself a token or needs escaping
local ALPHA = "abcdefghijklmnopqrstuvwxyz0123456789ABCDEGHIJKLMOPSUVWXYZ!#$%&()*+,-./:<=>?@[]^_`"
local BASE, DIGIT, CHAR = #ALPHA, {}, {}
for i = 1, BASE do CHAR[i - 1] = ALPHA:sub(i, i); DIGIT[ALPHA:sub(i, i)] = i - 1 end
local BASE2 = BASE * BASE
local refText, refId = {}, {}
local function RefOf(id)
	local t = refText[id]
	if t then return t end
	local a, b = id % BASE, math.floor(id / BASE) % BASE
	if id < BASE2 then t = "Q"..CHAR[b]..CHAR[a]
	else
		local c = math.floor(id / BASE2)
		if c >= BASE then error("PlugAndPlay: too many different texts") end
		t = "R"..CHAR[c]..CHAR[b]..CHAR[a]
	end
	refText[id] = t; refId[t] = id
	return t
end
local function IdOf(t)
	local id = refId[t]
	if id then return id end
	id = 0
	for i = 2, #t do id = id * BASE + (DIGIT[t:sub(i, i)] or error("damaged data")) end
	refId[t] = id
	return id
end

local wordIndex, wordsFor
local function WordId(s, w)
	if wordsFor ~= s.words or not s.words then
		s.words = s.words or {}
		wordIndex, wordsFor = {}, s.words
		s.wordTop = 0
		for id, t in pairs(s.words) do wordIndex[t] = id; if id > s.wordTop then s.wordTop = id end end
	end
	local id = wordIndex[w]
	if not id then
		id = s.wordTop + 1
		s.wordTop = id
		s.words[id] = w
		wordIndex[w] = id
	end
	return id
end

local function NumText(n)
	if n ~= n then return "nan" elseif n == HUGE then return "inf" elseif n == -HUGE then return "-inf" end
	local t = string.format("%.14g", n)
	if tonumber(t) ~= n then t = string.format("%.17g", n) end
	return t
end
local function TextNum(t)
	if t == "inf" then return HUGE elseif t == "-inf" then return -HUGE elseif t == "nan" then return 0 end
	return tonumber(t)
end

local RANK = { number = 1, string = 2, boolean = 3 }
local function KeyLess(a, b)
	local ta, tb = type(a), type(b)
	if ta ~= tb then return RANK[ta] < RANK[tb] end
	if ta == "boolean" then return a and not b end
	return a < b
end

-- value -> list of text chunks. Keys are sorted so equal data always gives equal chunks.
-- Functions, frames and loops are skipped, like WoW does.
function P.Serialize(s, value)
	local chunks, buf, n, size = {}, {}, 0, 0
	local path = {}
	local function put(t) n = n + 1; buf[n] = t; size = size + #t end
	local function cut()
		if n > 0 then chunks[#chunks + 1] = table.concat(buf, "", 1, n) end
		buf, n, size = {}, 0, 0
	end
	local function ok(v)
		local t = type(v)
		return t == "string" or t == "number" or t == "boolean" or (t == "table" and not path[v])
	end
	local function write(v, depth)
		local t = type(v)
		if t == "string" then put(RefOf(WordId(s, v)))
		elseif t == "number" then put("N"..NumText(v)..";")
		elseif t == "boolean" then put(v and "T" or "F")
		else
			path[v] = true
			put("{")
			local keys = {}
			for k, x in pairs(v) do if RANK[type(k)] and ok(x) then keys[#keys + 1] = k end end
			table.sort(keys, KeyLess)
			for _, k in ipairs(keys) do
				local x = v[k]
				if size > CUT_BIG or (depth < 2 and size > CUT_SMALL and type(x) == "table") then cut() end
				write(k, depth + 1)
				write(x, depth + 1)
			end
			put("}")
			path[v] = nil
		end
	end
	if not ok(value) then return nil end
	write(value, 0)
	cut()
	return chunks
end

-- list of chunks -> value
function P.Deserialize(s, chunks)
	local words = s.words or {}
	local root, stack, top, cur, key = nil, {}, 0, nil, nil
	for _, c in ipairs(chunks) do
		local pos, len = 1, #c
		while pos <= len do
			local op = c:sub(pos, pos)
			local v
			if op == "}" then
				if top == 0 then error("damaged data") end
				cur = stack[top]; stack[top] = nil; top = top - 1
				if cur == false then cur = nil end
				pos = pos + 1
			else
				if op == "{" then v = {}; pos = pos + 1
				elseif op == "T" then v = true; pos = pos + 1
				elseif op == "F" then v = false; pos = pos + 1
				elseif op == "N" then
					local e = c:find(";", pos, true); v = TextNum(c:sub(pos + 1, e - 1)); pos = e + 1
				elseif op == "Q" then v = words[IdOf(c:sub(pos, pos + 2))]; pos = pos + 3
				elseif op == "R" then v = words[IdOf(c:sub(pos, pos + 3))]; pos = pos + 4
				end
				if v == nil then error("damaged data") end
				if cur == nil then root = v
				elseif key == nil then key = v
				else cur[key] = v; key = nil end
				if op == "{" then top = top + 1; stack[top] = cur or false; cur = v end
			end
		end
	end
	if top ~= 0 then error("damaged data") end
	return root
end

----------------------------------------------------------------------------- pool
local index, indexFor -- [chunk text] = id, for the pool it was built from
local function Index(s)
	s.pool = s.pool or {}
	if indexFor ~= s.pool then
		index, indexFor = {}, s.pool
		local top = 0
		for id, t in pairs(s.pool) do index[t] = id; if id > top then top = id end end
		s.poolTop = math.max(s.poolTop or 0, top)
	end
	return index
end

-- stores a value, returns the chunk ids as text ("12 13 14")
function P.Pack(s, value)
	local chunks = P.Serialize(s, value)
	if not chunks then return nil end
	local idx, ids = Index(s), {}
	for i, t in ipairs(chunks) do
		local id = idx[t]
		if not id then
			id = s.poolTop + 1
			s.poolTop = id
			s.pool[id] = t
			idx[t] = id
		end
		ids[i] = id
	end
	return table.concat(ids, " ")
end

function P.Unpack(s, ids)
	local chunks = {}
	for id in ids:gmatch("%d+") do
		local t = s.pool and s.pool[tonumber(id)]
		if not t then error("missing data") end
		chunks[#chunks + 1] = t
	end
	return P.Deserialize(s, chunks)
end

local function Each(s, fn)
	for _, group in ipairs({ s.presets, s.backups, s.undo }) do
		for _, p in pairs(group or {}) do fn(p) end
	end
end

-- drops chunks nothing uses any more; returns the packed size in bytes
function P.Collect(s)
	local used, size = {}, 0
	Each(s, function(p)
		for _, ids in pairs(p.packed or {}) do for id in ids:gmatch("%d+") do used[tonumber(id)] = true end end
	end)
	local idx, drop = Index(s), {}
	for id, t in pairs(s.pool) do if used[id] then size = size + #t else drop[#drop + 1] = id end end
	for _, id in ipairs(drop) do idx[s.pool[id]] = nil; s.pool[id] = nil end
	if #drop > 0 then
		local keep = {}
		for _, t in pairs(s.pool) do
			for ref in t:gmatch("Q..") do keep[ref] = true end
			for ref in t:gmatch("R...") do keep[ref] = true end
		end
		local ids = {}
		for ref in pairs(keep) do ids[IdOf(ref)] = true end
		for id in pairs(s.words or {}) do if not ids[id] then s.words[id] = nil end end
		wordsFor = nil -- rebuild the index
	end
	for _, w in pairs(s.words or {}) do size = size + #w end
	return size
end

-- converts presets saved by older versions (plain tables) to packed ones
function P.PackOld(s)
	local did = 0
	Each(s, function(p)
		if p.sv then
			p.packed = p.packed or {}
			p.svInfo = p.svInfo or {}
			for var, v in pairs(p.sv) do
				p.packed[var] = P.Pack(s, v)
				p.svInfo[var] = p.svInfo[var] or {}
				p.svInfo[var].ace = P.IsAce(v) or nil
			end
			p.sv = nil
			did = did + 1
		end
	end)
	return did
end

function P.HasVar(p, var) return p.packed ~= nil and p.packed[var] ~= nil end
-- a fresh copy of one stored variable
function P.GetVar(s, p, var) return P.Unpack(s, p.packed[var]) end
