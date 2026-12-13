local BYTE_ESC = {}
for i = 0, 255 do
	local d
	if i < 10 then d = "00" .. i
	elseif i < 100 then d = "0" .. i
	else d = tostring(i) end
	BYTE_ESC[i] = "\\" .. d
end

local ESC_ONE = {}
for i = 0, 255 do
	if i >= 32 and i <= 126 and i ~= 34 and i ~= 92 then
		ESC_ONE[i] = string.char(i)
	else
		ESC_ONE[i] = BYTE_ESC[i]
	end
end

local NAME_S, NAME_C = {}, {}
for i = 0, 255 do
	local ch = string.char(i)
	NAME_S[i] = ch:match("[%a_]") ~= nil
	NAME_C[i] = ch:match("[%w_]") ~= nil
end

function readAll(path)
	local fd, err = io.open(path, "rb")
	if not fd then return nil, tostring(err) end
	local data = fd:read("*a")
	fd:close()
	if not data then return nil, L("Read returned empty") end
	return data
end

function writeAll(path, data)
	local fd, err = io.open(path, "wb")
	if not fd then return nil, tostring(err) end
	local ok, werr = pcall(function() fd:write(data) end)
	fd:close()
	if not ok then return nil, tostring(werr) end
	return true
end

function compileSource(src, chunkname)
	local f, err = load(src, chunkname)
	if not f then return nil, tostring(err) end
	local ok, bc = pcall(string.dump, f)
	if not ok then return nil, tostring(bc) end
	return bc
end

function checkBytecode(bc, chunkname)
	local f, err = load(bc, chunkname)
	if not f then return nil, tostring(err) end
	return true
end

function evalExpr(txt)
	local f = load("return " .. txt)
	if not f then return nil end
	local ok, v = pcall(f)
	if not ok then return nil end
	return v
end

function escByte(s)
	local out = {}
	for i = 1, #s do
		out[i] = ESC_ONE[s:byte(i)]
	end
	return table.concat(out)
end

function escapeBytes(s)
	return (s:gsub("[\0-\255]", function(c)
		return BYTE_ESC[c:byte()]
	end))
end

function encStr(v)
	local n = #v
	local k = n
	local o = {}
	for i = 1, n do
		k = (k * 33 + n + i) % 251
		o[i] = string.char((v:byte(i) + k) % 256)
	end
	return table.concat(o)
end

function decStr(t)
	local n = #t
	local k = n
	local o = {}
	for i = 1, n do
		k = (k * 33 + n + i) % 251
		o[i] = string.char((t:byte(i) - k) % 256)
	end
	return table.concat(o)
end

function skipWsAt(src, p, n)
	while p <= n do
		local b = src:byte(p)
		if b == 32 or b == 9 or b == 13 or b == 10 then p = p + 1 else break end
	end
	return p
end

function scanLong(src, i, n)
	local j = i + 1
	local level = 0
	while j <= n and src:byte(j) == 61 do
		level = level + 1
		j = j + 1
	end
	if src:byte(j) ~= 91 then return nil end
	j = j + 1
	local close = "]" .. string.rep("=", level) .. "]"
	local s, e = src:find(close, j, true)
	if not s then return nil end
	return e
end

function scanShort(src, i, n)
	local q = src:byte(i)
	local j = i + 1
	while j <= n do
		local c = src:byte(j)
		if c == 92 then
			j = j + 2
		elseif c == q then
			return j
		elseif c == 10 then
			return j - 1
		else
			j = j + 1
		end
	end
	return n
end

function scanNumber(src, i, n)
	local j = i
	local function at(k)
		if k > n then return "" end
		return src:sub(k, k)
	end
	if at(j) == "0" and (at(j + 1) == "x" or at(j + 1) == "X") then
		j = j + 2
		while j <= n and at(j):match("[%x%.]") do j = j + 1 end
		local p = at(j)
		if p == "p" or p == "P" then
			j = j + 1
			local s = at(j)
			if s == "+" or s == "-" then j = j + 1 end
			while j <= n and at(j):match("%d") do j = j + 1 end
		end
	else
		while j <= n and at(j):match("%d") do j = j + 1 end
		if at(j) == "." and at(j + 1) ~= "." then
			j = j + 1
			while j <= n and at(j):match("%d") do j = j + 1 end
		end
		local e = at(j)
		if e == "e" or e == "E" then
			local k = j + 1
			if at(k) == "+" or at(k) == "-" then k = k + 1 end
			if at(k):match("%d") then
				j = k
				while j <= n and at(j):match("%d") do j = j + 1 end
			end
		end
	end
	return j
end

function numExpr(lit)
	local v = evalExpr(lit)
	if type(v) ~= "number" then return lit end
	if v ~= v then return lit end
	if v == math.huge or v == -math.huge then return lit end
	local av = v < 0 and -v or v
	if av < 16 then return lit end
	local isInt = math.type ~= nil and math.type(v) == "integer"
	local vType = math.type and math.type(v) or nil
	for _ = 1, 24 do
		local a = math.random(-65536, 65536)
		local b = v - a
		if a + b == v then
			local bs
			if isInt then
				bs = string.format("%d", b)
			else
				bs = string.format("%.17g", b)
				if not bs:find("[%.eE]") then bs = bs .. ".0" end
			end
			local nb = tonumber(bs)
			if nb and a + nb == v then
				local r = a + nb
				if not vType or (math.type and math.type(r) == vType) then
					return "(" .. a .. "+" .. bs .. ")"
				end
			end
		end
	end
	return lit
end

function funcHead(src, j, n, out, add, opt)
	local p = skipWsAt(src, j, n)
	if not (p <= n and NAME_S[src:byte(p)]) then
		out[#out + 1] = "function"
		return j
	end
	local q = p
	while q <= n and NAME_C[src:byte(q)] do q = q + 1 end
	local parts = { src:sub(p, q - 1) }
	local r = skipWsAt(src, q, n)
	local isMethod = false
	local fnEnd = q
	while r <= n and src:byte(r) == 46 do
		local r3 = skipWsAt(src, r + 1, n)
		if not (r3 <= n and NAME_S[src:byte(r3)]) then break end
		local r4 = r3
		while r4 <= n and NAME_C[src:byte(r4)] do r4 = r4 + 1 end
		parts[#parts + 1] = src:sub(r3, r4 - 1)
		fnEnd = r4
		r = skipWsAt(src, r4, n)
	end
	if r <= n and src:byte(r) == 58 then
		local r3 = skipWsAt(src, r + 1, n)
		if r3 <= n and NAME_S[src:byte(r3)] then
			local r4 = r3
			while r4 <= n and NAME_C[src:byte(r4)] do r4 = r4 + 1 end
			isMethod = true
			fnEnd = r4
		end
	end
	if opt.field and not isMethod and #parts > 1 then
		local acc = { parts[1] }
		for k = 2, #parts do
			acc[#acc + 1] = "[__g7(" .. add(parts[k]) .. ")]"
		end
		acc[#acc + 1] = "=function"
		out[#out + 1] = table.concat(acc)
	else
		out[#out + 1] = "function" .. src:sub(j, fnEnd - 1)
	end
	return fnEnd
end

function obfuscate(src, opt)
	if not (opt.str or opt.num or opt.field) then
		return src, {}
	end
	local out = {}
	local pool, seen = {}, {}
	local usePool = opt.str or opt.field
	local function add(v)
		if not usePool then return 0 end
		local k = seen[v]
		if k then return k end
		k = #pool + 1
		seen[v] = k
		pool[k] = v
		return k
	end
	local i, n = 1, #src
	while i <= n do
		local b = src:byte(i)
		if b == 45 and src:byte(i + 1) == 45 then
			local j = i + 2
			local e = nil
			if src:byte(j) == 91 then e = scanLong(src, j, n) end
			if e then
				out[#out + 1] = src:sub(i, e)
				i = e + 1
			else
				local nl = src:find("\n", i, true)
				if nl then
					out[#out + 1] = src:sub(i, nl - 1)
					i = nl
				else
					out[#out + 1] = src:sub(i, n)
					i = n + 1
				end
			end
		elseif b == 34 or b == 39 then
			local e = scanShort(src, i, n)
			local lit = src:sub(i, e)
			local done = false
			if opt.str then
				local v = evalExpr(lit)
				if type(v) == "string" and #v > 0 then
					out[#out + 1] = "(__g7(" .. add(v) .. "))"
					done = true
				end
			end
			if not done then out[#out + 1] = lit end
			i = e + 1
		elseif b == 91 then
			local e = scanLong(src, i, n)
			if e then
				local lit = src:sub(i, e)
				local done = false
				if opt.str then
					local v = evalExpr(lit)
					if type(v) == "string" and #v > 0 then
						out[#out + 1] = "(__g7(" .. add(v) .. "))"
						done = true
					end
				end
				if not done then out[#out + 1] = lit end
				i = e + 1
			else
				out[#out + 1] = "["
				i = i + 1
			end
		elseif b >= 48 and b <= 57 then
			local e = scanNumber(src, i, n)
			local lit = src:sub(i, e - 1)
			if opt.num then
				out[#out + 1] = numExpr(lit)
			else
				out[#out + 1] = lit
			end
			i = e
		elseif NAME_S[b] then
			local j = i + 1
			while j <= n and NAME_C[src:byte(j)] do j = j + 1 end
			local name = src:sub(i, j - 1)
			if name == "function" then
				i = funcHead(src, j, n, out, add, opt)
			else
				out[#out + 1] = name
				i = j
			end
		elseif b == 46 then
			if src:byte(i + 1) == 46 then
				if src:byte(i + 2) == 46 then
					out[#out + 1] = "..."
					i = i + 3
				else
					out[#out + 1] = ".."
					i = i + 2
				end
			elseif opt.field then
				local j = i + 1
				while j <= n do
					local bb = src:byte(j)
					if bb == 32 or bb == 9 or bb == 13 or bb == 10 then j = j + 1 else break end
				end
				if j <= n and NAME_S[src:byte(j)] then
					local k = j + 1
					while k <= n and NAME_C[src:byte(k)] do k = k + 1 end
					out[#out + 1] = "[__g7(" .. add(src:sub(j, k - 1)) .. ")]"
					i = k
				else
					out[#out + 1] = "."
					i = i + 1
				end
			else
				out[#out + 1] = "."
				i = i + 1
			end
		else
			local j = i + 1
			while j <= n do
				local bb = src:byte(j)
				if bb == 45 or bb == 34 or bb == 39 or bb == 91 or bb == 46 or NAME_S[bb] or (bb >= 48 and bb <= 57) then break end
				j = j + 1
			end
			out[#out + 1] = src:sub(i, j - 1)
			i = j
		end
	end
	return table.concat(out), pool
end
