--!nonstrict
-- Steal The XMas v2 – nyelvváltás (kliens oldali, futás közbeni fordítás).
-- Az angol a forrásnyelv: a kód angolul írja a szövegeket, ez a modul a kiírt szövegeket cseréli le
-- a kiválasztott nyelvre. Így a meglévő UI-kódot nem kell átírni.
-- A fordítások a gyerek-modulokban (hu, sk, de, ru) vannak: { [angol] = fordítás }. Háromféle kulcs van:
--   1. teljes szöveg:   ["Daily Wheel"] = "Napi kerék"
--   2. sablon számokkal: a szövegben minden szám-szerű token ({$}12, 1.5K, 4:46:53, 100%, x2 -> x{1}) helyén {1}, {2}...
--      ["Next spin in {1}"] = "Következő pörgetés: {1}"  (a fordításban a sorrend szabadon változhat)
--   3. töredék: összefűzött szövegek fix darabjai (pl. " placed in your pen!"), legalább 4 betű; ezeket
--      a modul a szövegen belül cseréli, ha az 1. és 2. nem talált.
--   4. nevek (_Names al-tábla): petek, díszek, biomok, bossok, termékek... Ezek MINDEN szövegben cserélődnek,
--      akkor is, ha a mondat sablonnal (1-2.) fordult le (pl. "Quest reward: Woolwrap").
local Lang = {}

Lang.Codes = { "en", "hu", "sk", "de", "ru" }
Lang.Names = { en = "English", hu = "Magyar", sk = "Slovenčina", de = "Deutsch", ru = "Русский" }
Lang.Current = "en"

local tables = {}
local fragments = {} -- [code] = { {from, to}, ... } hossz szerint csökkenő
local names = {} -- [code] = { {from, to}, ... } nevek, hossz szerint csökkenő
local cache = {}

local function load(code: string)
	if code == "en" or tables[code] then
		return tables[code]
	end
	local mod = script:FindFirstChild(code)
	local ok, t = pcall(function()
		return mod and require(mod) or {}
	end)
	t = ok and type(t) == "table" and t or {}
	local nm = {}
	if type(t._Names) == "table" then
		for k, v in pairs(t._Names) do
			if type(k) == "string" and type(v) == "string" and v ~= "" then
				if t[k] == nil then
					t[k] = v
				end
				table.insert(nm, { k, v })
			end
		end
	end
	table.sort(nm, function(a, b)
		return #a[1] > #b[1]
	end)
	names[code] = nm
	tables[code] = t
	local frags = {}
	for k, v in pairs(t) do
		if type(k) == "string" and type(v) == "string" and not k:find("{%d}") and #k >= 4 and k:find("%a%a") then
			table.insert(frags, { k, v })
		end
	end
	table.sort(frags, function(a, b)
		return #a[1] > #b[1]
	end)
	fragments[code] = frags
	cache[code] = {}
	return t
end

-- szám-szerű tokenek: $1.2K, 4:46:53, 12, 3.5, 100%, 1,000 ; az "x2" szorzóban csak a szám a token
local NUM = "%$?%d[%d,%.:]*[KMBTQ]?%%?"

local function template(text: string)
	local vals = {}
	local key = text:gsub(NUM, function(tok)
		table.insert(vals, tok)
		return "{" .. #vals .. "}"
	end)
	return key, vals
end

local function isWordChar(c: string?)
	return c ~= nil and c ~= "" and c:match("[%w]") ~= nil
end

-- a lista elemeit szóhatáron cseréli a szövegben
local function replaceAll(s: string, list): string
	for _, fr in ipairs(list) do
		local from, to = fr[1], fr[2]
		local i = 1
		while true do
			local a, b = s:find(from, i, true)
			if not a then
				break
			end
			local before, after = s:sub(a - 1, a - 1), s:sub(b + 1, b + 1)
			local okL = a == 1 or not isWordChar(before) or not isWordChar(from:sub(1, 1))
			local okR = b == #s or not isWordChar(after) or not isWordChar(from:sub(-1))
			if okL and okR then
				s = s:sub(1, a - 1) .. to .. s:sub(b + 1)
				i = a + #to
			else
				i = b + 1
			end
		end
	end
	return s
end

local function translate(text: string, code: string): string
	local t = load(code)
	if not t or text == "" then
		return text
	end
	local c = cache[code]
	local hit = c[text]
	if hit then
		return hit
	end
	local out = t[text]
	if not out then
		local trimmed = text:match("^%s*(.-)%s*$")
		if trimmed ~= text and t[trimmed] then
			out = text:gsub(trimmed:gsub("%p", "%%%0"), (t[trimmed]:gsub("%%", "%%%%")), 1)
		end
	end
	if not out then
		local key, vals = template(text)
		if #vals > 0 and t[key] then
			out = t[key]:gsub("{(%d+)}", function(n)
				return vals[tonumber(n)] or ""
			end)
		end
	end
	if not out then
		-- töredékek cseréje a szövegen belül (csak szóhatáron)
		out = replaceAll(text, fragments[code])
	elseif #names[code] > 0 then
		-- a sablonnal fordított mondatban maradt angol nevek
		out = replaceAll(out, names[code])
	end
	if #c < 5000 then
		c[text] = out
	end
	return out
end

function Lang.T(text: string): string
	if Lang.Current == "en" or type(text) ~= "string" then
		return text
	end
	return translate(text, Lang.Current)
end

-- Kliens: a megadott gyökér alatti összes szöveg automatikus fordítása -------------------------------------
local bound = setmetatable({}, { __mode = "k" }) -- [TextObject] = eredeti angol szöveg
local applying = setmetatable({}, { __mode = "k" })
local applied = setmetatable({}, { __mode = "k" }) -- [TextObject] = az általunk utoljára beírt szöveg

local function apply(obj)
	local src = bound[obj]
	if src == nil then
		return
	end
	local want = Lang.Current == "en" and src or translate(src, Lang.Current)
	applied[obj] = want
	if obj.Text ~= want then
		applying[obj] = true
		obj.Text = want
		applying[obj] = nil
	end
end

local function bind(obj)
	if bound[obj] ~= nil or obj:IsA("TextBox") or obj:GetAttribute("NoTranslate") then
		return
	end
	bound[obj] = obj.Text
	obj:GetPropertyChangedSignal("Text"):Connect(function()
		-- (a jelzés késleltetve is érkezhet: a saját beírásunkat a szöveg alapján ismerjük fel)
		if applying[obj] or obj.Text == applied[obj] then
			return
		end
		bound[obj] = obj.Text -- a kód új (angol) szöveget írt
		apply(obj)
	end)
	apply(obj)
end

-- ProximityPrompt: ActionText + ObjectText
local prompts = setmetatable({}, { __mode = "k" }) -- [prompt] = { ActionText = angol, ObjectText = angol }
local function applyPrompt(pp)
	local src = prompts[pp]
	for _, prop in ipairs({ "ActionText", "ObjectText" }) do
		local want = Lang.Current == "en" and src[prop] or translate(src[prop], Lang.Current)
		src["_" .. prop] = want
		if pp[prop] ~= want then
			pp[prop] = want
		end
	end
end
local function bindPrompt(pp)
	if prompts[pp] or pp:GetAttribute("NoTranslate") then
		return
	end
	prompts[pp] = { ActionText = pp.ActionText, ObjectText = pp.ObjectText }
	for _, prop in ipairs({ "ActionText", "ObjectText" }) do
		pp:GetPropertyChangedSignal(prop):Connect(function()
			local src = prompts[pp]
			if pp[prop] ~= src["_" .. prop] then
				src[prop] = pp[prop]
				applyPrompt(pp)
			end
		end)
	end
	applyPrompt(pp)
end

local function bindAny(d)
	if d:IsA("TextLabel") or d:IsA("TextButton") then
		bind(d)
	elseif d:IsA("ProximityPrompt") then
		bindPrompt(d)
	end
end

function Lang.Bind(root: Instance)
	for _, d in ipairs(root:GetDescendants()) do
		bindAny(d)
	end
	root.DescendantAdded:Connect(bindAny)
end

Lang.Changed = Instance.new("BindableEvent")

function Lang.Set(code: string)
	if not Lang.Names[code] then
		code = "en"
	end
	if code == Lang.Current then
		return
	end
	Lang.Current = code
	load(code)
	for obj in pairs(bound) do
		if obj.Parent then
			apply(obj)
		end
	end
	for pp in pairs(prompts) do
		if pp.Parent then
			applyPrompt(pp)
		end
	end
	Lang.Changed:Fire(code)
end

return Lang
