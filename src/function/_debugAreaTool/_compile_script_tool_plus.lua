function _compile_script_tool_plus()
local CFG = {
	vfsFullCompile = true,
	blockSize      = 4096,
	syntaxCheck    = true,
	basicSuffix    = ".luac",
	vfsSuffix      = "_vfc",
	suffixVfs      = ".lua"
}

local OPT = {
	str   = false,
	num   = false,
	field = false,
	enc   = false,
	strip = false,
}


local function buildPreamble(pool)
	local t = {}
	t[#t + 1] = "local __g0,__g1,__g2,__g3=string.char,string.byte,table.concat,math.floor"
	t[#t + 1] = "local __g8={}"
	t[#t + 1] = "local __g6={}"
	t[#t + 1] = "local function __g5(s)"
	t[#t + 1] = "local n=#s"
	t[#t + 1] = "local k=n"
	t[#t + 1] = "local o={}"
	t[#t + 1] = "for i=1,n do"
	t[#t + 1] = "k=(k*33+n+i)%251"
	t[#t + 1] = "o[i]=__g0(__g3((__g1(s,i)-k)%256))"
	t[#t + 1] = "end"
	t[#t + 1] = "return __g2(o)"
	t[#t + 1] = "end"
	t[#t + 1] = "local function __g7(i)"
	t[#t + 1] = "local v=__g6[i]"
	t[#t + 1] = "if v then return v end"
	t[#t + 1] = "v=__g5(__g8[i])"
	t[#t + 1] = "__g6[i]=v"
	t[#t + 1] = "return v"
	t[#t + 1] = "end"
	for i = 1, #pool do
		t[#t + 1] = "__g8[" .. i .. "]=\"" .. escByte(encStr(pool[i])) .. "\""
	end
	return table.concat(t, "\n") .. "\n"
end

local function buildDec()
	local t = {}
	t[#t + 1] = "local __v0,__v1,__v2,__v3=string.char,string.byte,table.concat,math.floor"
	t[#t + 1] = "local function __v4(s)"
	t[#t + 1] = "local n=#s"
	t[#t + 1] = "local k=n"
	t[#t + 1] = "local o={}"
	t[#t + 1] = "for i=1,n do"
	t[#t + 1] = "k=(k*33+n+i)%251"
	t[#t + 1] = "o[i]=__v0(__v3((__v1(s,i)-k)%256))"
	t[#t + 1] = "end"
	t[#t + 1] = "return __v2(o)"
	t[#t + 1] = "end"
	return table.concat(t, "\n") .. "\n"
end

local function stripChunk(bc)
	if type(bc) ~= "string" or #bc < 40 then return nil end
	if bc:sub(1, 4) ~= "\27Lua" then return nil end
	if bc:byte(5) ~= 0x53 then return nil end
	local intSz, szSz, insSz, i64Sz, numSz
	intSz = bc:byte(13)
	szSz = bc:byte(14)
	insSz = bc:byte(15)
	i64Sz = bc:byte(16)
	numSz = bc:byte(17)
	if not intSz or intSz < 1 or intSz > 8 then return nil end
	if not szSz or szSz < 1 or szSz > 8 then return nil end
	if insSz ~= 4 then return nil end
	local P = 34
	local total = #bc
	local ranges = {}
	local function rb()
		if P > total then print("eof") end
		local v = bc:byte(P)
		P = P + 1
		return v
	end
	local function rint(size)
		local v, m = 0, 1
		for _ = 1, size do
			v = v + rb() * m
			m = m * 256
		end
		return v
	end
	local function rstr()
		local b = rb()
		local sz
		if b == 0xFF then
			sz = rint(szSz)
		else
			sz = b
		end
		if sz == 0 then return end
		if sz > total then print("badstr") end
		P = P + (sz - 1)
	end
	local function rproto()
		local sStart = P
		rstr()
		local sEnd = P - 1
		if sStart <= sEnd and bc:byte(sStart) ~= 0 then
			if bc:byte(sStart) ~= 0xFF then
				ranges[#ranges + 1] = { sStart, sEnd, "\0" }
			end
		end
		rint(intSz)
		rint(intSz)
		rb()
		rb()
		rb()
		local ncode = rint(intSz)
		if ncode * insSz > total then print("badcode") end
		P = P + ncode * insSz
		local nk = rint(intSz)
		for _ = 1, nk do
			local t = rb()
			if t == 0 then
			elseif t == 1 then
				P = P + 1
			elseif t == 3 then
				P = P + numSz
			elseif t == 19 then
				P = P + i64Sz
			elseif t == 4 or t == 20 then
				rstr()
			else
				print("badk")
			end
		end
		local nu = rint(intSz)
		P = P + nu * 2
		local np = rint(intSz)
		for _ = 1, np do
			rproto()
		end
		local dStart = P
		local nl = rint(intSz)
		P = P + nl * intSz
		local nloc = rint(intSz)
		for _ = 1, nloc do
			rstr()
			rint(intSz)
			rint(intSz)
		end
		local nup = rint(intSz)
		for _ = 1, nup do
			rstr()
		end
		ranges[#ranges + 1] = { dStart, P - 1, string.rep("\0", intSz * 3) }
	end
	rb()
	local ok = pcall(rproto)
	if not ok then return nil end
	if P ~= total + 1 then return nil end
	table.sort(ranges, function(a, b) return a[1] < b[1] end)
	local out = {}
	local cur = 1
	for i = 1, #ranges do
		local r = ranges[i]
		if r[1] < cur or r[2] < r[1] then return nil end
		out[#out + 1] = bc:sub(cur, r[1] - 1)
		out[#out + 1] = r[3]
		cur = r[2] + 1
	end
	out[#out + 1] = bc:sub(cur)
	local res = table.concat(out)
	if not load(res) then return nil end
	return res
end

local function longBracket(s)
	local lv = 1
	while s:find("]" .. string.rep("=", lv) .. "]", 1, true) do lv = lv + 1 end
	local eq = string.rep("=", lv)
	return "[" .. eq .. "[" .. s .. "]" .. eq .. "]"
end

local function bcLiteral(bc, blockSize)
	blockSize = blockSize or 4096
	local buf = { "table.concat({" }
	local n = #bc
	local i = 1
	while i <= n do
		local j = i + blockSize - 1
		if j > n then j = n end
		buf[#buf + 1] = '  "' .. escapeBytes(bc:sub(i, j)) .. '",'
		i = j + 1
	end
	buf[#buf + 1] = "})"
	return table.concat(buf, "\n")
end

local function encodeRaw(bc)
	local elems = {}
	local n = #bc
	local i = 1
	while i <= n do
		local cr = bc:find("\r", i, true)
		local seg = bc:sub(i, cr and (cr - 1) or n)
		while seg:sub(1, 1) == "\n" do
			elems[#elems + 1] = '"\\10"'
			seg = seg:sub(2)
		end
		if #seg > 0 then elems[#elems + 1] = longBracket(seg) end
		if not cr then break end
		if bc:sub(cr + 1, cr + 1) == "\n" then
			elems[#elems + 1] = '"\\13\\10"'
			i = cr + 2
		else
			elems[#elems + 1] = '"\\13"'
			i = cr + 1
		end
	end
	if #elems == 0 then return '""' end
	if #elems == 1 then return elems[1] end
	return "table.concat({" .. table.concat(elems, ",") .. "})"
end

local function payloadLiteral(bc)
	if CFG.vfsFullCompile then return encodeRaw(bc) end
	return bcLiteral(bc, CFG.blockSize)
end

local function payloadExpr(bc)
	if OPT.enc then
		return "__v4(" .. payloadLiteral(encStr(bc)) .. ")"
	end
	return payloadLiteral(bc)
end

local function humanSize(n)
	n = tonumber(n) or 0
	local function one(v, unit)
		local i = math.floor(v)
		local d = math.floor((v - i) * 10 + 0.5)
		if d >= 10 then i, d = i + 1, 0 end
		return string.format("%d.%d %s", i, d, unit)
	end
	if n >= 1048576 then return one(n / 1048576, "MB") end
	if n >= 1024 then return one(n / 1024, "KB") end
	return tostring(n) .. " B"
end

local function optList()
	local t = {}
	if OPT.str then t[#t + 1] = L("strings") end
	if OPT.num then t[#t + 1] = L("numbers") end
	if OPT.field then t[#t + 1] = L("field names") end
	if OPT.enc then t[#t + 1] = L("payload encryption") end
	if OPT.strip then t[#t + 1] = L("strip debug") end
	if #t == 0 then return L("none") end
	return table.concat(t, "+")
end

local function runBasic(srcPath)
	print(L("[Basic mode] Source file: ") .. srcPath)
	print(L("[Obfuscation options] ") .. optList())

	local src, err = readAll(srcPath)
	if not src then
		print(L("Failed to read the source file: ") .. err)
		gg.alert(L("Failed to read the source file") .. "\n" .. err, L("OK"))
		return false
	end

	local code, pool = obfuscate(src, OPT)
	if OPT.str or OPT.field then
		code = buildPreamble(pool) .. "\n" .. code
	end

	local bc, cerr = compileSource(code, "@" .. srcPath)
	if not bc and code ~= src then
		print(L("Obfuscated output failed to compile, falling back to the original source: ") .. tostring(cerr))
		bc, cerr = compileSource(src, "@" .. srcPath)
	end
	if not bc then
		print(L("Script syntax error: ") .. tostring(cerr))
		gg.alert(L("Script syntax error") .. "\n" .. tostring(cerr), L("OK"))
		return false
	end

	if OPT.strip then
		local s = stripChunk(bc)
		if s then bc = s else print(L("Warning: failed to strip debug info, this file keeps its debug section")) end
	end

	if OPT.enc then
		local wrapper = buildDec() .. "return load(__v4(" .. payloadLiteral(encStr(bc)) .. "),\"\")()\n"
		local w, werr = compileSource(wrapper, "@" .. srcPath)
		if not w then
			print(L("Payload encryption wrapping failed: ") .. tostring(werr))
			gg.alert(L("Payload encryption wrapping failed") .. "\n" .. tostring(werr), L("OK"))
			return false
		end
		bc = w
		if OPT.strip then
			local s = stripChunk(bc)
			if s then bc = s end
		end
	end

	local ok, berr = checkBytecode(bc, "@" .. srcPath)
	if not ok then
		print(L("Bytecode self-check failed: ") .. berr)
		gg.alert(L("Bytecode self-check failed") .. "\n" .. berr, L("OK"))
		return false
	end

	local outPath = srcPath .. CFG.basicSuffix

	local wok, werr = writeAll(outPath, bc)
	if not wok then
		print(L("Failed to write the output file: ") .. werr)
		gg.alert(L("Failed to write the output file") .. "\n" .. werr, L("OK"))
		return false
	end

	print(string.format(L("Compile finished -> %s  (%s -> %s)"), outPath, humanSize(#src), humanSize(#bc)))
	gg.toast(L("Compile finished: ") .. outPath:match("[^/]+$"))
	return true
end

local function parseVfs(src)
	local entries = {}
	local pos = 1
	local repaired = 0

	while true do
		local s, e, quote, path, opened = src:find("__vfs%[(['\"])%s*(.-)%s*%1%]%s*=%s*(%[=*%[)", pos)
		if not s then break end

		local level = opened:sub(2, -2)
		local closeTag = "]" .. level .. "]"

		local bodyStart = e + 1
		local ce = src:find("\n" .. closeTag, bodyStart, true)
		if not ce then
			return nil, string.format(L("Module %s is missing its closing marker %s"), tostring(path), closeTag)
		end

		local body = src:sub(bodyStart, ce - 1)
		body = body:gsub("^\r?\n", "", 1)
		if body:sub(-1) == "\r" then body = body:sub(1, -2) end

		if level == "=" then
			local fixed, cnt = body:gsub("]= %]=]", "]=]")
			if cnt > 0 then
				body = fixed
				repaired = repaired + cnt
			end
		end

		entries[#entries + 1] = {
			path      = path,
			src       = body,
			spanStart = e - #opened + 1,
			spanEnd   = ce + #closeTag,
		}
		pos = ce + 1
	end

	if #entries == 0 then
		return nil, L("No __vfs entry was parsed, this does not look like a bundle produced by bundle.py")
	end
	table.sort(entries, function(a, b) return a.spanStart < b.spanStart end)
	return entries, repaired
end

local function runVfs(srcPath)
	print(L("[VFS mode] Bundle file: ") .. srcPath)
	print(L("[Obfuscation options] ") .. optList())

	local src, err = readAll(srcPath)
	if not src then
		print(L("Failed to read the bundle file: ") .. err)
		gg.alert(L("Failed to read the bundle file") .. "\n" .. err, L("OK"))
		return false
	end

	local entries, extra = parseVfs(src)
	if not entries then
		print(L("Parsing failed: ") .. tostring(extra))
		gg.alert(L("Parsing failed") .. "\n" .. tostring(extra), L("OK"))
		return false
	end
	if extra and extra > 0 then
		print(string.format(L("Note: repaired %d ]=] escapes"), extra))
	end

	local totalSrc, totalBc = 0, 0
	local fails, warns = {}, {}
	local hasStart = false

	for i = 1, #entries do
		local en = entries[i]
		totalSrc = totalSrc + #en.src
		if en.path == "start.lua" then hasStart = true end
		en.marker = "__PZa" .. i .. "_"

		local code, pool = obfuscate(en.src, OPT)
		if OPT.str or OPT.field then
			code = buildPreamble(pool) .. "\n" .. code
		end

		local bc, cerr = compileSource(code, "vfs:" .. en.path)
		if not bc and code ~= en.src then
			bc, cerr = compileSource(en.src, "vfs:" .. en.path)
			if bc then warns[#warns + 1] = string.format(L("%s: obfuscation fallback"), en.path) end
		end

		if bc then
			if OPT.strip then
				local s = stripChunk(bc)
				if s then bc = s else warns[#warns + 1] = string.format(L("%s: failed to strip debug info"), en.path) end
			end
			local ok, berr = checkBytecode(bc, "vfs:" .. en.path)
			if not ok then
				fails[#fails + 1] = en.path .. " -> " .. berr
				bc = nil
			else
				en.expr = payloadExpr(bc)
				totalBc = totalBc + #bc
			end
		else
			fails[#fails + 1] = en.path .. " -> " .. tostring(cerr)
		end
	end

	if #fails > 0 then
		local msg = string.format(L("%d module(s) failed to compile:"), #fails) .. "\n" .. table.concat(fails, "\n")
		print(msg)
		gg.alert(msg, L("OK"))
		return false
	end

	if not hasStart then
		print(L("Warning: no start.lua inside the VFS, the original entry point cannot be resolved"))
	end

	local dir, name = srcPath:match("^(.*/)([^/]+)$")
	if not dir then dir, name = "", srcPath end
	local outPath = dir .. (name:gsub("%.lua$", "")) .. CFG.vfsSuffix .. CFG.suffixVfs

	local buf = {}
	local cur = 1
	for i = 1, #entries do
		local en = entries[i]
		buf[#buf + 1] = src:sub(cur, en.spanStart - 1)
		buf[#buf + 1] = en.marker
		cur = en.spanEnd + 1
	end
	buf[#buf + 1] = src:sub(cur)
	local markerText = table.concat(buf)

	local function fill(text)
		for i = 1, #entries do
			local en = entries[i]
			local expr = en.expr
			text = text:gsub(en.marker, function() return expr end)
		end
		return text
	end

	local dec = OPT.enc and buildDec() or ""
	local plainText = dec .. "\n" .. fill(markerText)

	local codeOut, poolOut = obfuscate(markerText, OPT)
	local obfText
	if OPT.str or OPT.field then
		obfText = dec .. "\n" .. buildPreamble(poolOut) .. "\n" .. fill(codeOut)
	else
		obfText = dec .. "\n" .. fill(codeOut)
	end

	local outer, oerr = load(obfText, "@" .. outPath)
	local form = L("obfuscated")
	if not outer then
		print(L("Outer obfuscated text failed to compile: ") .. tostring(oerr))
		print(L("Falling back to unobfuscated text"))
		outer = load(plainText, "@" .. outPath)
		form = L("obfuscated (outer shell fallback)")
	end
	if not outer then
		print(L("The outer shell failed to compile"))
		gg.alert(L("The outer shell failed to compile"), L("OK"))
		return false
	end

	local okDump, finalBc = pcall(string.dump, outer)
	if not okDump then
		print(L("Outer shell dump failed: ") .. tostring(finalBc))
		gg.alert(L("Outer shell dump failed") .. "\n" .. tostring(finalBc), L("OK"))
		return false
	end
	local out = finalBc

	if OPT.strip then
		local s = stripChunk(out)
		if s then out = s else warns[#warns + 1] = L("outer shell: failed to strip debug info") end
	end

	if CFG.syntaxCheck then
		local chk, chkErr = load(out, "@" .. outPath)
		if not chk then
			print(L("Final output self-check failed: ") .. tostring(chkErr))
			gg.alert(L("Final output self-check failed") .. "\n" .. tostring(chkErr), L("OK"))
			return false
		end
	end

	local wok, werr = writeAll(outPath, out)
	if not wok then
		print(L("Failed to write the output file: ") .. werr)
		gg.alert(L("Failed to write the output file") .. "\n" .. werr, L("OK"))
		return false
	end

	local alert_string_print_1 = string.format(L("Modules: %d   Form: %s   Obfuscation: %s"), #entries, form, optList())
	local alert_string_print_2 = string.format(L("Source %s  ->  module bytecode %s  ->  final output %s"), humanSize(totalSrc), humanSize(totalBc), humanSize(#out))
	if #warns > 0 then
		print(L("Notes:") .. "\n  " .. table.concat(warns, "\n  "))
	end
	gg.alert(L("Compile finished -> ") .. outPath .. string.format(L("VFS compile finished: %d module(s) (%s)"), #entries, optList()))
	gg.toast(string.format(L("VFS compile finished: %d module(s) (%s)"), #entries, optList()))
	return true
end

local function askTask()
	local PromptKeyVfsMode = L("VFS mode (checked = compile every module inside the bundle / unchecked = basic mode, compile a single script)")
	local PromptKeyStr = L("String constant obfuscation")
	local PromptKeyNum = L("Number constant obfuscation")
	local PromptKeyField = L("Field name obfuscation")
	local PromptKeyEnc = L("Payload encryption")
	local PromptKeyStrip = L("Strip debug info (experimental)")
	local PromptKeyFile = L("Select script file")

	local K = {
		PromptKeyVfsMode,
		PromptKeyStr,
		PromptKeyNum,
		PromptKeyField,
		PromptKeyEnc,
		PromptKeyStrip,
		PromptKeyFile,
	}
	local ok, r = pcall(gg.prompt,
		K,
		{ true, true, true, true, true, false, gg.EXT_STORAGE },
		{ "checkbox", "checkbox", "checkbox", "checkbox", "checkbox", "checkbox", "file" })

	if ok and r == nil then return nil end
	if ok and type(r) == "table" then
		local function pick(i)
			local v = r[K[i]]
			if v == nil then v = r[i] end
			return v
		end
		local function flag(v)
			return (v == true) or (v == "true") or (v == 1) or (v == "1")
		end
		return {
			vfs   = flag(pick(1)),
			str   = flag(pick(2)),
			num   = flag(pick(3)),
			field = flag(pick(4)),
			enc   = flag(pick(5)),
			strip = flag(pick(6)),
			path  = pick(7),
		}
	end

	local ModeBasic = L("Basic mode: compile a single script")
	local ModeVfs = L("VFS mode: compile every module inside the bundle")
	local mode = gg.choice({ ModeBasic, ModeVfs }, nil, L("Select the compile mode"))
	if not mode then return nil end
	local picks = gg.multiChoice({
		L("String constant obfuscation"),
		L("Number constant obfuscation"),
		L("Field name obfuscation"),
		L("Payload encryption"),
		L("Strip debug info (experimental)"),
	}, { 1, 2, 3, 4, 5 }, L("Select the obfuscation options")) or {}
	local set = {}
	for _, v in ipairs(picks) do set[v] = true end
	local FilePromptKey = L("Select script file")
	local r2 = gg.prompt({ FilePromptKey }, { gg.EXT_STORAGE }, { "file" })
	if not r2 then return nil end
	local p2 = r2[FilePromptKey]
	if p2 == nil then p2 = r2[1] end
	return {
		vfs   = (mode == ModeVfs),
		str   = set[1] == true,
		num   = set[2] == true,
		field = set[3] == true,
		enc   = set[4] == true,
		strip = set[5] == true,
		path  = p2,
	}
end

local function _compile_script_tool_plus_main()
    gg.setVisible(false)
	local task = askTask()
	if not task then return end

	local path = task.path
	if not path or path == "" then
		gg.toast(L("No file selected"))
		return _debugAreaTool()
	end

	OPT.str = task.str
	OPT.num = task.num
	OPT.field = task.field
	OPT.enc = task.enc
	OPT.strip = task.strip

	if task.vfs then
		runVfs(path)
	else
		runBasic(path)
	end
end
_compile_script_tool_plus_main()
end