-- Packed by bundle.py  •  2026-12-13 21:45:05
-- Do not edit — regenerate with:  python bundle.py

local __vfs = {}

__vfs['bundle_compile.lua'] = [=[
local FullLocaleText = gg.getLocale()

ActiveLanguageCode = string.match(FullLocaleText,"_(.+)$")

--ActiveLanguageCode = "us" --Pin a language: remove the leading comment to enable

LanguageResourceSet = {}

local LanguageFolderName = "tool/bundle_compile_configs/lang"

local EscapeSequenceMap = {
    ['"'] = '"',
    ["\\"] = "\\",
    ["/"] = "/",
    ["b"] = string.char(8),
    ["f"] = string.char(12),
    ["n"] = "\n",
    ["r"] = "\r",
    ["t"] = "\t"
}



local function encodeCodepointToUtf8(CodePointValue)
    if CodePointValue < 0x80 then
        return string.char(CodePointValue)
    elseif CodePointValue < 0x800 then
        return string.char(0xC0 + math.floor(CodePointValue / 0x40),
            0x80 + CodePointValue % 0x40)
    elseif CodePointValue < 0x10000 then
        return string.char(0xE0 + math.floor(CodePointValue / 0x1000),
            0x80 + math.floor(CodePointValue / 0x40) % 0x40,
            0x80 + CodePointValue % 0x40)
    else
        return string.char(0xF0 + math.floor(CodePointValue / 0x40000),
            0x80 + math.floor(CodePointValue / 0x1000) % 0x40,
            0x80 + math.floor(CodePointValue / 0x40) % 0x40,
            0x80 + CodePointValue % 0x40)
    end
end

local function skipInsignificantCharacters(JsonText, ScanPosition)
    local MovingPosition = ScanPosition
    while true do
        local CurrentCharacter = string.sub(JsonText, MovingPosition, MovingPosition)
        if CurrentCharacter == " " or CurrentCharacter == "\n"
            or CurrentCharacter == "\r" or CurrentCharacter == "\t" then
            MovingPosition = MovingPosition + 1
        else
            return MovingPosition
        end
    end
end

local function readQuotedText(JsonText, QuotePosition)
    local CollectedTextParts = {}
    local MovingPosition = QuotePosition + 1
    while true do
        local CurrentCharacter = string.sub(JsonText, MovingPosition, MovingPosition)
        if CurrentCharacter == "" then
            print(L("String missing closing quote"))
        end
        if CurrentCharacter == '"' then
            return table.concat(CollectedTextParts), MovingPosition + 1
        end
        if CurrentCharacter == "\\" then
            local EscapeCharacter = string.sub(JsonText, MovingPosition + 1, MovingPosition + 1)
            if EscapeCharacter == "u" then
                local LeadingHexDigits = string.sub(JsonText, MovingPosition + 2, MovingPosition + 5)
                local LeadingCodepoint = tonumber(LeadingHexDigits, 16)
                if LeadingCodepoint == nil then
                    print(L("Invalid escape encoding"))
                end
                local CombinedCodepoint = LeadingCodepoint
                local FollowingPosition = MovingPosition + 6
                if LeadingCodepoint >= 0xD800 and LeadingCodepoint <= 0xDBFF then
                    local TrailHexDigits = string.sub(JsonText, FollowingPosition + 2, FollowingPosition + 5)
                    local TrailCodepoint = tonumber(TrailHexDigits, 16)
                    local TrailPrefix = string.sub(JsonText, FollowingPosition, FollowingPosition + 1)
                    if TrailPrefix == "\\u" and TrailCodepoint ~= nil
                        and TrailCodepoint >= 0xDC00 and TrailCodepoint <= 0xDFFF then
                        CombinedCodepoint = 0x10000 + (LeadingCodepoint - 0xD800) * 0x400
                            + (TrailCodepoint - 0xDC00)
                        FollowingPosition = FollowingPosition + 6
                    end
                end
                CollectedTextParts[#CollectedTextParts + 1] = encodeCodepointToUtf8(CombinedCodepoint)
                MovingPosition = FollowingPosition
            else
                local MappedCharacter = EscapeSequenceMap[EscapeCharacter]
                if MappedCharacter == nil then
                    MappedCharacter = EscapeCharacter
                end
                CollectedTextParts[#CollectedTextParts + 1] = MappedCharacter
                MovingPosition = MovingPosition + 2
            end
        else
            CollectedTextParts[#CollectedTextParts + 1] = CurrentCharacter
            MovingPosition = MovingPosition + 1
        end
    end
end

local function readNumericValue(JsonText, StartPosition)
    local RemainingText = string.sub(JsonText, StartPosition)
    local NumericLiteralText = string.match(RemainingText, "^[-+]?%d+%.?%d*")
    if NumericLiteralText == nil then
        print(L("Unrecognized numerical content"))
    end
    local ExponentSuffix = string.match(string.sub(JsonText, StartPosition + #NumericLiteralText),
        "^[eE][-+]?%d+")
    if ExponentSuffix ~= nil then
        NumericLiteralText = NumericLiteralText .. ExponentSuffix
    end
    return tonumber(NumericLiteralText), StartPosition + #NumericLiteralText
end

local readAnyValue
local readTableBlock
local readArrayBlock

readTableBlock = function(JsonText, OpeningPosition)
    local ParsedTableValue = {}
    local MovingPosition = OpeningPosition + 1
    while true do
        MovingPosition = skipInsignificantCharacters(JsonText, MovingPosition)
        local CurrentCharacter = string.sub(JsonText, MovingPosition, MovingPosition)
        if CurrentCharacter == "" then
            print(L("Table structure is missing closing curly braces"))
        end
        if CurrentCharacter == "}" then
            return ParsedTableValue, MovingPosition + 1
        end
        local EntryKeyValue
        if CurrentCharacter == "[" then
            MovingPosition = skipInsignificantCharacters(JsonText, MovingPosition + 1)
            if string.sub(JsonText, MovingPosition, MovingPosition) == '"' then
                EntryKeyValue, MovingPosition = readQuotedText(JsonText, MovingPosition)
            else
                EntryKeyValue, MovingPosition = readNumericValue(JsonText, MovingPosition)
            end
            MovingPosition = skipInsignificantCharacters(JsonText, MovingPosition)
            if string.sub(JsonText, MovingPosition, MovingPosition) ~= "]" then
                print(L("The key name is missing a closing square bracket"))
            end
            MovingPosition = MovingPosition + 1
        elseif CurrentCharacter == '"' then
            EntryKeyValue, MovingPosition = readQuotedText(JsonText, MovingPosition)
        else
            local BareKeyText = string.match(string.sub(JsonText, MovingPosition), "^[%a_][%w_]*")
            if BareKeyText == nil then
                print(L("Key name format not recognized"))
            end
            EntryKeyValue = BareKeyText
            MovingPosition = MovingPosition + #BareKeyText
        end
        MovingPosition = skipInsignificantCharacters(JsonText, MovingPosition)
        local SeparatorCharacter = string.sub(JsonText, MovingPosition, MovingPosition)
        if SeparatorCharacter ~= "=" and SeparatorCharacter ~= ":" then
            print(L("Lack of separator symbol between key and value"))
        end
        MovingPosition = MovingPosition + 1
        local EntryValue
        EntryValue, MovingPosition = readAnyValue(JsonText, MovingPosition)
        if EntryKeyValue ~= nil then
            ParsedTableValue[EntryKeyValue] = EntryValue
        end
        MovingPosition = skipInsignificantCharacters(JsonText, MovingPosition)
        local FollowingCharacter = string.sub(JsonText, MovingPosition, MovingPosition)
        if FollowingCharacter == "," then
            MovingPosition = MovingPosition + 1
        elseif FollowingCharacter == "}" then
            return ParsedTableValue, MovingPosition + 1
        else
            print(L("Missing comma between entries"))
        end
    end
end

readArrayBlock = function(JsonText, OpeningPosition)
    local ParsedArrayValue = {}
    local MovingPosition = OpeningPosition + 1
    while true do
        MovingPosition = skipInsignificantCharacters(JsonText, MovingPosition)
        local CurrentCharacter = string.sub(JsonText, MovingPosition, MovingPosition)
        if CurrentCharacter == "" then
            print(L("The array structure is missing a closing square bracket"))
        end
        if CurrentCharacter == "]" then
            return ParsedArrayValue, MovingPosition + 1
        end
        local EntryValue
        EntryValue, MovingPosition = readAnyValue(JsonText, MovingPosition)
        ParsedArrayValue[#ParsedArrayValue + 1] = EntryValue
        MovingPosition = skipInsignificantCharacters(JsonText, MovingPosition)
        local FollowingCharacter = string.sub(JsonText, MovingPosition, MovingPosition)
        if FollowingCharacter == "," then
            MovingPosition = MovingPosition + 1
        elseif FollowingCharacter == "]" then
            return ParsedArrayValue, MovingPosition + 1
        else
            print(L("Missing comma between array entries"))
        end
    end
end

readAnyValue = function(JsonText, StartPosition)
    local ValueStartPosition = skipInsignificantCharacters(JsonText, StartPosition)
    local LeadingCharacter = string.sub(JsonText, ValueStartPosition, ValueStartPosition)
    if LeadingCharacter == "" then
        print(L("Missing content after the value"))
    elseif LeadingCharacter == "{" then
        return readTableBlock(JsonText, ValueStartPosition)
    elseif LeadingCharacter == "[" then
        return readArrayBlock(JsonText, ValueStartPosition)
    elseif LeadingCharacter == '"' then
        return readQuotedText(JsonText, ValueStartPosition)
    elseif string.sub(JsonText, ValueStartPosition, ValueStartPosition + 3) == "true" then
        return true, ValueStartPosition + 4
    elseif string.sub(JsonText, ValueStartPosition, ValueStartPosition + 4) == "false" then
        return false, ValueStartPosition + 5
    elseif string.sub(JsonText, ValueStartPosition, ValueStartPosition + 3) == "null" then
        return nil, ValueStartPosition + 4
    else
        return readNumericValue(JsonText, ValueStartPosition)
    end
end

local function parseLanguageTableFromText(FileContent)
    local WorkingContent = FileContent
    if string.sub(WorkingContent, 1, 3) == "\239\187\191" then
        WorkingContent = string.sub(WorkingContent, 4)
    end
    local TrimmedContent = string.match(WorkingContent, "^%s*(.-)%s*$")
    if TrimmedContent == "" then
        return nil
    end
    if string.sub(TrimmedContent, 1, 1) ~= "{" then
        return nil
    end
    local ParsedOutcome = nil
    local ParseSuccess = pcall(function()
        ParsedOutcome = readTableBlock(TrimmedContent, 1)
    end)
    if ParseSuccess == false or type(ParsedOutcome) ~= "table" then
        return nil
    end
    return ParsedOutcome
end

local function resolveCurrentScriptDirectory()
    local ScriptFilePath = nil
    if type(gg) == "table" and type(gg.getFile) == "function" then
        local FileCallSuccess, FileCallResult = pcall(gg.getFile)
        if FileCallSuccess then
            ScriptFilePath = FileCallResult
        end
    end
    if ScriptFilePath == nil and type(arg) == "table" then
        ScriptFilePath = arg[0]
    end
    if type(ScriptFilePath) ~= "string" or ScriptFilePath == "" then
        return "./"
    end
    local DirectoryPart = string.match(ScriptFilePath, "^(.+)/[^/]*$")
    if DirectoryPart == nil or DirectoryPart == "" then
        return "./"
    end
    return DirectoryPart .. "/"
end

local LanguageFolderPath = resolveCurrentScriptDirectory() .. LanguageFolderName .. "/"

local function appendUniqueFileName(CollectedNames, NameRegistry, CandidateFileName)
    if CandidateFileName == nil or CandidateFileName == "" then
        return
    end
    if NameRegistry[CandidateFileName] == true then
        return
    end
    NameRegistry[CandidateFileName] = true
    CollectedNames[#CollectedNames + 1] = CandidateFileName
end

local function probeLanguageFilesByPattern(FolderPath, CollectedNames, NameRegistry,
    LetterLowerBound, LetterUpperBound)
    for FirstLetterCode = LetterLowerBound, LetterUpperBound do
        local FirstLetterText = string.char(FirstLetterCode)
        for SecondLetterCode = LetterLowerBound, LetterUpperBound do
            local SecondLetterText = string.char(SecondLetterCode)
            local ProbeFileName = FirstLetterText .. SecondLetterText .. ".json"
            local ProbeHandle = io.open(FolderPath .. ProbeFileName, "r")
            if ProbeHandle ~= nil then
                pcall(function()
                    ProbeHandle:close()
                end)
                appendUniqueFileName(CollectedNames, NameRegistry, ProbeFileName)
            end
        end
    end
end

local function collectLanguageFileNames(FolderPath)
    local CollectedNames = {}
    local NameRegistry = {}
    local DirectoryListingProcess = nil
    local ListingCallSuccess = pcall(function()
        DirectoryListingProcess = io.popen('ls -1 "' .. FolderPath .. '" 2>/dev/null')
    end)
    if ListingCallSuccess and DirectoryListingProcess ~= nil then
        pcall(function()
            for ListedLine in DirectoryListingProcess:lines() do
                local CleanedLine = string.match(ListedLine, "^%s*(.-)%s*$")
                appendUniqueFileName(CollectedNames, NameRegistry, CleanedLine)
            end
        end)
        pcall(function()
            DirectoryListingProcess:close()
        end)
    end
    if #CollectedNames == 0 then
        probeLanguageFilesByPattern(FolderPath, CollectedNames, NameRegistry, 97, 122)
    end
    if #CollectedNames == 0 then
        probeLanguageFilesByPattern(FolderPath, CollectedNames, NameRegistry, 65, 90)
    end
    return CollectedNames
end

local function extractValidatedLanguageCode(CandidateFileName)
    if type(CandidateFileName) ~= "string" then
        return nil
    end
    if #CandidateFileName ~= 7 then
        return nil
    end
    if string.sub(CandidateFileName, -5) ~= ".json" then
        return nil
    end
    local LanguageCodePart = string.sub(CandidateFileName, 1, 2)
    if LanguageCodePart == "" then
        return nil
    end
    return LanguageCodePart
end

local function readLanguageFileContent(TargetFilePath)
    local TargetFileHandle = io.open(TargetFilePath, "r")
    if TargetFileHandle == nil then
        return nil
    end
    local FileContentText = nil
    local ReadCallSuccess = pcall(function()
        FileContentText = TargetFileHandle:read("*a")
    end)
    pcall(function()
        TargetFileHandle:close()
    end)
    if ReadCallSuccess == false or type(FileContentText) ~= "string" then
        return nil
    end
    return FileContentText
end

local function loadSingleLanguageFile(FolderPath, CandidateFileName)
    local ValidatedLanguageCode = extractValidatedLanguageCode(CandidateFileName)
    if ValidatedLanguageCode == nil then
        return false
    end
    local FileContentText = readLanguageFileContent(FolderPath .. CandidateFileName)
    if FileContentText == nil then
        return false
    end
    local ParsedTableValue = parseLanguageTableFromText(FileContentText)
    if ParsedTableValue == nil then
        return false
    end
    LanguageResourceSet[ValidatedLanguageCode] = ParsedTableValue
    return true
end

local function loadAllLanguageFiles()
    LanguageResourceSet = {}
    local CollectedFileNameList = collectLanguageFileNames(LanguageFolderPath)
    for FileIndex = 1, #CollectedFileNameList do
        loadSingleLanguageFile(LanguageFolderPath, CollectedFileNameList[FileIndex])
    end
end

function L(TranslationKey)
    local TargetLanguageCode = ActiveLanguageCode
    local MatchedTranslationTable = LanguageResourceSet[TargetLanguageCode]
    if type(MatchedTranslationTable) ~= "table" then
        loadSingleLanguageFile(LanguageFolderPath, tostring(TargetLanguageCode) .. ".json")
        MatchedTranslationTable = LanguageResourceSet[TargetLanguageCode]
    end
    local ResolvedTranslationText = TranslationKey
    if type(MatchedTranslationTable) == "table" then
        for CurrentTranslationKey, CurrentTranslationValue in pairs(MatchedTranslationTable) do
            if CurrentTranslationKey == TranslationKey then
                ResolvedTranslationText = CurrentTranslationValue
            end
        end
    end
    return ResolvedTranslationText
end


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

local function readAll(path)
	local fd, err = io.open(path, "rb")
	if not fd then return nil, tostring(err) end
	local data = fd:read("*a")
	fd:close()
	if not data then return nil, L("Read returned empty") end
	return data
end

local function writeAll(path, data)
	local fd, err = io.open(path, "wb")
	if not fd then return nil, tostring(err) end
	local ok, werr = pcall(function() fd:write(data) end)
	fd:close()
	if not ok then return nil, tostring(werr) end
	return true
end

local function compileSource(src, chunkname)
	local f, err = load(src, chunkname)
	if not f then return nil, tostring(err) end
	local ok, bc = pcall(string.dump, f)
	if not ok then return nil, tostring(bc) end
	return bc
end

local function checkBytecode(bc, chunkname)
	local f, err = load(bc, chunkname)
	if not f then return nil, tostring(err) end
	return true
end

local function evalExpr(txt)
	local f = load("return " .. txt)
	if not f then return nil end
	local ok, v = pcall(f)
	if not ok then return nil end
	return v
end

local function escByte(s)
	local out = {}
	for i = 1, #s do
		out[i] = ESC_ONE[s:byte(i)]
	end
	return table.concat(out)
end

local function escapeBytes(s)
	return (s:gsub("[\0-\255]", function(c)
		return BYTE_ESC[c:byte()]
	end))
end

local function encStr(v)
	local n = #v
	local k = n
	local o = {}
	for i = 1, n do
		k = (k * 33 + n + i) % 251
		o[i] = string.char((v:byte(i) + k) % 256)
	end
	return table.concat(o)
end

local function decStr(t)
	local n = #t
	local k = n
	local o = {}
	for i = 1, n do
		k = (k * 33 + n + i) % 251
		o[i] = string.char((t:byte(i) - k) % 256)
	end
	return table.concat(o)
end

local function skipWsAt(src, p, n)
	while p <= n do
		local b = src:byte(p)
		if b == 32 or b == 9 or b == 13 or b == 10 then p = p + 1 else break end
	end
	return p
end

local function scanLong(src, i, n)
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

local function scanShort(src, i, n)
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

local function scanNumber(src, i, n)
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

local function numExpr(lit)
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

local function funcHead(src, j, n, out, add, opt)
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

local function obfuscate(src, opt)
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
		if P > total then error("eof") end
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
		if sz > total then error("badstr") end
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
		if ncode * insSz > total then error("badcode") end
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
				error("badk")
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
			local fixed, cnt = body:gsub("]= %]= ]=]", "]= ]=]")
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
		print(string.format(L("Note: repaired %d ]= ]=] escapes"), extra))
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
	local PromptKeyFile = L("Select script file (terminate the script to exit)")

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

local function main()
    CUR_MENU = "main"
    gg.setVisible(false)
	local task = askTask()
	if not task then return end

	local path = task.path
	if not path or path == "" then
		gg.toast(L("No file selected"))
		return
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


loadAllLanguageFiles()
main()
local TagVariablesInTheBackgroundOfTheLoopMenu = 0
local MenuRecordTable = {}
while true do
	if gg.isVisible(true) then
		TagVariablesInTheBackgroundOfTheLoopMenu = 1
		gg.setVisible(false)
	end
	if TagVariablesInTheBackgroundOfTheLoopMenu == 1 then
		local funcName = CUR_MENU
		local funcToCall = _G[funcName]
		if funcToCall and type(funcToCall) == "function" then
			funcToCall()
		else
			main()
		end
		TagVariablesInTheBackgroundOfTheLoopMenu = -1
	end
end

]=]

__vfs['core/Initialize_allocation.lua'] = [=[
qingzhuo = {}
loadMods = {
    _hasRunSetup = false,
    loadedVfsSet = {}
}

TagVariablesInTheBackgroundOfTheLoopMenu = 0
MenuRecordTable = {}


module_name_list_qingzhuo = {
	"getAllStringsDeep",
	"base64Encode-base64Decode",
	"strToHex-hexToStr",
	"searchNumberModify",
	"createFolder",
	"baseAddressModification",
	"findFunction",
	"executeFunction",
	"tableToString",
	"get_info_getDump",
	"characterToFlagConversion",
	"encryptWriteReadFunctionEncapsulationGroup",
	"requireClass",
	"stringToAob",
	"readBulk",
	"isValidPtr"
}

module_name_list_get = {}

cd = {
    fake_skin_offset = 0x173F9C0,
}




loadModule("core/info/info.lua")
loadModule("core/info/get_info.lua")
loadModule("src/configs/link/main_link.lua")
loadModule("core/module/tool/master_control.lua")
loadModule("core/gui/master_control.lua")
loadModule("src/languageS.lua")
loadModule("src/getGameData/getGameStatus.lua")
loadModule("src/main/main.lua")

setupLanguageSystem()
openLanguageSelectDialog()
readApplicationGlobalConfiguration()

qingzhuo.createFolder(info.path.grassroots_path)
qingzhuo.createFolder(info.path.configs)
qingzhuo.createFolder(info.path.data)
qingzhuo.createFolder(info.path.user)
qingzhuo.createFolder(info.path.offset)
qingzhuo.createFolder(info.path.mods)

getGameStatus = getGameStatus() or nil


]=]

__vfs['core/gui/gui_alert.lua'] = [=[
local original_alert = gg.alert
function gg.alert(text, b1, b2, b3)
    return original_alert(info.gui.decorative_symbol .. "\t" .. tostring(text) .. "\t" .. info.gui.decorative_symbol, b1, b2, b3)
end

]=]

__vfs['core/gui/gui_choice.lua'] = [=[
local original_choice = gg.choice
function gg.choice(options, selected, header)
    local tt = {}
    for i, v in ipairs(options) do
        tt[i] = info.gui.decorative_symbol .. "\t\t" .. v .. "\t\t" .. info.gui.decorative_symbol
    end
    return original_choice(tt, selected, header)
end

]=]

__vfs['core/gui/gui_multiChoice.lua'] = [=[
local original_multiChoice = gg.multiChoice
function gg.multiChoice(options, selected, header)
    local tt = {}
    for i, v in ipairs(options) do
        tt[i] = info.gui.decorative_symbol .. "\t\t" .. v .. "\t\t" .. info.gui.decorative_symbol
    end
    return original_multiChoice(tt, selected, header)
end

]=]

__vfs['core/gui/gui_print.lua'] = [=[
local original_print = print
local markerHash = "8047e5a754b1dafc184ad2c48a8c1f64fa7521984e20bed9fc78fb0bb4fe437b"

function print(...)
    local args = {...}
    local out = {}
    local skipWrap = false

    for _,v in ipairs(args) do
        local s = tostring(v)
        if string.find(s, markerHash, 1, true) then
            skipWrap = true
            s = string.gsub(s, markerHash, "")
        end
        table.insert(out, s)
    end

    local str = table.concat(out,"\t")

    if not skipWrap then
        str = info.gui.decorative_symbol .. "\t" .. str .. "\t" .. info.gui.decorative_symbol
    end
    original_print(str)
end

]=]

__vfs['core/gui/gui_prompt.lua'] = [=[
local original_prompt = gg.prompt
function gg.prompt(options, defaults, types)
    local tt = {}
    for i, v in ipairs(options) do
        tt[i] = info.gui.decorative_symbol .. "\t\t" .. v .. "\t\t" .. info.gui.decorative_symbol
    end
    return original_prompt(tt, defaults, types)
end

]=]

__vfs['core/gui/gui_toast.lua'] = [=[
local original_toast = gg.toast
function gg.toast(text, fast)
    return original_toast(info.gui.decorative_symbol .. "\t" .. tostring(text) .. "\t" .. info.gui.decorative_symbol, fast)
end

]=]

__vfs['core/gui/loadGuiSwitchConfig.lua'] = [=[
function loadGuiSwitchConfig()
    local cfgTarget = info.path.configs .. "gui_switch.lua"
    local fileHandle = io.open(cfgTarget, "r")
    if fileHandle then
        fileHandle:close()
        dofile(cfgTarget)
        return
    end
    ENABLE_GUI_TOAST = true
    ENABLE_GUI_ALERT = true
    ENABLE_GUI_CHOICE = true
    ENABLE_GUI_MULTICHOICE = true
    ENABLE_GUI_PROMPT = true
    ENABLE_GUI_PRINT = true
end

]=]

__vfs['core/gui/master_control.lua'] = [=[
loadModule("core/gui/loadGuiSwitchConfig.lua")
loadModule("core/gui/readApplicationGlobalConfiguration.lua")
loadGuiSwitchConfig()

if ENABLE_GUI_TOAST == true then
    loadModule("core/gui/gui_toast.lua")
end

if ENABLE_GUI_ALERT == true then
    loadModule("core/gui/gui_alert.lua")
end

if ENABLE_GUI_CHOICE == true then
    loadModule("core/gui/gui_choice.lua")
end

if ENABLE_GUI_MULTICHOICE == true then
    loadModule("core/gui/gui_multichoice.lua")
end

if ENABLE_GUI_PROMPT == true then
    loadModule("core/gui/gui_prompt.lua")
end

if ENABLE_GUI_PRINT == true then
    loadModule("core/gui/gui_print.lua")
end

]=]

__vfs['core/gui/readApplicationGlobalConfiguration.lua'] = [=[
function readApplicationGlobalConfiguration()
    local targetSymbolSavePath = info.path.configs.."decorative_symbol.cfg"
    local fileHandle = io.open(targetSymbolSavePath,"r")
    if fileHandle then
        local loadedSymbolContent = fileHandle:read("*a")
        fileHandle:close()
        info.gui.decorative_symbol = loadedSymbolContent
    else
        info.gui.decorative_symbol = info.gui.decorative_symbol
    end
end
]=]

__vfs['core/info/get_info.lua'] = [=[
get_info = {
    processBasic = {
        pid = 0,
        processName = "unknown",
        packageName = "unknown",
        uid = 0
    },
    memoryStatus = {
        memResident = 0,
        memVirtual = 0
    }
}

]=]

__vfs['core/info/info.lua'] = [=[
info = {
   project = {
       name = "Rebirth:Macro-HCR2",
       version = "1.3",
       author = "Qzt",
       abbreviated_name = "re:macro",
       internal_version = "c34a046db5a65664bb6cb27436dea64bd537122ealpha_1.3",
       internal_version_num = "13a"
   },
   game = {
       name = "Hill Climb Racing 2",
       package = "com.fingersoft.hcr2",
       lib = "libcocos2dcpp.so",
       target_version = "1.77.0",
       memory_region = (gg.REGION_C_DATA | gg.REGION_C_BSS | gg.REGION_CODE_APP),
       arch = "arm64-v8a"
   },
   gui = {
       decorative_symbol = "⚡",
       language = "en_us"
   },
   path = {
       grassroots_path = "/sdcard/re_macro/",
       offset = "/sdcard/re_macro/offset/",
       data = "/sdcard/re_macro/data/",
       user = "/sdcard/re_macro/user/",
       configs = "/sdcard/re_macro/configs/",
       mods = "/sdcard/re_macro/mods/"
   }
}
--qingzhuo.getAllStringsDeep(info)

]=]

__vfs['core/module/tool/master_control.lua'] = [=[
base_dir_qingzhuo = "core/module/tool/tools/qingzhuo/"
base_dir_get = "core/module/tool/tools/get/"
for _, base_name_qingzhuo in ipairs(module_name_list_qingzhuo) do
	pcall(loadModule, base_dir_qingzhuo .. base_name_qingzhuo .. ".lua")
end

--[[for _, base_name_get in ipairs(module_name_list_get) do
	pcall(loadModule, base_dir_get .. base_name_get .. ".lua")
end
]]
]=]

__vfs['core/module/tool/boot/load_mod.lua'] = [=[
--Abandoned
]=]

__vfs['core/module/tool/tools/qingzhuo/base64Encode-base64Decode.lua'] = [=[
function qingzhuo.base64Encode(str)
    local CHARS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local ENC = {}
    for i = 1, #CHARS do
        ENC[CHARS:byte(i)] = i - 1
    end
    if type(str) ~= "string" then
        print(L("Error: Encode failed, input must be string type."))
        return nil
    end
    local len = #str
    local out = {}
    local i = 1
    while i <= len do
        local n = math.min(3, len - i + 1)
        local b1 = str:byte(i) or 0
        local b2 = str:byte(i + 1) or 0
        local b3 = str:byte(i + 2) or 0

        local e1 = b1 >> 2
        local e2 = ((b1 & 0x03) << 4) | (b2 >> 4)
        local e3 = ((b2 & 0x0F) << 2) | (b3 >> 6)
        local e4 = b3 & 0x3F

        out[#out + 1] = CHARS:sub(e1 + 1, e1 + 1)
        out[#out + 1] = CHARS:sub(e2 + 1, e2 + 1)
        out[#out + 1] = (n >= 2) and CHARS:sub(e3 + 1, e3 + 1) or "="
        out[#out + 1] = (n >= 3) and CHARS:sub(e4 + 1, e4 + 1) or "="

        i = i + 3
    end
    return table.concat(out)
end

function qingzhuo.base64Decode(b64)
    local CHARS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local ENC = {}
    for i = 1, #CHARS do
        ENC[CHARS:byte(i)] = i - 1
    end
    if type(b64) ~= "string" then
        print(L("Error: Decode failed, input must be string type."))
        return nil
    end

    b64 = b64:gsub("%s+", "")

    local data = b64:gsub("=+$", "")
    if #data % 4 == 1 then
        print(L("Error: Decode failed, invalid base64 length."))
        return nil
    end

    local out = {}
    local acc = 0
    local bits = 0
    for i = 1, #data do
        local c = data:byte(i)
        local v = ENC[c]
        if not v then
            print(L("Error: Decode failed, invalid base64 character."))
            return nil
        end
        acc = (acc << 6) | v
        bits = bits + 6
        if bits >= 8 then
            bits = bits - 8
            out[#out + 1] = string.char((acc >> bits) & 0xFF)
        end
    end
    return table.concat(out)
end

]=]

__vfs['core/module/tool/tools/qingzhuo/baseAddressModification.lua'] = [=[
function qingzhuo.baseAddressModification(libraryName, isUseStart, rangeIndex, offset, valueType, setValue, enableFreeze)
    local rangeList = gg.getRangesList(libraryName)
    local targetRange = rangeList[rangeIndex]
    local baseAddr
    if isUseStart then
        baseAddr = targetRange.start
    else
        baseAddr = targetRange["end"]
    end
    local targetAddress = baseAddr + offset
    local writeItem = {
        address = targetAddress,
        flags = valueType,
        value = setValue
    }
    if enableFreeze then
        writeItem.freeze = true
        writeItem.freezeType = gg.FREEZE_NORMAL
    end
    gg.setValues({writeItem})
end

]=]

__vfs['core/module/tool/tools/qingzhuo/characterToFlagConversion.lua'] = [=[
function qingzhuo.characterToFlagConversion(inputStr)
    local offsetVal = 127397
    local codePointList = {}
    for i = 1, #inputStr do
        local byteCode = string.byte(inputStr, i)
        local targetCode
        if byteCode >= 65 and byteCode <= 90 then
            targetCode = byteCode + offsetVal
        elseif byteCode >= 97 and byteCode <= 122 then
            targetCode = (byteCode - 32) + offsetVal
        end
        if targetCode ~= nil then
            table.insert(codePointList, utf8.char(targetCode))
        end
    end
    local resultStr = table.concat(codePointList)
    return resultStr
end

]=]

__vfs['core/module/tool/tools/qingzhuo/createFolder.lua'] = [=[
function qingzhuo.createFolder(s)-- 创建文件夹
	local s = s
	if s:sub(#s) ~= "/" then
		s = s .. "/"
	end
	s = s .. ".tmp"
	gg.saveList(s)
	os.remove(s)
end
]=]

__vfs['core/module/tool/tools/qingzhuo/encryptWriteReadFunctionEncapsulationGroup.lua'] = [=[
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

]=]

__vfs['core/module/tool/tools/qingzhuo/executeFunction.lua'] = [=[
qingzhuo.findFunction = qingzhuo.findFunction or loadModule("core/module/tool/qingzhuo/findFunction.lua")

function qingzhuo.executeFunction(funcName, params)
	local func = qingzhuo.findFunction(funcName)
	if type(func) == "function" then
		if params and #params > 0 then
			return func(table.unpack(params))
		else
			return func()
		end
	end
	return false
end

return qingzhuo.executeFunction

]=]

__vfs['core/module/tool/tools/qingzhuo/findFunction.lua'] = [=[
function qingzhuo.findFunction(funcName)
	local target = _G
	local parts = {}
	for part in funcName:gmatch("[^.]+") do
		parts[#parts + 1] = part
	end
	for i = 1, #parts - 1 do
		if target and target[parts[i]] then
			target = target[parts[i]]
		else
			return nil
		end
	end
	return target and target[parts[#parts]]
end

return qingzhuo.findFunction
]=]

__vfs['core/module/tool/tools/qingzhuo/getAllStringsDeep.lua'] = [=[
qingzhuo.getAllStringsDeep = function(t, visited, outArr, _isSubCall)
    if type(t) ~= "table" then
        return outArr or ""
    end
    visited = visited or {}
    outArr = outArr or {}
    if visited[t] then
        return table.concat(outArr,"\n")
    end
    visited[t] = true
    for k, v in pairs(t) do
        local vt = type(v)
        if vt == "table" then
            qingzhuo.getAllStringsDeep(v, visited, outArr, true)
        elseif vt == "string" then
            table.insert(outArr, k.." : "..v)
        end
    end
    local resultStr = table.concat(outArr,"\n")
    if not _isSubCall then
       -- print(resultStr)
    end
    return resultStr
end

]=]

__vfs['core/module/tool/tools/qingzhuo/get_info_getDump.lua'] = [=[
loadModule("core/info/get_info.lua")
function get_info:getDump()
    local targetInfo = gg.getTargetInfo()
    if targetInfo then
        self.processBasic.pid = targetInfo.pid or 0
        self.processBasic.processName = targetInfo.processName or "unknown"
        self.processBasic.packageName = targetInfo.packageName or "unknown"
        self.processBasic.uid = targetInfo.uid or 0
        self.memoryStatus.memResident = targetInfo.rss or 0
        self.memoryStatus.memVirtual = targetInfo.vss or 0
    else
        self.processBasic.pid = 0
        self.processBasic.processName = "unknown"
        self.processBasic.packageName = "unknown"
        self.processBasic.uid = 0
        self.memoryStatus.memResident = 0
        self.memoryStatus.memVirtual = 0
    end
    return qingzhuo.tableToString(self)
end

]=]

__vfs['core/module/tool/tools/qingzhuo/isValidPtr.lua'] = [=[
local PTR_MIN = 0x10000
local PTR_MAX = 0x7FFFFFFFFFFF

function qingzhuo.isValidPtr(v)
	return type(v) == "number" and v > PTR_MIN and v < PTR_MAX
end

return qingzhuo.isValidPtr

]=]

__vfs['core/module/tool/tools/qingzhuo/readBulk.lua'] = [=[
function qingzhuo.readBulk(addressTable, batchSize)
	if type(addressTable) ~= "table" then
		return {}
	end
	batchSize = tonumber(batchSize) or 512
	batchSize = math.floor(batchSize)
	if batchSize < 1 then
		batchSize = 512
	elseif batchSize > 512 then
		batchSize = 512
	end

	local results = {}
	local total = #addressTable

	local function readBatch(startIndex, endIndex)

		local headRequests = {}
		local headCount = 0
		for i = startIndex, endIndex do
			local addr = addressTable[i]
			if type(addr) == "number" and addr ~= 0 then
				headCount = headCount + 1
				local n = (headCount - 1) * 4
				headRequests[n + 1] = { address = addr,         flags = 1  }
				headRequests[n + 2] = { address = addr + 0x8,   flags = 4  }
				headRequests[n + 3] = { address = addr + 0xC,   flags = 4  }
				headRequests[n + 4] = { address = addr + 0x10,  flags = 32 }
			end
		end
		if headCount == 0 then return end

		local heads = gg.getValues(headRequests)
		headRequests = nil

		local byteRequests = {}
		local bytePlan = {}
		local requestIndex = 1

		for i = startIndex, endIndex do
			local addr = addressTable[i]
			if type(addr) == "number" and addr ~= 0 then
				local b0   = heads[requestIndex]
				local szLo = heads[requestIndex + 1]
				local szHi = heads[requestIndex + 2]
				local ptr  = heads[requestIndex + 3]
				requestIndex = requestIndex + 4

				local firstByte = b0 and b0.value or 0
				if firstByte < 0 then

					firstByte = firstByte + 256
				end

				local byteCount = 0
				local targetAddress = 0

				if (firstByte & 1) == 0 then

					byteCount = firstByte >> 1
					targetAddress = addr + 1
				else

					local lo = szLo and szLo.value or 0
					local hi = szHi and szHi.value or 0
					if lo < 0 then lo = lo + 0x100000000 end
					if hi < 0 then hi = hi + 0x100000000 end
					byteCount = lo + hi * 0x100000000
					targetAddress = ptr and ptr.value or 0
				end

				if byteCount > 0 and byteCount <= 4096 and targetAddress ~= 0 then
					bytePlan[#bytePlan + 1] = {
						index = i,
						byteCount = byteCount,
						start = #byteRequests + 1,
					}
					for j = 0, byteCount - 1 do
						byteRequests[#byteRequests + 1] = {
							address = targetAddress + j,
							flags = 1
						}
					end
				end
			end
		end
		heads = nil
		if #byteRequests == 0 then return end

		local allBytes = gg.getValues(byteRequests)
		byteRequests = nil

		for _, plan in ipairs(bytePlan) do
			local byteCount = plan.byteCount
			local validChars = {}
			local charCount = 0
			for j = 0, byteCount - 1 do
				local v = allBytes[plan.start + j]
				if not v then break end
				local char = v.value & 0xFF
				if char == 0 then break end
				charCount = charCount + 1
				validChars[charCount] = Stack.BYTE2CHAR.byId[char] or "?"
			end
			if charCount > 0 then
				results[#results + 1] = {
					str = table.concat(validChars),
					address = addressTable[plan.index],
					byteCount = byteCount
				}
			end
		end
		allBytes = nil
		bytePlan = nil
	end

	for startIndex = 1, total, batchSize do
		local endIndex = math.min(startIndex + batchSize - 1, total)
		readBatch(startIndex, endIndex)
	end
	return results
end

return qingzhuo.readBulk

]=]

__vfs['core/module/tool/tools/qingzhuo/requireClass.lua'] = [=[
function qingzhuo.requireClass(classes_parameter)
	if type(classes_parameter) ~= "string" or classes_parameter == "" then
		return nil
	end
	local cached = basicdata.classes[classes_parameter]
	if cached and cached ~= false then
		return cached
	end
	local ok, m = pcall(loadModule, "basicdata/classes/" .. classes_parameter .. ".lua")
	if not ok or type(m) ~= "table" then
		print(L("requireClass error!"))
		return nil
	end
	basicdata.classes[classes_parameter] = m
	return m
end

return qingzhuo.requireClass

]=]

__vfs['core/module/tool/tools/qingzhuo/searchNumberModify.lua'] = [=[
--[[
qingzhuo.searchNumberModify(clearSearchList, clearSavedList, memRange, searchValue, searchType, refineValue, refineType, takeCountArg, setNewValue, setNewType)
参数说明：
clearSearchList: boolean
    true = 清空GG搜索结果列表(gg.clearResults())
    false = 不清空搜索结果列表
clearSavedList: boolean
    true = 清空GG保存列表(gg.clearList())
    false = 不清空保存列表
memRange: number
    设置搜索的内存范围，例如 gg.REGION_C_HEAP | gg.REGION_C_ALLOC
searchValue: string|number
    gg.searchNumber 使用的搜索目标数值
searchType: number
    gg.searchNumber 使用的数据类型，如 gg.TYPE_DWORD、gg.TYPE_FLOAT
refineValue: nil|string|number
    改善数值；传入nil代表不执行gg.refineNumber改善操作；有值则执行改善
refineType: number
    gg.refineNumber 使用的数据类型，仅refineValue不为nil时生效
takeCountArg: boolean|number
    若为true：获取当前全部搜索结果数量(gg.getResultCount())作为读取条数
    若为false：固定读取100000条结果
    若为数字：直接使用该数字作为读取结果条数
setNewValue: string|number
    gg.editAll 要批量修改成的目标数值
setNewType: number
    gg.editAll 批量修改使用的数据类型，如 gg.TYPE_DWORD、gg.TYPE_FLOAT

逻辑流程：
1. 根据布尔参数决定是否清空搜索列表、保存列表
2. 设置内存范围，执行 gg.searchNumber 搜索
3. refineValue不为nil时执行 gg.refineNumber 数值改善
4. 解析 takeCountArg 得到读取结果条数，调用 gg.getResults 获取结果
5. 搜索结果不为空时，执行 gg.editAll 批量修改全部结果
]]
function qingzhuo.searchNumberModify(clearSearchList, clearSavedList, memRange, searchValue, searchType, refineValue, refineType, takeCountArg, setNewValue, setNewType)
    if clearSearchList then
        gg.clearResults()
    end
    if clearSavedList then
        gg.clearList()
    end
    gg.setRanges(memRange)
    gg.searchNumber(searchValue, searchType)

    if refineValue ~= nil then
        gg.refineNumber(refineValue, refineType)
    end

    local takeCount
    if type(takeCountArg) == "boolean" then
        if takeCountArg then
            takeCount = gg.getResultCount()
        else
            takeCount = 100000
        end
    else
        takeCount = takeCountArg
    end

    local res = gg.getResults(takeCount)
    if res and #res > 0 then
        gg.editAll(setNewValue, setNewType)
    end
end

]=]

__vfs['core/module/tool/tools/qingzhuo/stringToAob.lua'] = [=[
function qingzhuo.stringToAob(str, withLength)
	if type(str) ~= "string" then
		return nil
	end
	local len = #str
	local parts = { "h" }
	local cursor = 2

	local lengthHex
	if withLength then
		lengthHex = ("%02X"):format(len * 2)
		parts[cursor] = lengthHex
		cursor = cursor + 1
	end
	for i = 1, len do
		parts[cursor + i - 1] = ("%02X"):format(str:byte(i))
	end

	if withLength then
		parts[cursor + len] = "00"
	end
	return table.concat(parts, " "), lengthHex and ("h " .. lengthHex)
end

return qingzhuo.stringToAob

]=]

__vfs['core/module/tool/tools/qingzhuo/strToHex-hexToStr.lua'] = [=[
function qingzhuo.strToHex(str, reverse)
    reverse = not not reverse
    if type(str) ~= "string" then
        print(L("Error: strToHex failed, input must be string type."))
        return nil
    end
    local bytes = {}
    for i = 1, #str do
        bytes[#bytes + 1] = str:byte(i)
    end
    if reverse then
        local tmp = {}
        for i = #bytes, 1, -1 do
            tmp[#tmp + 1] = bytes[i]
        end
        bytes = tmp
    end
    local out = {}
    for _,b in ipairs(bytes) do
        out[#out + 1] = string.format("%02X", b)
    end
    return table.concat(out)
end

function qingzhuo.hexToStr(hex, reverse)
    reverse = not not reverse
    if type(hex) ~= "string" then
        print(L("Error: hexToStr failed, input must be string type."))
        return nil
    end
    hex = hex:gsub("%s+", "")
    if #hex % 2 ~= 0 then
        print(L("Error: hexToStr failed, hex string length invalid."))
        return nil
    end
    if hex:find("[^0-9A-Fa-f]") then
        print(L("Error: hexToStr failed, contains invalid hex character."))
        return nil
    end
    local bytes = {}
    for i = 1, #hex, 2 do
        local s = hex:sub(i, i + 1)
        bytes[#bytes + 1] = tonumber(s, 16)
    end
    if reverse then
        local tmp = {}
        for i = #bytes, 1, -1 do
            tmp[#tmp + 1] = bytes[i]
        end
        bytes = tmp
    end
    local out = {}
    for _,b in ipairs(bytes) do
        out[#out + 1] = string.char(b)
    end
    return table.concat(out)
end

]=]

__vfs['core/module/tool/tools/qingzhuo/tableToString.lua'] = [=[
function qingzhuo.tableToString(tbl)
    local out = ""
    local function scan(t,prefix)
        for k,v in pairs(t) do
            if type(v)=="table" then
                scan(v,prefix..k..".")
            else
                out = out..prefix..k.." : "..tostring(v).."\n"
            end
        end
    end
    scan(tbl,"")
    return out
end

]=]

__vfs['src/languageS.lua'] = [=[
local ActiveLanguageCode
local LanguageResourceSet
local LANG_CONFIG_PATH

local function loadSingleLanguageModule(langCode)
    local modPath = "src/configs/lang/" .. langCode .. ".lua"
    local ok, langTable = pcall(loadModule, modPath)
    if not ok then
        return false
    end
    if type(langTable) ~= "table" then
        return false
    end
    if not LanguageResourceSet[langCode] then
        LanguageResourceSet[langCode] = {}
    end
    for k, v in pairs(langTable) do
        LanguageResourceSet[langCode][k] = v
    end
    return true
end

local function saveLangConfig(langCode)
    local f = io.open(LANG_CONFIG_PATH,"w")
    if not f then return end
    f:write(langCode)
    f:close()
end

local function readLangConfig()
    local f = io.open(LANG_CONFIG_PATH,"r")
    if not f then return nil end
    local content = f:read("*a")
    f:close()
    local code = string.match(content,"^%s*(.-)%s*$")
    if code and code ~= "" then
        return string.lower(code)
    end
    return nil
end

local function initLanguage(sysLang)
    local saved = readLangConfig()
    local ok = false
    if saved then
        ok = loadSingleLanguageModule(saved)
        if ok then
            ActiveLanguageCode = saved
            return
        end
    end
    ok = loadSingleLanguageModule(sysLang)
    if ok then
        ActiveLanguageCode = sysLang
        return
    end
end

function setupLanguageSystem()
    local fullLocaleText = gg.getLocale()
    local rawLocale = fullLocaleText or ""
    local sysLang = string.lower(rawLocale)

    ActiveLanguageCode = sysLang
    LANG_CONFIG_PATH = "/sdcard/re_macro/configs/language.cfg"
    LanguageResourceSet = {}

    initLanguage(sysLang)
end

function setLanguage(langCode)
    local code = string.lower(langCode)
    local ok = loadSingleLanguageModule(code)
    if ok then
        ActiveLanguageCode = code
        saveLangConfig(code)
    end
end

function L(translationKey)
    local targetLanguageCode = ActiveLanguageCode
    local matchedTranslationTable = LanguageResourceSet[targetLanguageCode]
    if type(matchedTranslationTable)=="table" and matchedTranslationTable[translationKey]~=nil then
        return matchedTranslationTable[translationKey]
    end
    return translationKey
end

function openLanguageSelectDialog(enableFileCheck)
    if enableFileCheck == nil then
        enableFileCheck = true
    end
    local checkPath = "/sdcard/re_macro/configs/language.cfg"
    local valid = false
    if enableFileCheck then
        local f = io.open(checkPath, "r")
        if f then
            local content = f:read("*a")
            f:close()
            local trimContent = content:match("^%s*(.*)%s*$")
            if trimContent and trimContent ~= "" then
                valid = true
            end
        end
    end
    if valid then
        return
    end

    local backendLangCodes = {"de_de","en_us","es_es","fr_fr","ja_jp","ko_kr","ru_ru","zh_cn","zh_hk","zh_tw"}
    local langDisplayNames = {"Deutsch","English","Español","Français","日本語","한국어","Русский","中文","中文(HK)","中文(TW)"}
    local displayItems = {}
    for idx, langCode in ipairs(backendLangCodes) do
        local _, regionPart = string.match(langCode,"^(.*)_(.*)$")
        local flagInput = regionPart
        if flagInput == "tw" then
            flagInput = "cn"
        end
        local flagEmoji = qingzhuo.characterToFlagConversion(flagInput)
        table.insert(displayItems, langDisplayNames[idx].." ("..regionPart..") "..flagEmoji)
    end
    local exitText = enableFileCheck and "Exit" or "Back"
    table.insert(displayItems,exitText)
    local selectedIdx = gg.choice(displayItems, 0, L("Please select a language"))
    if selectedIdx == nil then
        return
    end
    if selectedIdx == #displayItems then
        if enableFileCheck then
            os.exit()
        else
            return
        end
    end
    local targetLang = backendLangCodes[selectedIdx]
    if targetLang ~= nil then
        setLanguage(targetLang)
    end
end

]=]

__vfs['src/configs/lang/de_de.lua'] = [=[
return {
    ["%d module(s) failed to compile:"] = "%d Modul(e) konnten nicht kompiliert werden:",
    ["%s: failed to strip debug info"] = "%s: Debug‑Informationen konnten nicht entfernt werden",
    ["%s: obfuscation fallback"] = "%s: Obfuskation‑Rückfall",
    ["Address"] = "Adresse",
    ["Are you sure you want to exit Re: Macro? \", \"Yes, I'm sure I'm quitting\", \"Back main menu"] = "Möchten Sie Re: Macro wirklich beenden?\",\"Ja, ich möchte beenden\",\"Zurück zum Hauptmenü",
    ["Back"] = "Zurück",
    ["Back Debug Menu"] = "Zurück zum Debug‑Menü",
    ["Base address"] = "Basisadresse",
    ["Base address offset calculation"] = "Berechnung des Basisadress‑Offsets",
    ["Base64 decode"] = "Base64‑Dekodierung",
    ["Base64 encode"] = "Base64‑Kodierung",
    ["Basic mode: compile a single script"] = "Basismodus: Ein einzelnes Skript kompilieren",
    ["Bytecode self-check failed"] = "Bytecode‑Selbstprüfung fehlgeschlagen",
    ["Bytecode self-check failed: "] = "Bytecode‑Selbstprüfung fehlgeschlagen: ",
    ["Compilation completed -> "] = "Kompilierung abgeschlossen -> ",
    ["Compile Script Tool"] = "Skript‑Kompilierungswerkzeug",
    ["Compile Script Tool (plus)"] = "Skript‑Kompilierungswerkzeug (Plus)",
    ["Compile finished -> "] = "Kompilierung abgeschlossen -> ",
    ["Compile finished -> %s  (%s -> %s)"] = "Kompilierung abgeschlossen -> %s  (%s -> %s)",
    ["Compile finished: "] = "Kompilierung abgeschlossen: ",
    ["Copied!"] = "Kopiert!",
    ["Copy"] = "Kopieren",
    ["Copy Decimal"] = "Dezimal kopieren",
    ["Copy Hexadecimal"] = "Hexadezimal kopieren",
    ["Cup Modification Area"] = "Trophäen‑Änderungsbereich",
    ["Custom vehicle tick"] = "Benutzerdefinierter Fahrzeug‑Tick",
    ["Debug Area"] = "Debug‑Bereich",
    ["Debugging Hook decorative_stymbol menu"] = "Debug‑Hook decorative_stymbol‑Menü",
    ["Decimal"] = "Dezimal",
    ["Disable Fake Vip"] = "Gefälschtes VIP deaktivieren",
    ["Disable Temporary Full Skin"] = "Temporäre vollständige Skins deaktivieren",
    ["Disable Temporary Full Skin (general)"] = "Temporäre vollständige Skins deaktivieren (allgemein)",
    ["Disable Temporary Full Skin!"] = "Temporäre vollständige Skins deaktivieren!",
    ["Enable Fake Vip"] = "Gefälschtes VIP aktivieren",
    ["Enable Temporary Full Skin"] = "Temporäre vollständige Skins aktivieren",
    ["Enable Temporary Full Skin (general)"] = "Temporäre vollständige Skins aktivieren (allgemein)",
    ["Enter Emoji symbol"] = "Emoji‑Symbol eingeben",
    ["Enter the Base64 text to decode"] = "Zu dekodierenden Base64‑Text eingeben",
    ["Enter the hex string to convert"] = "Zu konvertierende Hex‑Zeichenkette eingeben",
    ["Enter the maximum winning streak to be modified:"] = "Zu ändernde maximale Siegesserie eingeben:",
    ["Enter the text to convert to hex"] = "In Hex umzuwandelnden Text eingeben",
    ["Error: Decode failed, input must be string type."] = "Fehler: Dekodierung fehlgeschlagen, Eingabe muss ein String sein.",
    ["Error: Decode failed, invalid base64 character."] = "Fehler: Dekodierung fehlgeschlagen, ungültiges Base64‑Zeichen.",
    ["Error: Decode failed, invalid base64 length."] = "Fehler: Dekodierung fehlgeschlagen, ungültige Base64‑Länge.",
    ["Error: Encode failed, input must be string type."] = "Fehler: Kodierung fehlgeschlagen, Eingabe muss ein String sein.",
    ["Error: hexToStr failed, contains invalid hex character."] = "Fehler: hexToStr fehlgeschlagen, enthält ungültiges Hex‑Zeichen.",
    ["Error: hexToStr failed, hex string length invalid."] = "Fehler: hexToStr fehlgeschlagen, ungültige Länge der Hex‑Zeichenkette.",
    ["Error: hexToStr failed, input must be string type."] = "Fehler: hexToStr fehlgeschlagen, Eingabe muss ein String sein.",
    ["Error: strToHex failed, input must be string type."] = "Fehler: strToHex fehlgeschlagen, Eingabe muss ein String sein.",
    ["Exit"] = "Beenden",
    ["Failed to acquire memory address"] = "Speicheradresse konnte nicht ermittelt werden",
    ["Failed to read the bundle file"] = "Bundle‑Datei konnte nicht gelesen werden",
    ["Failed to read the bundle file: "] = "Bundle‑Datei konnte nicht gelesen werden: ",
    ["Failed to read the source file"] = "Quelldatei konnte nicht gelesen werden",
    ["Failed to read the source file: "] = "Quelldatei konnte nicht gelesen werden: ",
    ["Failed to write the output file"] = "Ausgabedatei konnte nicht geschrieben werden",
    ["Failed to write the output file: "] = "Ausgabedatei konnte nicht geschrieben werden: ",
    ["Fake Vip Unlock Succes!"] = "Gefälschtes VIP erfolgreich freigeschaltet!",
    ["Falling back to unobfuscated text"] = "Rückfall auf nicht obfuskierten Text",
    ["Field name obfuscation"] = "Feldnamen‑Obfuskation",
    ["Final output self-check failed"] = "Selbstprüfung der endgültigen Ausgabe fehlgeschlagen",
    ["Final output self-check failed: "] = "Selbstprüfung der endgültigen Ausgabe fehlgeschlagen: ",
    ["GUI Alert"] = "GUI‑Warnung",
    ["GUI Choice"] = "GUI‑Auswahl",
    ["GUI MultiChoice"] = "GUI‑Mehrfachauswahl",
    ["GUI Print"] = "GUI‑Ausgabe",
    ["GUI Prompt"] = "GUI‑Eingabeaufforderung",
    ["GUI Toast"] = "GUI‑Toast‑Hinweis",
    ["Gama Data Area 3"] = "Spieldaten‑Bereich 3",
    ["Game Data Area 1"] = "Spieldaten‑Bereich 1",
    ["Game Data Area 1\nPlease select a function"] = "Spieldaten‑Bereich 1\nBitte Funktion auswählen",
    ["Game Data Area 2"] = "Spieldaten‑Bereich 2",
    ["Get Fake Vip"] = "Gefälschtes VIP abrufen",
    ["Get all info"] = "Alle Informationen abrufen",
    ["Github project link: "] = "Github‑Projektlink: ",
    ["Github project repository"] = "Github‑Projekt‑Repository",
    ["Have you already banned it?\n\nIf you have been banned,Please read this clause :\n\n1.You were not successfully unbanned on the server\n2.Without being banned, using this feature may result in your account being banned from the leaderboard, and it may also cause the adventure mode to not be star rated\n3.After using this feature, your account may not be able to connect to the internet"] = "Wurde dein Account bereits gesperrt?\n\nFalls du gesperrt bist, lies bitte diese Bedingung:\n\n1. Die Server‑Seite hebt deine Sperre nicht auf\n2. Bei nicht gesperrtem Account kann die Nutzung dieser Funktion eine Bestenlisten‑Sperre verursachen und der Abenteuermodus erhält ggf. keine Sterne\n3. Nach Nutzung dieser Funktion kann dein Account ggf. keine Internetverbindung mehr herstellen",
    ["Hex to string"] = "Hex nach String",
    ["Hexadecimal"] = "Hexadezimal",
    ["I have read this clause.And prepare to Activate it"] = "Ich habe die Bedingung gelesen und möchte die Funktion aktivieren",
    ["I haven't been banned yet.don't use this feature and exit"] = "Mein Account ist nicht gesperrt, Funktion nicht verwenden und beenden",
    ["Invalid escape encoding"] = "Ungültige Escape‑Kodierung",
    ["Invalid input"] = "Ungültige Eingabe",
    ["Key name format not recognized"] = "Schlüsselnamen‑Format nicht erkannt",
    ["Lack of separator symbol between key and value"] = "Trennzeichen zwischen Schlüssel und Wert fehlt",
    ["Missing comma between array entries"] = "Komma zwischen Array‑Einträgen fehlt",
    ["Missing comma between entries"] = "Komma zwischen Einträgen fehlt",
    ["Missing content after the value"] = "Inhalt nach dem Wert fehlt",
    ["Modified Success"] = "Erfolgreich geändert",
    ["Modify decorative_stymbol"] = "decorative_stymbol ändern",
    ["Modify winning streak"] = "Siegesserie ändern",
    ["Module %s is missing its closing marker %s"] = "Modul %s fehlt das Abschlusszeichen %s",
    ["Modules: %d   Form: %s   Obfuscation: %s"] = "Module: %d   Format: %s   Obfuskation: %s",
    ["No Results"] = "Keine Ergebnisse",
    ["No __vfs entry was parsed, this does not look like a bundle produced by bundle.py"] = "Kein __vfs‑Eintrag geparst, dies scheint kein von bundle.py erstelltes Bundle zu sein",
    ["No file selected"] = "Keine Datei ausgewählt",
    ["No search results!"] = "Keine Suchergebnisse!",
    ["Note: repaired %d ]= ]= ]=] escapes"] = "Hinweis: %d ]= ]= ]=]‑Escape‑Sequenzen repariert",
    ["Note: repaired %d ]= ]=] escapes"] = "Hinweis: %d ]= ]=]‑Escape‑Sequenzen repariert",
    ["Notes:"] = "Hinweise:",
    ["Number constant obfuscation"] = "Zahlenkonstanten‑Obfuskation",
    ["OK"] = "OK",
    ["Obfuscated output failed to compile, falling back to the original source: "] = "Obfuskierte Ausgabe konnte nicht kompiliert werden, Rückfall auf Original‑Quellcode: ",
    ["Offset Result"] = "Offset‑Ergebnis",
    ["Outer obfuscated text failed to compile: "] = "Äußerer obfuskierter Text konnte nicht kompiliert werden: ",
    ["Outer shell dump failed"] = "Dump der äußeren Hülle fehlgeschlagen",
    ["Outer shell dump failed: "] = "Dump der äußeren Hülle fehlgeschlagen: ",
    ["Own Vehicle Tick \nPlease select a function"] = "Eigener Fahrzeug‑Tick\nBitte Funktion auswählen",
    ["Own vehicle tick"] = "Eigener Fahrzeug‑Tick",
    ["Parsing failed"] = "Parsen fehlgeschlagen",
    ["Parsing failed: "] = "Parsen fehlgeschlagen: ",
    ["Payload encryption"] = "Payload‑Verschlüsselung",
    ["Payload encryption wrapping failed"] = "Payload‑Verschlüsselungs‑Umhüllung fehlgeschlagen",
    ["Payload encryption wrapping failed: "] = "Payload‑Verschlüsselungs‑Umhüllung fehlgeschlagen: ",
    ["Please enter coin quantity"] = "Münzanzahl eingeben",
    ["Please enter price"] = "Preis eingeben",
    ["Please enter vehicle tick"] = "Fahrzeug‑Tick eingeben",
    ["Please select a language"] = "Bitte Sprache wählen",
    ["Please select the switch option(_getFakeVipMenu)"] = "Bitte Schalter‑Option wählen(_getFakeVipMenu)",
    ["Please select the switch option(_temporaryFullSkin)"] = "Bitte Schalter‑Option wählen(_temporaryFullSkin)",
    ["Please select the switch option(_temporaryFullSkin)\n-- suitable for arm_v8a!"] = "Bitte Schalter‑Option wählen(_temporaryFullSkin)\n-- geeignet für arm_v8a!",
    ["Pointer not found!"] = "Zeiger nicht gefunden!",
    ["Read returned empty"] = "Lesevorgang lieferte leeres Ergebnis",
    ["Remove the ban"] = "Sperre aufheben",
    ["Removed ban Success"] = "Sperre erfolgreich aufgehoben",
    ["Result"] = "Ergebnis",
    ["Script syntax error"] = "Skript‑Syntaxfehler",
    ["Script syntax error: "] = "Skript‑Syntaxfehler: ",
    ["Select language"] = "Sprache auswählen",
    ["Select script file"] = "Skriptdatei auswählen",
    ["Select script file (terminate the script to exit)"] = "Skriptdatei auswählen (Skript beenden zum Verlassen)",
    ["Select the compile mode"] = "Kompilierungsmodus auswählen",
    ["Select the obfuscation options"] = "Obfuskations‑Optionen auswählen",
    ["Select the script to be compiled"] = "Zu kompilierendes Skript auswählen",
    ["Set vehicle tick to "] = "Fahrzeug‑Tick setzen auf ",
    ["Shop coin quantity"] = "Shop‑Münzanzahl",
    ["Source %s  ->  module bytecode %s  ->  final output %s"] = "Quelle %s  ->  Modul‑Bytecode %s  ->  endgültige Ausgabe %s",
    ["String constant obfuscation"] = "String‑Konstanten‑Obfuskation",
    ["String missing closing quote"] = "Dem String fehlt das schließende Anführungszeichen",
    ["String to hex"] = "String nach Hex",
    ["Strip debug info (experimental)"] = "Debug‑Informationen entfernen (experimentell)",
    ["Table structure is missing closing curly braces"] = "Tabellen‑Struktur fehlen schließende geschweifte Klammern",
    ["Temporary Full Skin Unlock Succes!"] = "Temporäre vollständige Skins erfolgreich freigeschaltet!",
    ["Temporary full skin"] = "Temporäre vollständige Skins",
    ["The array structure is missing a closing square bracket"] = "Array‑Struktur fehlt die schließende eckige Klammer",
    ["The base address must not be greater than the address"] = "Die Basisadresse darf nicht größer als die Zieladresse sein",
    ["The key name is missing a closing square bracket"] = "Dem Schlüsselnamen fehlt die schließende eckige Klammer",
    ["The outer shell failed to compile"] = "Äußere Hülle konnte nicht kompiliert werden",
    ["There is no record of the highest winning streak yet, so it cannot be modified"] = "Es gibt noch keinen Eintrag für die maximale Siegesserie, Änderung nicht möglich",
    ["Unable to read source file"] = "Quelldatei kann nicht gelesen werden",
    ["Unable to write to output file"] = "Kann nicht in Ausgabedatei schreiben",
    ["Unrecognized numerical content"] = "Nicht erkannter numerischer Inhalt",
    ["VFS compile finished: %d module(s) (%s)"] = "VFS‑Kompilierung abgeschlossen: %d Modul(e) (%s)",
    ["VFS mode (checked = compile every module inside the bundle / unchecked = basic mode, compile a single script)"] = "VFS‑Modus (markiert = alle Module im Bundle kompilieren / nicht markiert = Basismodus, einzelnes Skript kompilieren)",
    ["VFS mode: compile every module inside the bundle"] = "VFS‑Modus: Alle Module im Bundle kompilieren",
    ["Warning: failed to strip debug info, this file keeps its debug section"] = "Warnung: Debug‑Informationen konnten nicht entfernt werden, Datei behält den Debug‑Bereich",
    ["Warning: no start.lua inside the VFS, the original entry point cannot be resolved"] = "Warnung: Keine start.lua im VFS gefunden, ursprünglicher Einstiegspunkt kann nicht aufgelöst werden",
    ["[Basic mode] Source file: "] = "[Basismodus] Quelldatei: ",
    ["[Obfuscation options] "] = "[Obfuskations‑Optionen] ",
    ["[Rebirth:Macro]Welcome to Rebirth:Macro🥳"] = "[Rebirth:Macro]Willkommen bei Rebirth:Macro🥳",
    ["[VFS mode] Bundle file: "] = "[VFS‑Modus] Bundle‑Datei: ",
    ["field names"] = "Feldnamen",
    ["none"] = "keine",
    ["numbers"] = "Zahlen",
    ["obfuscated"] = "obfuskiert",
    ["obfuscated (outer shell fallback)"] = "obfuskiert (Rückfall äußere Hülle)",
    ["outer shell: failed to strip debug info"] = "Äußere Hülle: Debug‑Informationen konnten nicht entfernt werden",
    ["payload encryption"] = "Payload‑Verschlüsselung",
    ["requireClass error!"] = "requireClass‑Fehler!",
    ["strings"] = "Strings",
    ["strip debug"] = "Debug entfernen",
}
]=]

__vfs['src/configs/lang/en_us.lua'] = [=[

return {
    ["%d module(s) failed to compile:"] = "%d module(s) failed to compile:",
    ["%s: failed to strip debug info"] = "%s: failed to strip debug info",
    ["%s: obfuscation fallback"] = "%s: obfuscation fallback",
    ["Address"] = "Address",
    ["Are you sure you want to exit Re: Macro? \", \"Yes, I'm sure I'm quitting\", \"Back main menu"] = "Are you sure you want to exit Re: Macro? \", \"Yes, I'm sure I'm quitting\", \"Back main menu",
    ["Back"] = "Back",
    ["Back Debug Menu"] = "Back Debug Menu",
    ["Base address"] = "Base address",
    ["Base address offset calculation"] = "Base address offset calculation",
    ["Base64 decode"] = "Base64 decode",
    ["Base64 encode"] = "Base64 encode",
    ["Basic mode: compile a single script"] = "Basic mode: compile a single script",
    ["Bytecode self-check failed"] = "Bytecode self-check failed",
    ["Bytecode self-check failed: "] = "Bytecode self-check failed: ",
    ["Compilation completed -> "] = "Compilation completed -> ",
    ["Compile Script Tool"] = "Compile Script Tool",
    ["Compile Script Tool (plus)"] = "Compile Script Tool (plus)",
    ["Compile finished -> "] = "Compile finished -> ",
    ["Compile finished -> %s  (%s -> %s)"] = "Compile finished -> %s  (%s -> %s)",
    ["Compile finished: "] = "Compile finished: ",
    ["Copied!"] = "Copied!",
    ["Copy"] = "Copy",
    ["Copy Decimal"] = "Copy Decimal",
    ["Copy Hexadecimal"] = "Copy Hexadecimal",
    ["Cup Modification Area"] = "Cup Modification Area",
    ["Custom vehicle tick"] = "Custom vehicle tick",
    ["Debug Area"] = "Debug Area",
    ["Debugging Hook decorative_stymbol menu"] = "Debugging Hook decorative_stymbol menu",
    ["Decimal"] = "Decimal",
    ["Disable Fake Vip"] = "Disable Fake Vip",
    ["Disable Temporary Full Skin"] = "Disable Temporary Full Skin",
    ["Disable Temporary Full Skin (general)"] = "Disable Temporary Full Skin (general)",
    ["Disable Temporary Full Skin!"] = "Disable Temporary Full Skin!",
    ["Enable Fake Vip"] = "Enable Fake Vip",
    ["Enable Temporary Full Skin"] = "Enable Temporary Full Skin",
    ["Enable Temporary Full Skin (general)"] = "Enable Temporary Full Skin (general)",
    ["Enter Emoji symbol"] = "Enter Emoji symbol",
    ["Enter the Base64 text to decode"] = "Enter the Base64 text to decode",
    ["Enter the hex string to convert"] = "Enter the hex string to convert",
    ["Enter the maximum winning streak to be modified:"] = "Enter the maximum winning streak to be modified:",
    ["Enter the text to convert to hex"] = "Enter the text to convert to hex",
    ["Error: Decode failed, input must be string type."] = "Error: Decode failed, input must be string type.",
    ["Error: Decode failed, invalid base64 character."] = "Error: Decode failed, invalid base64 character.",
    ["Error: Decode failed, invalid base64 length."] = "Error: Decode failed, invalid base64 length.",
    ["Error: Encode failed, input must be string type."] = "Error: Encode failed, input must be string type.",
    ["Error: hexToStr failed, contains invalid hex character."] = "Error: hexToStr failed, contains invalid hex character.",
    ["Error: hexToStr failed, hex string length invalid."] = "Error: hexToStr failed, hex string length invalid.",
    ["Error: hexToStr failed, input must be string type."] = "Error: hexToStr failed, input must be string type.",
    ["Error: strToHex failed, input must be string type."] = "Error: strToHex failed, input must be string type.",
    ["Exit"] = "Exit",
    ["Failed to acquire memory address"] = "Failed to acquire memory address",
    ["Failed to read the bundle file"] = "Failed to read the bundle file",
    ["Failed to read the bundle file: "] = "Failed to read the bundle file: ",
    ["Failed to read the source file"] = "Failed to read the source file",
    ["Failed to read the source file: "] = "Failed to read the source file: ",
    ["Failed to write the output file"] = "Failed to write the output file",
    ["Failed to write the output file: "] = "Failed to write the output file: ",
    ["Fake Vip Unlock Succes!"] = "Fake Vip Unlock Succes!",
    ["Falling back to unobfuscated text"] = "Falling back to unobfuscated text",
    ["Field name obfuscation"] = "Field name obfuscation",
    ["Final output self-check failed"] = "Final output self-check failed",
    ["Final output self-check failed: "] = "Final output self-check failed: ",
    ["GUI Alert"] = "GUI Alert",
    ["GUI Choice"] = "GUI Choice",
    ["GUI MultiChoice"] = "GUI MultiChoice",
    ["GUI Print"] = "GUI Print",
    ["GUI Prompt"] = "GUI Prompt",
    ["GUI Toast"] = "GUI Toast",
    ["Gama Data Area 3"] = "Gama Data Area 3",
    ["Game Data Area 1"] = "Game Data Area 1",
    ["Game Data Area 1\nPlease select a function"] = "Game Data Area 1\nPlease select a function",
    ["Game Data Area 2"] = "Game Data Area 2",
    ["Get Fake Vip"] = "Get Fake Vip",
    ["Get all info"] = "Get all info",
    ["Github project link: "] = "Github project link: ",
    ["Github project repository"] = "Github project repository",
    ["Have you already banned it?\n\nIf you have been banned,Please read this clause :\n\n1.You were not successfully unbanned on the server\n2.Without being banned, using this feature may result in your account being banned from the leaderboard, and it may also cause the adventure mode to not be star rated\n3.After using this feature, your account may not be able to connect to the internet"] = "Have you already banned it?\n\nIf you have been banned,Please read this clause :\n\n1.You were not successfully unbanned on the server\n2.Without being banned, using this feature may result in your account being banned from the leaderboard, and it may also cause the adventure mode to not be star rated\n3.After using this feature, your account may not be able to connect to the internet",
    ["Hex to string"] = "Hex to string",
    ["Hexadecimal"] = "Hexadecimal",
    ["I have read this clause.And prepare to Activate it"] = "I have read this clause.And prepare to Activate it",
    ["I haven't been banned yet.don't use this feature and exit"] = "I haven't been banned yet.don't use this feature and exit",
    ["Invalid escape encoding"] = "Invalid escape encoding",
    ["Invalid input"] = "Invalid input",
    ["Key name format not recognized"] = "Key name format not recognized",
    ["Lack of separator symbol between key and value"] = "Lack of separator symbol between key and value",
    ["Missing comma between array entries"] = "Missing comma between array entries",
    ["Missing comma between entries"] = "Missing comma between entries",
    ["Missing content after the value"] = "Missing content after the value",
    ["Modified Success"] = "Modified Success",
    ["Modify decorative_stymbol"] = "Modify decorative_stymbol",
    ["Modify winning streak"] = "Modify winning streak",
    ["Module %s is missing its closing marker %s"] = "Module %s is missing its closing marker %s",
    ["Modules: %d   Form: %s   Obfuscation: %s"] = "Modules: %d   Form: %s   Obfuscation: %s",
    ["No Results"] = "No Results",
    ["No __vfs entry was parsed, this does not look like a bundle produced by bundle.py"] = "No __vfs entry was parsed, this does not look like a bundle produced by bundle.py",
    ["No file selected"] = "No file selected",
    ["No search results!"] = "No search results!",
    ["Note: repaired %d ]= ]= ]=] escapes"] = "Note: repaired %d ]= ]= ]=] escapes",
    ["Note: repaired %d ]= ]=] escapes"] = "Note: repaired %d ]= ]=] escapes",
    ["Notes:"] = "Notes:",
    ["Number constant obfuscation"] = "Number constant obfuscation",
    ["OK"] = "OK",
    ["Obfuscated output failed to compile, falling back to the original source: "] = "Obfuscated output failed to compile, falling back to the original source: ",
    ["Offset Result"] = "Offset Result",
    ["Outer obfuscated text failed to compile: "] = "Outer obfuscated text failed to compile: ",
    ["Outer shell dump failed"] = "Outer shell dump failed",
    ["Outer shell dump failed: "] = "Outer shell dump failed: ",
    ["Own Vehicle Tick \nPlease select a function"] = "Own Vehicle Tick \nPlease select a function",
    ["Own vehicle tick"] = "Own vehicle tick",
    ["Parsing failed"] = "Parsing failed",
    ["Parsing failed: "] = "Parsing failed: ",
    ["Payload encryption"] = "Payload encryption",
    ["Payload encryption wrapping failed"] = "Payload encryption wrapping failed",
    ["Payload encryption wrapping failed: "] = "Payload encryption wrapping failed: ",
    ["Please enter coin quantity"] = "Please enter coin quantity",
    ["Please enter price"] = "Please enter price",
    ["Please enter vehicle tick"] = "Please enter vehicle tick",
    ["Please select a language"] = "Please select a language",
    ["Please select the switch option(_getFakeVipMenu)"] = "Please select the switch option(_getFakeVipMenu)",
    ["Please select the switch option(_temporaryFullSkin)"] = "Please select the switch option(_temporaryFullSkin)",
    ["Please select the switch option(_temporaryFullSkin)\n-- suitable for arm_v8a!"] = "Please select the switch option(_temporaryFullSkin)\n-- suitable for arm_v8a!",
    ["Pointer not found!"] = "Pointer not found!",
    ["Read returned empty"] = "Read returned empty",
    ["Remove the ban"] = "Remove the ban",
    ["Removed ban Success"] = "Removed ban Success",
    ["Result"] = "Result",
    ["Script syntax error"] = "Script syntax error",
    ["Script syntax error: "] = "Script syntax error: ",
    ["Select language"] = "Select language",
    ["Select script file"] = "Select script file",
    ["Select script file (terminate the script to exit)"] = "Select script file (terminate the script to exit)",
    ["Select the compile mode"] = "Select the compile mode",
    ["Select the obfuscation options"] = "Select the obfuscation options",
    ["Select the script to be compiled"] = "Select the script to be compiled",
    ["Set vehicle tick to "] = "Set vehicle tick to ",
    ["Shop coin quantity"] = "Shop coin quantity",
    ["Source %s  ->  module bytecode %s  ->  final output %s"] = "Source %s  ->  module bytecode %s  ->  final output %s",
    ["String constant obfuscation"] = "String constant obfuscation",
    ["String missing closing quote"] = "String missing closing quote",
    ["String to hex"] = "String to hex",
    ["Strip debug info (experimental)"] = "Strip debug info (experimental)",
    ["Table structure is missing closing curly braces"] = "Table structure is missing closing curly braces",
    ["Temporary Full Skin Unlock Succes!"] = "Temporary Full Skin Unlock Succes!",
    ["Temporary full skin"] = "Temporary full skin",
    ["The array structure is missing a closing square bracket"] = "The array structure is missing a closing square bracket",
    ["The base address must not be greater than the address"] = "The base address must not be greater than the address",
    ["The key name is missing a closing square bracket"] = "The key name is missing a closing square bracket",
    ["The outer shell failed to compile"] = "The outer shell failed to compile",
    ["There is no record of the highest winning streak yet, so it cannot be modified"] = "There is no record of the highest winning streak yet, so it cannot be modified",
    ["Unable to read source file"] = "Unable to read source file",
    ["Unable to write to output file"] = "Unable to write to output file",
    ["Unrecognized numerical content"] = "Unrecognized numerical content",
    ["VFS compile finished: %d module(s) (%s)"] = "VFS compile finished: %d module(s) (%s)",
    ["VFS mode (checked = compile every module inside the bundle / unchecked = basic mode, compile a single script)"] = "VFS mode (checked = compile every module inside the bundle / unchecked = basic mode, compile a single script)",
    ["VFS mode: compile every module inside the bundle"] = "VFS mode: compile every module inside the bundle",
    ["Warning: failed to strip debug info, this file keeps its debug section"] = "Warning: failed to strip debug info, this file keeps its debug section",
    ["Warning: no start.lua inside the VFS, the original entry point cannot be resolved"] = "Warning: no start.lua inside the VFS, the original entry point cannot be resolved",
    ["[Basic mode] Source file: "] = "[Basic mode] Source file: ",
    ["[Obfuscation options] "] = "[Obfuscation options] ",
    ["[Rebirth:Macro]Welcome to Rebirth:Macro🥳"] = "[Rebirth:Macro]Welcome to Rebirth:Macro🥳",
    ["[VFS mode] Bundle file: "] = "[VFS mode] Bundle file: ",
    ["field names"] = "field names",
    ["none"] = "none",
    ["numbers"] = "numbers",
    ["obfuscated"] = "obfuscated",
    ["obfuscated (outer shell fallback)"] = "obfuscated (outer shell fallback)",
    ["outer shell: failed to strip debug info"] = "outer shell: failed to strip debug info",
    ["payload encryption"] = "payload encryption",
    ["requireClass error!"] = "requireClass error!",
    ["strings"] = "strings",
    ["strip debug"] = "strip debug",
}
]=]

__vfs['src/configs/lang/es_es.lua'] = [=[
return {
    ["%d module(s) failed to compile:"] = "%d módulo(s) no se pudieron compilar:",
    ["%s: failed to strip debug info"] = "%s: no se pudo eliminar la información de depuración",
    ["%s: obfuscation fallback"] = "%s: retroceso de ofuscación",
    ["Address"] = "Dirección",
    ["Are you sure you want to exit Re: Macro? \", \"Yes, I'm sure I'm quitting\", \"Back main menu"] = "¿Estás seguro de salir de Re: Macro?\",\"Sí, estoy seguro de salir\",\"Volver al menú principal",
    ["Back"] = "Volver",
    ["Back Debug Menu"] = "Volver al menú de depuración",
    ["Base address"] = "Dirección base",
    ["Base address offset calculation"] = "Cálculo de desplazamiento de dirección base",
    ["Base64 decode"] = "Decodificar Base64",
    ["Base64 encode"] = "Codificar Base64",
    ["Basic mode: compile a single script"] = "Modo básico: compilar un solo script",
    ["Bytecode self-check failed"] = "Autocomprobación de bytecode fallida",
    ["Bytecode self-check failed: "] = "Autocomprobación de bytecode fallida: ",
    ["Compilation completed -> "] = "Compilación completada -> ",
    ["Compile Script Tool"] = "Herramienta de compilación de scripts",
    ["Compile Script Tool (plus)"] = "Herramienta de compilación de scripts (plus)",
    ["Compile finished -> "] = "Compilación finalizada -> ",
    ["Compile finished -> %s  (%s -> %s)"] = "Compilación finalizada -> %s  (%s -> %s)",
    ["Compile finished: "] = "Compilación finalizada: ",
    ["Copied!"] = "¡Copiado!",
    ["Copy"] = "Copiar",
    ["Copy Decimal"] = "Copiar decimal",
    ["Copy Hexadecimal"] = "Copiar hexadecimal",
    ["Cup Modification Area"] = "Zona de modificación de trofeos",
    ["Custom vehicle tick"] = "Tick de vehículo personalizado",
    ["Debug Area"] = "Zona de depuración",
    ["Debugging Hook decorative_stymbol menu"] = "Menú hook de depuración decorative_stymbol",
    ["Decimal"] = "Decimal",
    ["Disable Fake Vip"] = "Desactivar VIP falso",
    ["Disable Temporary Full Skin"] = "Desactivar skins completas temporales",
    ["Disable Temporary Full Skin (general)"] = "Desactivar skins completas temporales (general)",
    ["Disable Temporary Full Skin!"] = "¡Desactivar skins completas temporales!",
    ["Enable Fake Vip"] = "Activar VIP falso",
    ["Enable Temporary Full Skin"] = "Activar skins completas temporales",
    ["Enable Temporary Full Skin (general)"] = "Activar skins completas temporales (general)",
    ["Enter Emoji symbol"] = "Introducir símbolo emoji",
    ["Enter the Base64 text to decode"] = "Introduce el texto Base64 a decodificar",
    ["Enter the hex string to convert"] = "Introduce la cadena hexadecimal a convertir",
    ["Enter the maximum winning streak to be modified:"] = "Introduce la racha de victorias máxima a modificar:",
    ["Enter the text to convert to hex"] = "Introduce el texto para convertir a hexadecimal",
    ["Error: Decode failed, input must be string type."] = "Error: fallo de decodificación, la entrada debe ser de tipo cadena.",
    ["Error: Decode failed, invalid base64 character."] = "Error: fallo de decodificación, carácter Base64 no válido.",
    ["Error: Decode failed, invalid base64 length."] = "Error: fallo de decodificación, longitud Base64 no válida.",
    ["Error: Encode failed, input must be string type."] = "Error: fallo de codificación, la entrada debe ser de tipo cadena.",
    ["Error: hexToStr failed, contains invalid hex character."] = "Error: hexToStr fallido, contiene carácter hexadecimal no válido.",
    ["Error: hexToStr failed, hex string length invalid."] = "Error: hexToStr fallido, longitud de cadena hexadecimal no válida.",
    ["Error: hexToStr failed, input must be string type."] = "Error: hexToStr fallido, la entrada debe ser de tipo cadena.",
    ["Error: strToHex failed, input must be string type."] = "Error: strToHex fallido, la entrada debe ser de tipo cadena.",
    ["Exit"] = "Salir",
    ["Failed to acquire memory address"] = "No se pudo obtener la dirección de memoria",
    ["Failed to read the bundle file"] = "No se pudo leer el archivo bundle",
    ["Failed to read the bundle file: "] = "No se pudo leer el archivo bundle: ",
    ["Failed to read the source file"] = "No se pudo leer el archivo fuente",
    ["Failed to read the source file: "] = "No se pudo leer el archivo fuente: ",
    ["Failed to write the output file"] = "No se pudo escribir el archivo de salida",
    ["Failed to write the output file: "] = "No se pudo escribir el archivo de salida: ",
    ["Fake Vip Unlock Succes!"] = "¡VIP falso desbloqueado con éxito!",
    ["Falling back to unobfuscated text"] = "Volviendo al texto sin ofuscar",
    ["Field name obfuscation"] = "Ofuscación de nombres de campos",
    ["Final output self-check failed"] = "Autocomprobación de salida final fallida",
    ["Final output self-check failed: "] = "Autocomprobación de salida final fallida: ",
    ["GUI Alert"] = "Alerta GUI",
    ["GUI Choice"] = "Selección GUI",
    ["GUI MultiChoice"] = "Selección múltiple GUI",
    ["GUI Print"] = "Impresión GUI",
    ["GUI Prompt"] = "Solicitud de entrada GUI",
    ["GUI Toast"] = "Notificación emergente GUI",
    ["Gama Data Area 3"] = "Zona de datos de juego 3",
    ["Game Data Area 1"] = "Zona de datos de juego 1",
    ["Game Data Area 1\nPlease select a function"] = "Zona de datos de juego 1\nSelecciona una función",
    ["Game Data Area 2"] = "Zona de datos de juego 2",
    ["Get Fake Vip"] = "Obtener VIP falso",
    ["Get all info"] = "Obtener toda la información",
    ["Github project link: "] = "Enlace al proyecto Github: ",
    ["Github project repository"] = "Repositorio del proyecto Github",
    ["Have you already banned it?\n\nIf you have been banned,Please read this clause :\n\n1.You were not successfully unbanned on the server\n2.Without being banned, using this feature may result in your account being banned from the leaderboard, and it may also cause the adventure mode to not be star rated\n3.After using this feature, your account may not be able to connect to the internet"] = "¿Tu cuenta ya ha sido baneada?\n\nSi estás baneado lee esta cláusula:\n\n1.El servidor no levantará tu baneo\n2.Si no estás baneado, usar esta función puede hacer que tu cuenta sea expulsada de la clasificación y el modo aventura no obtenga estrellas\n3.Después de usar esta función, tu cuenta podría no poder conectarse a internet",
    ["Hex to string"] = "Hexadecimal a cadena",
    ["Hexadecimal"] = "Hexadecimal",
    ["I have read this clause.And prepare to Activate it"] = "He leído la cláusula y estoy listo para activar la función",
    ["I haven't been banned yet.don't use this feature and exit"] = "Todavía no estoy baneado, no usar esta función y salir",
    ["Invalid escape encoding"] = "Codificación de escape no válida",
    ["Invalid input"] = "Entrada no válida",
    ["Key name format not recognized"] = "Formato de nombre de clave no reconocido",
    ["Lack of separator symbol between key and value"] = "Falta símbolo separador entre clave y valor",
    ["Missing comma between array entries"] = "Falta coma entre elementos del array",
    ["Missing comma between entries"] = "Falta coma entre entradas",
    ["Missing content after the value"] = "Falta contenido después del valor",
    ["Modified Success"] = "Modificado con éxito",
    ["Modify decorative_stymbol"] = "Modificar decorative_stymbol",
    ["Modify winning streak"] = "Modificar racha de victorias",
    ["Module %s is missing its closing marker %s"] = "Al módulo %s le falta el marcador de cierre %s",
    ["Modules: %d   Form: %s   Obfuscation: %s"] = "Módulos: %d   Formato: %s   Ofuscación: %s",
    ["No Results"] = "Sin resultados",
    ["No __vfs entry was parsed, this does not look like a bundle produced by bundle.py"] = "No se analizó ninguna entrada __vfs, esto no parece un bundle generado por bundle.py",
    ["No file selected"] = "Ningún archivo seleccionado",
    ["No search results!"] = "¡Sin resultados de búsqueda!",
    ["Note: repaired %d ]= ]= ]=] escapes"] = "Nota: reparadas %d secuencias de escape ]= ]= ]=]",
    ["Note: repaired %d ]= ]=] escapes"] = "Nota: reparadas %d secuencias de escape ]= ]=]",
    ["Notes:"] = "Notas:",
    ["Number constant obfuscation"] = "Ofuscación de constantes numéricas",
    ["OK"] = "Aceptar",
    ["Obfuscated output failed to compile, falling back to the original source: "] = "La salida ofuscada no se pudo compilar, volviendo al código fuente original: ",
    ["Offset Result"] = "Resultado de desplazamiento",
    ["Outer obfuscated text failed to compile: "] = "El texto ofuscado externo no se pudo compilar: ",
    ["Outer shell dump failed"] = "Volcado de carcasa externa fallido",
    ["Outer shell dump failed: "] = "Volcado de carcasa externa fallido: ",
    ["Own Vehicle Tick \nPlease select a function"] = "Tick de vehículo propio\nSelecciona una función",
    ["Own vehicle tick"] = "Tick de vehículo propio",
    ["Parsing failed"] = "Análisis fallido",
    ["Parsing failed: "] = "Análisis fallido: ",
    ["Payload encryption"] = "Cifrado de carga útil",
    ["Payload encryption wrapping failed"] = "Fallo al envolver el cifrado de carga útil",
    ["Payload encryption wrapping failed: "] = "Fallo al envolver el cifrado de carga útil: ",
    ["Please enter coin quantity"] = "Introduce cantidad de monedas",
    ["Please enter price"] = "Introduce precio",
    ["Please enter vehicle tick"] = "Introduce tick de vehículo",
    ["Please select a language"] = "Selecciona un idioma",
    ["Please select the switch option(_getFakeVipMenu)"] = "Selecciona opción de interruptor(_getFakeVipMenu)",
    ["Please select the switch option(_temporaryFullSkin)"] = "Selecciona opción de interruptor(_temporaryFullSkin)",
    ["Please select the switch option(_temporaryFullSkin)\n-- suitable for arm_v8a!"] = "Selecciona opción de interruptor(_temporaryFullSkin)\n-- compatible con arm_v8a!",
    ["Pointer not found!"] = "¡Puntero no encontrado!",
    ["Read returned empty"] = "La lectura devolvió vacío",
    ["Remove the ban"] = "Quitar baneo",
    ["Removed ban Success"] = "Baneo eliminado con éxito",
    ["Result"] = "Resultado",
    ["Script syntax error"] = "Error de sintaxis del script",
    ["Script syntax error: "] = "Error de sintaxis del script: ",
    ["Select language"] = "Seleccionar idioma",
    ["Select script file"] = "Seleccionar archivo de script",
    ["Select script file (terminate the script to exit)"] = "Seleccionar archivo de script (finaliza el script para salir)",
    ["Select the compile mode"] = "Seleccionar modo de compilación",
    ["Select the obfuscation options"] = "Seleccionar opciones de ofuscación",
    ["Select the script to be compiled"] = "Seleccionar script a compilar",
    ["Set vehicle tick to "] = "Establecer tick de vehículo en ",
    ["Shop coin quantity"] = "Cantidad de monedas de tienda",
    ["Source %s  ->  module bytecode %s  ->  final output %s"] = "Fuente %s  -> bytecode de módulo %s  -> salida final %s",
    ["String constant obfuscation"] = "Ofuscación de constantes de cadena",
    ["String missing closing quote"] = "A la cadena le falta comilla de cierre",
    ["String to hex"] = "Cadena a hexadecimal",
    ["Strip debug info (experimental)"] = "Eliminar información de depuración (experimental)",
    ["Table structure is missing closing curly braces"] = "A la estructura de tabla le faltan llaves de cierre",
    ["Temporary Full Skin Unlock Succes!"] = "¡Skins completas temporales desbloqueadas con éxito!",
    ["Temporary full skin"] = "Skins completas temporales",
    ["The array structure is missing a closing square bracket"] = "A la estructura de array le falta corchete de cierre",
    ["The base address must not be greater than the address"] = "La dirección base no puede ser mayor que la dirección destino",
    ["The key name is missing a closing square bracket"] = "Al nombre de clave le falta corchete de cierre",
    ["The outer shell failed to compile"] = "La carcasa externa no se pudo compilar",
    ["There is no record of the highest winning streak yet, so it cannot be modified"] = "Todavía no existe registro de racha máxima de victorias, no se puede modificar",
    ["Unable to read source file"] = "No se puede leer el archivo fuente",
    ["Unable to write to output file"] = "No se puede escribir en el archivo de salida",
    ["Unrecognized numerical content"] = "Contenido numérico no reconocido",
    ["VFS compile finished: %d module(s) (%s)"] = "Compilación VFS finalizada: %d módulo(s) (%s)",
    ["VFS mode (checked = compile every module inside the bundle / unchecked = basic mode, compile a single script)"] = "Modo VFS (marcado = compilar todos los módulos del bundle / sin marcar = modo básico, compilar un solo script)",
    ["VFS mode: compile every module inside the bundle"] = "Modo VFS: compilar todos los módulos dentro del bundle",
    ["Warning: failed to strip debug info, this file keeps its debug section"] = "Aviso: no se pudo eliminar información de depuración, el archivo conserva su sección de depuración",
    ["Warning: no start.lua inside the VFS, the original entry point cannot be resolved"] = "Aviso: no hay start.lua dentro del VFS, no se puede resolver el punto de entrada original",
    ["[Basic mode] Source file: "] = "[Modo básico] Archivo fuente: ",
    ["[Obfuscation options] "] = "[Opciones de ofuscación] ",
    ["[Rebirth:Macro]Welcome to Rebirth:Macro🥳"] = "[Rebirth:Macro]Bienvenido a Rebirth:Macro🥳",
    ["[VFS mode] Bundle file: "] = "[Modo VFS] Archivo bundle: ",
    ["field names"] = "nombres de campos",
    ["none"] = "ninguno",
    ["numbers"] = "números",
    ["obfuscated"] = "ofuscado",
    ["obfuscated (outer shell fallback)"] = "ofuscado (retroceso carcasa externa)",
    ["outer shell: failed to strip debug info"] = "Carcasa externa: no se pudo eliminar información de depuración",
    ["payload encryption"] = "cifrado de carga útil",
    ["requireClass error!"] = "¡Error requireClass!",
    ["strings"] = "cadenas",
    ["strip debug"] = "eliminar depuración",
}
]=]

__vfs['src/configs/lang/fr_fr.lua'] = [=[
return {
    ["%d module(s) failed to compile:"] = "%d module(s) n'ont pas pu être compilés :",
    ["%s: failed to strip debug info"] = "%s : échec de la suppression des informations de débogage",
    ["%s: obfuscation fallback"] = "%s : repli d'obfuscation",
    ["Address"] = "Adresse",
    ["Are you sure you want to exit Re: Macro? \", \"Yes, I'm sure I'm quitting\", \"Back main menu"] = "Êtes‑vous sûr de quitter Re: Macro ?\",\"Oui, je veux quitter\",\"Retour au menu principal",
    ["Back"] = "Retour",
    ["Back Debug Menu"] = "Retour au menu débogage",
    ["Base address"] = "Adresse de base",
    ["Base address offset calculation"] = "Calcul du décalage de l'adresse de base",
    ["Base64 decode"] = "Décoder Base64",
    ["Base64 encode"] = "Encoder Base64",
    ["Basic mode: compile a single script"] = "Mode basique : compiler un seul script",
    ["Bytecode self-check failed"] = "Auto‑vérification du bytecode échouée",
    ["Bytecode self-check failed: "] = "Auto‑vérification du bytecode échouée : ",
    ["Compilation completed -> "] = "Compilation terminée -> ",
    ["Compile Script Tool"] = "Outil de compilation de script",
    ["Compile Script Tool (plus)"] = "Outil de compilation de script (plus)",
    ["Compile finished -> "] = "Compilation terminée -> ",
    ["Compile finished -> %s  (%s -> %s)"] = "Compilation terminée -> %s  (%s -> %s)",
    ["Compile finished: "] = "Compilation terminée : ",
    ["Copied!"] = "Copié !",
    ["Copy"] = "Copier",
    ["Copy Decimal"] = "Copier décimal",
    ["Copy Hexadecimal"] = "Copier hexadécimal",
    ["Cup Modification Area"] = "Zone de modification des trophées",
    ["Custom vehicle tick"] = "Tick véhicule personnalisé",
    ["Debug Area"] = "Zone de débogage",
    ["Debugging Hook decorative_stymbol menu"] = "Menu hook débogage decorative_stymbol",
    ["Decimal"] = "Décimal",
    ["Disable Fake Vip"] = "Désactiver le faux VIP",
    ["Disable Temporary Full Skin"] = "Désactiver les skins complets temporaires",
    ["Disable Temporary Full Skin (general)"] = "Désactiver les skins complets temporaires (général)",
    ["Disable Temporary Full Skin!"] = "Désactiver les skins complets temporaires !",
    ["Enable Fake Vip"] = "Activer le faux VIP",
    ["Enable Temporary Full Skin"] = "Activer les skins complets temporaires",
    ["Enable Temporary Full Skin (general)"] = "Activer les skins complets temporaires (général)",
    ["Enter Emoji symbol"] = "Saisir symbole emoji",
    ["Enter the Base64 text to decode"] = "Saisir le texte Base64 à décoder",
    ["Enter the hex string to convert"] = "Saisir la chaîne hexadécimale à convertir",
    ["Enter the maximum winning streak to be modified:"] = "Saisir la plus grande série de victoires à modifier :",
    ["Enter the text to convert to hex"] = "Saisir le texte à convertir en hexadécimal",
    ["Error: Decode failed, input must be string type."] = "Erreur : échec décodage, l'entrée doit être une chaîne de caractères.",
    ["Error: Decode failed, invalid base64 character."] = "Erreur : échec décodage, caractère Base64 invalide.",
    ["Error: Decode failed, invalid base64 length."] = "Erreur : échec décodage, longueur Base64 invalide.",
    ["Error: Encode failed, input must be string type."] = "Erreur : échec encodage, l'entrée doit être une chaîne de caractères.",
    ["Error: hexToStr failed, contains invalid hex character."] = "Erreur : hexToStr échoué, contient caractère hexadécimal invalide.",
    ["Error: hexToStr failed, hex string length invalid."] = "Erreur : hexToStr échoué, longueur chaîne hexadécimale invalide.",
    ["Error: hexToStr failed, input must be string type."] = "Erreur : hexToStr échoué, l'entrée doit être une chaîne de caractères.",
    ["Error: strToHex failed, input must be string type."] = "Erreur : strToHex échoué, l'entrée doit être une chaîne de caractères.",
    ["Exit"] = "Quitter",
    ["Failed to acquire memory address"] = "Échec récupération adresse mémoire",
    ["Failed to read the bundle file"] = "Échec lecture fichier bundle",
    ["Failed to read the bundle file: "] = "Échec lecture fichier bundle : ",
    ["Failed to read the source file"] = "Échec lecture fichier source",
    ["Failed to read the source file: "] = "Échec lecture fichier source : ",
    ["Failed to write the output file"] = "Échec écriture fichier de sortie",
    ["Failed to write the output file: "] = "Échec écriture fichier de sortie : ",
    ["Fake Vip Unlock Succes!"] = "Faux VIP débloqué avec succès !",
    ["Falling back to unobfuscated text"] = "Retour au texte non obfusqué",
    ["Field name obfuscation"] = "Obfuscation des noms de champs",
    ["Final output self-check failed"] = "Auto‑vérification de la sortie finale échouée",
    ["Final output self-check failed: "] = "Auto‑vérification de la sortie finale échouée : ",
    ["GUI Alert"] = "Alerte GUI",
    ["GUI Choice"] = "Choix GUI",
    ["GUI MultiChoice"] = "Choix multiple GUI",
    ["GUI Print"] = "Affichage GUI",
    ["GUI Prompt"] = "Invite de saisie GUI",
    ["GUI Toast"] = "Notification toast GUI",
    ["Gama Data Area 3"] = "Zone données jeu 3",
    ["Game Data Area 1"] = "Zone données jeu 1",
    ["Game Data Area 1\nPlease select a function"] = "Zone données jeu 1\nVeuillez sélectionner une fonction",
    ["Game Data Area 2"] = "Zone données jeu 2",
    ["Get Fake Vip"] = "Obtenir faux VIP",
    ["Get all info"] = "Obtenir toutes les informations",
    ["Github project link: "] = "Lien projet Github : ",
    ["Github project repository"] = "Dépôt projet Github",
    ["Have you already banned it?\n\nIf you have been banned,Please read this clause :\n\n1.You were not successfully unbanned on the server\n2.Without being banned, using this feature may result in your account being banned from the leaderboard, and it may also cause the adventure mode to not be star rated\n3.After using this feature, your account may not be able to connect to the internet"] = "Votre compte est‑il déjà banni ?\n\nSi vous êtes banni, lisez cette clause :\n\n1. Le serveur ne lèvera pas votre bannissement\n2. Si vous n'êtes pas banni, utiliser cette fonction peut bannir votre compte du classement et empêcher le mode aventure d'obtenir des étoiles\n3. Après utilisation de cette fonction, votre compte risque de ne plus pouvoir se connecter à internet",
    ["Hex to string"] = "Hexadécimal vers chaîne",
    ["Hexadecimal"] = "Hexadécimal",
    ["I have read this clause.And prepare to Activate it"] = "J'ai lu la clause et je suis prêt à activer la fonction",
    ["I haven't been banned yet.don't use this feature and exit"] = "Je ne suis pas encore banni, ne pas utiliser cette fonction et quitter",
    ["Invalid escape encoding"] = "Encodage d'échappement invalide",
    ["Invalid input"] = "Entrée invalide",
    ["Key name format not recognized"] = "Format nom de clé non reconnu",
    ["Lack of separator symbol between key and value"] = "Manque symbole séparateur entre clé et valeur",
    ["Missing comma between array entries"] = "Manque virgule entre entrées tableau",
    ["Missing comma between entries"] = "Manque virgule entre entrées",
    ["Missing content after the value"] = "Manque contenu après la valeur",
    ["Modified Success"] = "Modifié avec succès",
    ["Modify decorative_stymbol"] = "Modifier decorative_stymbol",
    ["Modify winning streak"] = "Modifier série de victoires",
    ["Module %s is missing its closing marker %s"] = "Le module %s manque le marqueur de fermeture %s",
    ["Modules: %d   Form: %s   Obfuscation: %s"] = "Modules : %d   Format : %s   Obfuscation : %s",
    ["No Results"] = "Aucun résultat",
    ["No __vfs entry was parsed, this does not look like a bundle produced by bundle.py"] = "Aucune entrée __vfs analysée, ce n'est pas un bundle généré par bundle.py",
    ["No file selected"] = "Aucun fichier sélectionné",
    ["No search results!"] = "Aucun résultat de recherche !",
    ["Note: repaired %d ]= ]= ]=] escapes"] = "Remarque : %d séquences d'échappement ]= ]= ]=] réparées",
    ["Note: repaired %d ]= ]=] escapes"] = "Remarque : %d séquences d'échappement ]= ]=] réparées",
    ["Notes:"] = "Remarques :",
    ["Number constant obfuscation"] = "Obfuscation constantes numériques",
    ["OK"] = "OK",
    ["Obfuscated output failed to compile, falling back to the original source: "] = "Sortie obfusquée impossible à compiler, retour au code source original : ",
    ["Offset Result"] = "Résultat décalage",
    ["Outer obfuscated text failed to compile: "] = "Texte obfusqué externe impossible à compiler : ",
    ["Outer shell dump failed"] = "Dump de la coque externe échoué",
    ["Outer shell dump failed: "] = "Dump de la coque externe échoué : ",
    ["Own Vehicle Tick \nPlease select a function"] = "Tick véhicule personnalisé\nVeuillez sélectionner une fonction",
    ["Own vehicle tick"] = "Tick véhicule personnalisé",
    ["Parsing failed"] = "Analyse échouée",
    ["Parsing failed: "] = "Analyse échouée : ",
    ["Payload encryption"] = "Chiffrement charge utile",
    ["Payload encryption wrapping failed"] = "Échec encapsulation chiffrement charge utile",
    ["Payload encryption wrapping failed: "] = "Échec encapsulation chiffrement charge utile : ",
    ["Please enter coin quantity"] = "Saisir quantité de pièces",
    ["Please enter price"] = "Saisir prix",
    ["Please enter vehicle tick"] = "Saisir tick véhicule",
    ["Please select a language"] = "Veuillez choisir une langue",
    ["Please select the switch option(_getFakeVipMenu)"] = "Veuillez choisir l'option interrupteur(_getFakeVipMenu)",
    ["Please select the switch option(_temporaryFullSkin)"] = "Veuillez choisir l'option interrupteur(_temporaryFullSkin)",
    ["Please select the switch option(_temporaryFullSkin)\n-- suitable for arm_v8a!"] = "Veuillez choisir l'option interrupteur(_temporaryFullSkin)\n-- compatible arm_v8a !",
    ["Pointer not found!"] = "Pointeur introuvable !",
    ["Read returned empty"] = "Lecture renvoyée vide",
    ["Remove the ban"] = "Lever le bannissement",
    ["Removed ban Success"] = "Bannissement levé avec succès",
    ["Result"] = "Résultat",
    ["Script syntax error"] = "Erreur syntaxe script",
    ["Script syntax error: "] = "Erreur syntaxe script : ",
    ["Select language"] = "Choisir langue",
    ["Select script file"] = "Sélectionner fichier script",
    ["Select script file (terminate the script to exit)"] = "Sélectionner fichier script (arrêter le script pour quitter)",
    ["Select the compile mode"] = "Choisir mode compilation",
    ["Select the obfuscation options"] = "Choisir options d'obfuscation",
    ["Select the script to be compiled"] = "Sélectionner script à compiler",
    ["Set vehicle tick to "] = "Définir tick véhicule sur ",
    ["Shop coin quantity"] = "Quantité pièces boutique",
    ["Source %s  ->  module bytecode %s  ->  final output %s"] = "Source %s  -> bytecode module %s  -> sortie finale %s",
    ["String constant obfuscation"] = "Obfuscation constantes chaîne",
    ["String missing closing quote"] = "La chaîne manque le guillemet de fermeture",
    ["String to hex"] = "Chaîne vers hexadécimal",
    ["Strip debug info (experimental)"] = "Supprimer infos débogage (expérimental)",
    ["Table structure is missing closing curly braces"] = "La structure table manque les accolades de fermeture",
    ["Temporary Full Skin Unlock Succes!"] = "Skins complets temporaires débloqués avec succès !",
    ["Temporary full skin"] = "Skins complets temporaires",
    ["The array structure is missing a closing square bracket"] = "La structure tableau manque le crochet de fermeture",
    ["The base address must not be greater than the address"] = "L'adresse de base ne doit pas dépasser l'adresse cible",
    ["The key name is missing a closing square bracket"] = "Le nom de clé manque le crochet de fermeture",
    ["The outer shell failed to compile"] = "Coque externe impossible à compiler",
    ["There is no record of the highest winning streak yet, so it cannot be modified"] = "Aucun enregistrement de plus grande série de victoires, modification impossible",
    ["Unable to read source file"] = "Impossible de lire fichier source",
    ["Unable to write to output file"] = "Impossible d'écrire dans fichier de sortie",
    ["Unrecognized numerical content"] = "Contenu numérique non reconnu",
    ["VFS compile finished: %d module(s) (%s)"] = "Compilation VFS terminée : %d module(s) (%s)",
    ["VFS mode (checked = compile every module inside the bundle / unchecked = basic mode, compile a single script)"] = "Mode VFS (coché = compiler tous modules du bundle / décoché = mode basique, compiler un seul script)",
    ["VFS mode: compile every module inside the bundle"] = "Mode VFS : compiler tous les modules du bundle",
    ["Warning: failed to strip debug info, this file keeps its debug section"] = "Avertissement : échec suppression infos débogage, fichier conserve sa section débogage",
    ["Warning: no start.lua inside the VFS, the original entry point cannot be resolved"] = "Avertissement : pas de start.lua dans VFS, point d'entrée original non résolu",
    ["[Basic mode] Source file: "] = "[Mode basique] Fichier source : ",
    ["[Obfuscation options] "] = "[Options obfuscation] ",
    ["[Rebirth:Macro]Welcome to Rebirth:Macro🥳"] = "[Rebirth:Macro]Bienvenue sur Rebirth:Macro🥳",
    ["[VFS mode] Bundle file: "] = "[Mode VFS] Fichier bundle : ",
    ["field names"] = "noms de champs",
    ["none"] = "aucun",
    ["numbers"] = "nombres",
    ["obfuscated"] = "obfusqué",
    ["obfuscated (outer shell fallback)"] = "obfusqué (repli coque externe)",
    ["outer shell: failed to strip debug info"] = "Coque externe : échec suppression infos débogage",
    ["payload encryption"] = "chiffrement charge utile",
    ["requireClass error!"] = "Erreur requireClass !",
    ["strings"] = "chaînes",
    ["strip debug"] = "supprimer débogage",
}
]=]

__vfs['src/configs/lang/ja_jp.lua'] = [=[
return {
    ["%d module(s) failed to compile:"] = "%d個のモジュールのコンパイルに失敗：",
    ["%s: failed to strip debug info"] = "%s：デバッグ情報の削除に失敗",
    ["%s: obfuscation fallback"] = "%s：難読化処理フォールバック",
    ["Address"] = "アドレス",
    ["Are you sure you want to exit Re: Macro? \", \"Yes, I'm sure I'm quitting\", \"Back main menu"] = "Re: Macroを終了しますか？\",\"はい、終了します\",\"メインメニューに戻る",
    ["Back"] = "戻る",
    ["Back Debug Menu"] = "デバッグメニューに戻る",
    ["Base address"] = "ベースアドレス",
    ["Base address offset calculation"] = "ベースアドレスオフセット計算",
    ["Base64 decode"] = "Base64デコード",
    ["Base64 encode"] = "Base64エンコード",
    ["Basic mode: compile a single script"] = "基本モード：単一スクリプトをコンパイル",
    ["Bytecode self-check failed"] = "バイトコード自己チェック失敗",
    ["Bytecode self-check failed: "] = "バイトコード自己チェック失敗：",
    ["Compilation completed -> "] = "コンパイル完了 -> ",
    ["Compile Script Tool"] = "スクリプトコンパイルツール",
    ["Compile Script Tool (plus)"] = "スクリプトコンパイルツール(plus)",
    ["Compile finished -> "] = "コンパイル完了 -> ",
    ["Compile finished -> %s  (%s -> %s)"] = "コンパイル完了 -> %s  (%s -> %s)",
    ["Compile finished: "] = "コンパイル完了：",
    ["Copied!"] = "コピー完了！",
    ["Copy"] = "コピー",
    ["Copy Decimal"] = "10進数をコピー",
    ["Copy Hexadecimal"] = "16進数をコピー",
    ["Cup Modification Area"] = "トロフィー編集領域",
    ["Custom vehicle tick"] = "カスタム乗り物ティック",
    ["Debug Area"] = "デバッグ領域",
    ["Debugging Hook decorative_stymbol menu"] = "デバッグフック decorative_stymbolメニュー",
    ["Decimal"] = "10進数",
    ["Disable Fake Vip"] = "偽VIPを無効化",
    ["Disable Temporary Full Skin"] = "一時フルスキンを無効化",
    ["Disable Temporary Full Skin (general)"] = "一時フルスキンを無効化(汎用)",
    ["Disable Temporary Full Skin!"] = "一時フルスキンを無効化！",
    ["Enable Fake Vip"] = "偽VIPを有効化",
    ["Enable Temporary Full Skin"] = "一時フルスキンを有効化",
    ["Enable Temporary Full Skin (general)"] = "一時フルスキンを有効化(汎用)",
    ["Enter Emoji symbol"] = "絵文字を入力",
    ["Enter the Base64 text to decode"] = "デコードするBase64テキストを入力",
    ["Enter the hex string to convert"] = "変換する16進数文字列を入力",
    ["Enter the maximum winning streak to be modified:"] = "編集する最大連勝数を入力：",
    ["Enter the text to convert to hex"] = "16進数に変換するテキストを入力",
    ["Error: Decode failed, input must be string type."] = "エラー：デコード失敗、入力は文字列型である必要があります。",
    ["Error: Decode failed, invalid base64 character."] = "エラー：デコード失敗、無効なBase64文字が含まれます。",
    ["Error: Decode failed, invalid base64 length."] = "エラー：デコード失敗、Base64の長さが不正です。",
    ["Error: Encode failed, input must be string type."] = "エラー：エンコード失敗、入力は文字列型である必要があります。",
    ["Error: hexToStr failed, contains invalid hex character."] = "エラー：hexToStr失敗、無効な16進文字が含まれます。",
    ["Error: hexToStr failed, hex string length invalid."] = "エラー：hexToStr失敗、16進文字列の長さが不正です。",
    ["Error: hexToStr failed, input must be string type."] = "エラー：hexToStr失敗、入力は文字列型である必要があります。",
    ["Error: strToHex failed, input must be string type."] = "エラー：strToHex失敗、入力は文字列型である必要があります。",
    ["Exit"] = "終了",
    ["Failed to acquire memory address"] = "メモリアドレス取得失敗",
    ["Failed to read the bundle file"] = "バンドルファイル読み取り失敗",
    ["Failed to read the bundle file: "] = "バンドルファイル読み取り失敗：",
    ["Failed to read the source file"] = "ソースファイル読み取り失敗",
    ["Failed to read the source file: "] = "ソースファイル読み取り失敗：",
    ["Failed to write the output file"] = "出力ファイル書き込み失敗",
    ["Failed to write the output file: "] = "出力ファイル書き込み失敗：",
    ["Fake Vip Unlock Succes!"] = "偽VIP解除成功！",
    ["Falling back to unobfuscated text"] = "難読化前のテキストにフォールバック",
    ["Field name obfuscation"] = "フィールド名難読化",
    ["Final output self-check failed"] = "最終出力自己チェック失敗",
    ["Final output self-check failed: "] = "最終出力自己チェック失敗：",
    ["GUI Alert"] = "GUIアラート",
    ["GUI Choice"] = "GUI選択",
    ["GUI MultiChoice"] = "GUI複数選択",
    ["GUI Print"] = "GUI出力",
    ["GUI Prompt"] = "GUI入力ダイアログ",
    ["GUI Toast"] = "GUIトースト通知",
    ["Gama Data Area 3"] = "ゲームデータ領域3",
    ["Game Data Area 1"] = "ゲームデータ領域1",
    ["Game Data Area 1\nPlease select a function"] = "ゲームデータ領域1\n機能を選択してください",
    ["Game Data Area 2"] = "ゲームデータ領域2",
    ["Get Fake Vip"] = "偽VIPを取得",
    ["Get all info"] = "全情報を取得",
    ["Github project link: "] = "Githubプロジェクトリンク：",
    ["Github project repository"] = "Githubプロジェクトリポジトリ",
    ["Have you already banned it?\n\nIf you have been banned,Please read this clause :\n\n1.You were not successfully unbanned on the server\n2.Without being banned, using this feature may result in your account being banned from the leaderboard, and it may also cause the adventure mode to not be star rated\n3.After using this feature, your account may not be able to connect to the internet"] = "アカウントはBANされていますか？\n\nBAN済みの場合、下記条項をお読みください：\n\n1.サーバー側でBAN解除は行われません\n2.BANされていない状態でこの機能を使うとランキングからBANされたり、アドベンチャーモードで星評価が得られなくなる可能性があります\n3.この機能使用後、アカウントがネットワークに接続できなくなる場合があります",
    ["Hex to string"] = "16進数→文字列",
    ["Hexadecimal"] = "16進数",
    ["I have read this clause.And prepare to Activate it"] = "条項を読み、機能を有効化します",
    ["I haven't been banned yet.don't use this feature and exit"] = "BANされていないので、この機能を使わず終了します",
    ["Invalid escape encoding"] = "不正なエスケープエンコード",
    ["Invalid input"] = "入力が不正",
    ["Key name format not recognized"] = "キー名のフォーマットを認識できません",
    ["Lack of separator symbol between key and value"] = "キーと値の間に区切り記号がありません",
    ["Missing comma between array entries"] = "配列要素の間にカンマがありません",
    ["Missing comma between entries"] = "項目の間にカンマがありません",
    ["Missing content after the value"] = "値の後ろに内容がありません",
    ["Modified Success"] = "変更完了",
    ["Modify decorative_stymbol"] = "decorative_stymbolを編集",
    ["Modify winning streak"] = "連勝記録を編集",
    ["Module %s is missing its closing marker %s"] = "モジュール%sに終了マーカー%sがありません",
    ["Modules: %d   Form: %s   Obfuscation: %s"] = "モジュール数：%d   形式：%s   難読化：%s",
    ["No Results"] = "結果なし",
    ["No __vfs entry was parsed, this does not look like a bundle produced by bundle.py"] = "__vfsエントリが解析されませんでした。bundle.pyが出力したバンドルではないようです",
    ["No file selected"] = "ファイル未選択",
    ["No search results!"] = "検索結果なし！",
    ["Note: repaired %d ]= ]= ]=] escapes"] = "備考：%d個の ]= ]= ]=] エスケープを修復",
    ["Note: repaired %d ]= ]=] escapes"] = "備考：%d個の ]= ]=] エスケープを修復",
    ["Notes:"] = "備考：",
    ["Number constant obfuscation"] = "数値定数難読化",
    ["OK"] = "OK",
    ["Obfuscated output failed to compile, falling back to the original source: "] = "難読化出力のコンパイル失敗、元のソースにフォールバック：",
    ["Offset Result"] = "オフセット結果",
    ["Outer obfuscated text failed to compile: "] = "外側難読化テキストのコンパイル失敗：",
    ["Outer shell dump failed"] = "外側シェルダンプ失敗",
    ["Outer shell dump failed: "] = "外側シェルダンプ失敗：",
    ["Own Vehicle Tick \nPlease select a function"] = "カスタム乗り物ティック\n機能を選択してください",
    ["Own vehicle tick"] = "カスタム乗り物ティック",
    ["Parsing failed"] = "解析失敗",
    ["Parsing failed: "] = "解析失敗：",
    ["Payload encryption"] = "ペイロード暗号化",
    ["Payload encryption wrapping failed"] = "ペイロード暗号化ラップ処理失敗",
    ["Payload encryption wrapping failed: "] = "ペイロード暗号化ラップ処理失敗：",
    ["Please enter coin quantity"] = "コイン数を入力してください",
    ["Please enter price"] = "価格を入力してください",
    ["Please enter vehicle tick"] = "乗り物ティック値を入力してください",
    ["Please select a language"] = "言語を選択してください",
    ["Please select the switch option(_getFakeVipMenu)"] = "スイッチオプションを選択(_getFakeVipMenu)",
    ["Please select the switch option(_temporaryFullSkin)"] = "スイッチオプションを選択(_temporaryFullSkin)",
    ["Please select the switch option(_temporaryFullSkin)\n-- suitable for arm_v8a!"] = "スイッチオプションを選択(_temporaryFullSkin)\n-- arm_v8a対応！",
    ["Pointer not found!"] = "ポインタが見つかりません！",
    ["Read returned empty"] = "読み取り結果が空です",
    ["Remove the ban"] = "BAN解除",
    ["Removed ban Success"] = "BAN解除完了",
    ["Result"] = "結果",
    ["Script syntax error"] = "スクリプト構文エラー",
    ["Script syntax error: "] = "スクリプト構文エラー：",
    ["Select language"] = "言語選択",
    ["Select script file"] = "スクリプトファイル選択",
    ["Select script file (terminate the script to exit)"] = "スクリプトファイル選択（スクリプト終了で抜ける）",
    ["Select the compile mode"] = "コンパイルモード選択",
    ["Select the obfuscation options"] = "難読化オプション選択",
    ["Select the script to be compiled"] = "コンパイルするスクリプトを選択",
    ["Set vehicle tick to "] = "乗り物ティックを に設定 ",
    ["Shop coin quantity"] = "ショップコイン数",
    ["Source %s  ->  module bytecode %s  ->  final output %s"] = "ソース %s →モジュールバイトコード %s →最終出力 %s",
    ["String constant obfuscation"] = "文字列定数難読化",
    ["String missing closing quote"] = "文字列に終了引用符がありません",
    ["String to hex"] = "文字列→16進数",
    ["Strip debug info (experimental)"] = "デバッグ情報削除（実験的機能）",
    ["Table structure is missing closing curly braces"] = "テーブル構造に閉じ波括弧がありません",
    ["Temporary Full Skin Unlock Succes!"] = "一時フルスキン解除成功！",
    ["Temporary full skin"] = "一時フルスキン",
    ["The array structure is missing a closing square bracket"] = "配列構造に閉じ角括弧がありません",
    ["The base address must not be greater than the address"] = "ベースアドレスは対象アドレスより大きくできません",
    ["The key name is missing a closing square bracket"] = "キー名に閉じ角括弧がありません",
    ["The outer shell failed to compile"] = "外側シェルのコンパイル失敗",
    ["There is no record of the highest winning streak yet, so it cannot be modified"] = "最大連勝の記録が存在しないため編集できません",
    ["Unable to read source file"] = "ソースファイルを読み取れません",
    ["Unable to write to output file"] = "出力ファイルに書き込めません",
    ["Unrecognized numerical content"] = "認識できない数値内容",
    ["VFS compile finished: %d module(s) (%s)"] = "VFSコンパイル完了：%d個のモジュール (%s)",
    ["VFS mode (checked = compile every module inside the bundle / unchecked = basic mode, compile a single script)"] = "VFSモード（チェック＝バンドル内全モジュールコンパイル / 未チェック＝基本モード、単一スクリプトコンパイル）",
    ["VFS mode: compile every module inside the bundle"] = "VFSモード：バンドル内の全モジュールをコンパイル",
    ["Warning: failed to strip debug info, this file keeps its debug section"] = "警告：デバッグ情報削除失敗、ファイルはデバッグセクションを保持します",
    ["Warning: no start.lua inside the VFS, the original entry point cannot be resolved"] = "警告：VFS内にstart.luaが存在しないため元のエントリーポイントを解決できません",
    ["[Basic mode] Source file: "] = "[基本モード] ソースファイル：",
    ["[Obfuscation options] "] = "[難読化オプション] ",
    ["[Rebirth:Macro]Welcome to Rebirth:Macro🥳"] = "[Rebirth:Macro]Rebirth:Macroへようこそ🥳",
    ["[VFS mode] Bundle file: "] = "[VFSモード] バンドルファイル：",
    ["field names"] = "フィールド名",
    ["none"] = "なし",
    ["numbers"] = "数値",
    ["obfuscated"] = "難読化済み",
    ["obfuscated (outer shell fallback)"] = "難読化済み（外側シェルフォールバック）",
    ["outer shell: failed to strip debug info"] = "外側シェル：デバッグ情報削除失敗",
    ["payload encryption"] = "ペイロード暗号化",
    ["requireClass error!"] = "requireClassエラー！",
    ["strings"] = "文字列",
    ["strip debug"] = "デバッグ削除",
}
]=]

__vfs['src/configs/lang/ko_kr.lua'] = [=[
return {
    ["%d module(s) failed to compile:"] = "%d개 모듈 컴파일 실패:",
    ["%s: failed to strip debug info"] = "%s: 디버그 정보 제거 실패",
    ["%s: obfuscation fallback"] = "%s: 난독화 폴백",
    ["Address"] = "주소",
    ["Are you sure you want to exit Re: Macro? \", \"Yes, I'm sure I'm quitting\", \"Back main menu"] = "Re: Macro를 종료하시겠습니까?\",\"네, 종료합니다\",\"메인 메뉴로 돌아가기",
    ["Back"] = "뒤로",
    ["Back Debug Menu"] = "디버그 메뉴로 돌아가기",
    ["Base address"] = "기본 주소",
    ["Base address offset calculation"] = "기본 주소 오프셋 계산",
    ["Base64 decode"] = "Base64 디코드",
    ["Base64 encode"] = "Base64 인코드",
    ["Basic mode: compile a single script"] = "기본 모드: 단일 스크립트 컴파일",
    ["Bytecode self-check failed"] = "바이트코드 자가 검사 실패",
    ["Bytecode self-check failed: "] = "바이트코드 자가 검사 실패: ",
    ["Compilation completed -> "] = "컴파일 완료 -> ",
    ["Compile Script Tool"] = "스크립트 컴파일 도구",
    ["Compile Script Tool (plus)"] = "스크립트 컴파일 도구(플러스)",
    ["Compile finished -> "] = "컴파일 완료 -> ",
    ["Compile finished -> %s  (%s -> %s)"] = "컴파일 완료 -> %s  (%s -> %s)",
    ["Compile finished: "] = "컴파일 완료: ",
    ["Copied!"] = "복사됨!",
    ["Copy"] = "복사",
    ["Copy Decimal"] = "10진수 복사",
    ["Copy Hexadecimal"] = "16진수 복사",
    ["Cup Modification Area"] = "트로피 수정 영역",
    ["Custom vehicle tick"] = "사용자 정의 차량 틱",
    ["Debug Area"] = "디버그 영역",
    ["Debugging Hook decorative_stymbol menu"] = "디버깅 훅 decorative_stymbol 메뉴",
    ["Decimal"] = "10진수",
    ["Disable Fake Vip"] = "가짜 VIP 비활성화",
    ["Disable Temporary Full Skin"] = "임시 전체 스킨 비활성화",
    ["Disable Temporary Full Skin (general)"] = "임시 전체 스킨 비활성화(일반)",
    ["Disable Temporary Full Skin!"] = "임시 전체 스킨 비활성화!",
    ["Enable Fake Vip"] = "가짜 VIP 활성화",
    ["Enable Temporary Full Skin"] = "임시 전체 스킨 활성화",
    ["Enable Temporary Full Skin (general)"] = "임시 전체 스킨 활성화(일반)",
    ["Enter Emoji symbol"] = "이모지 기호 입력",
    ["Enter the Base64 text to decode"] = "디코딩할 Base64 텍스트 입력",
    ["Enter the hex string to convert"] = "변환할 16진수 문자열 입력",
    ["Enter the maximum winning streak to be modified:"] = "수정할 최대 연승 입력:",
    ["Enter the text to convert to hex"] = "16진수로 변환할 텍스트 입력",
    ["Error: Decode failed, input must be string type."] = "오류: 디코드 실패, 입력은 문자열 타입이어야 합니다.",
    ["Error: Decode failed, invalid base64 character."] = "오류: 디코드 실패, 유효하지 않은 Base64 문자입니다.",
    ["Error: Decode failed, invalid base64 length."] = "오류: 디코드 실패, Base64 길이가 유효하지 않습니다.",
    ["Error: Encode failed, input must be string type."] = "오류: 인코드 실패, 입력은 문자열 타입이어야 합니다.",
    ["Error: hexToStr failed, contains invalid hex character."] = "오류: hexToStr 실패, 유효하지 않은 16진수 문자가 포함됨.",
    ["Error: hexToStr failed, hex string length invalid."] = "오류: hexToStr 실패, 16진수 문자열 길이가 유효하지 않음.",
    ["Error: hexToStr failed, input must be string type."] = "오류: hexToStr 실패, 입력은 문자열 타입이어야 합니다.",
    ["Error: strToHex failed, input must be string type."] = "오류: strToHex 실패, 입력은 문자열 타입이어야 합니다.",
    ["Exit"] = "종료",
    ["Failed to acquire memory address"] = "메모리 주소 획득 실패",
    ["Failed to read the bundle file"] = "번들 파일 읽기 실패",
    ["Failed to read the bundle file: "] = "번들 파일 읽기 실패: ",
    ["Failed to read the source file"] = "소스 파일 읽기 실패",
    ["Failed to read the source file: "] = "소스 파일 읽기 실패: ",
    ["Failed to write the output file"] = "출력 파일 쓰기 실패",
    ["Failed to write the output file: "] = "출력 파일 쓰기 실패: ",
    ["Fake Vip Unlock Succes!"] = "가짜 VIP 잠금 해제 성공!",
    ["Falling back to unobfuscated text"] = "난독화되지 않은 텍스트로 폴백",
    ["Field name obfuscation"] = "필드 이름 난독화",
    ["Final output self-check failed"] = "최종 출력 자가 검사 실패",
    ["Final output self-check failed: "] = "최종 출력 자가 검사 실패: ",
    ["GUI Alert"] = "GUI 경고",
    ["GUI Choice"] = "GUI 선택",
    ["GUI MultiChoice"] = "GUI 다중 선택",
    ["GUI Print"] = "GUI 출력",
    ["GUI Prompt"] = "GUI 입력 프롬프트",
    ["GUI Toast"] = "GUI 토스트 알림",
    ["Gama Data Area 3"] = "게임 데이터 영역3",
    ["Game Data Area 1"] = "게임 데이터 영역1",
    ["Game Data Area 1\nPlease select a function"] = "게임 데이터 영역1\n기능을 선택하세요",
    ["Game Data Area 2"] = "게임 데이터 영역2",
    ["Get Fake Vip"] = "가짜 VIP 가져오기",
    ["Get all info"] = "모든 정보 가져오기",
    ["Github project link: "] = "Github 프로젝트 링크: ",
    ["Github project repository"] = "Github 프로젝트 저장소",
    ["Have you already banned it?\n\nIf you have been banned,Please read this clause :\n\n1.You were not successfully unbanned on the server\n2.Without being banned, using this feature may result in your account being banned from the leaderboard, and it may also cause the adventure mode to not be star rated\n3.After using this feature, your account may not be able to connect to the internet"] = "계정이 이미 밴 처리되었나요?\n\n밴되었다면 이 조항을 읽어주세요:\n\n1.서버 측에서 밴을 해제해주지 않습니다\n2.밴되지 않은 상태에서 이 기능 사용 시 리더보드에서 밴되거나 모험 모드에서 별점을 받지 못할 수 있습니다\n3.이 기능 사용 후 계정이 인터넷에 연결되지 않을 수 있습니다",
    ["Hex to string"] = "16진수 → 문자열",
    ["Hexadecimal"] = "16진수",
    ["I have read this clause.And prepare to Activate it"] = "조항을 읽었으며 기능을 활성화합니다",
    ["I haven't been banned yet.don't use this feature and exit"] = "아직 밴되지 않았으므로 이 기능을 사용하지 않고 종료합니다",
    ["Invalid escape encoding"] = "유효하지 않은 이스케이프 인코딩",
    ["Invalid input"] = "입력 유효하지 않음",
    ["Key name format not recognized"] = "키 이름 형식을 인식할 수 없음",
    ["Lack of separator symbol between key and value"] = "키‑값 사이 구분 기호 누락",
    ["Missing comma between array entries"] = "배열 항목 사이 쉼표 누락",
    ["Missing comma between entries"] = "항목 사이 쉼표 누락",
    ["Missing content after the value"] = "값 뒤 내용 누락",
    ["Modified Success"] = "수정 성공",
    ["Modify decorative_stymbol"] = "decorative_stymbol 수정",
    ["Modify winning streak"] = "연승 기록 수정",
    ["Module %s is missing its closing marker %s"] = "모듈 %s에 닫기 마커 %s가 누락됨",
    ["Modules: %d   Form: %s   Obfuscation: %s"] = "모듈: %d   형식: %s   난독화: %s",
    ["No Results"] = "결과 없음",
    ["No __vfs entry was parsed, this does not look like a bundle produced by bundle.py"] = "__vfs 항목이 파싱되지 않았습니다. bundle.py로 생성한 번들이 아닙니다",
    ["No file selected"] = "선택된 파일 없음",
    ["No search results!"] = "검색 결과 없음!",
    ["Note: repaired %d ]= ]= ]=] escapes"] = "참고: %d개의 ]= ]= ]=] 이스케이프 수리됨",
    ["Note: repaired %d ]= ]=] escapes"] = "참고: %d개의 ]= ]=] 이스케이프 수리됨",
    ["Notes:"] = "참고:",
    ["Number constant obfuscation"] = "숫자 상수 난독화",
    ["OK"] = "확인",
    ["Obfuscated output failed to compile, falling back to the original source: "] = "난독화 출력 컴파일 실패, 원본 소스로 폴백: ",
    ["Offset Result"] = "오프셋 결과",
    ["Outer obfuscated text failed to compile: "] = "외부 난독화 텍스트 컴파일 실패: ",
    ["Outer shell dump failed"] = "외부 쉘 덤프 실패",
    ["Outer shell dump failed: "] = "외부 쉘 덤프 실패: ",
    ["Own Vehicle Tick \nPlease select a function"] = "사용자 정의 차량 틱\n기능을 선택하세요",
    ["Own vehicle tick"] = "사용자 정의 차량 틱",
    ["Parsing failed"] = "파싱 실패",
    ["Parsing failed: "] = "파싱 실패: ",
    ["Payload encryption"] = "페이로드 암호화",
    ["Payload encryption wrapping failed"] = "페이로드 암호화 래핑 실패",
    ["Payload encryption wrapping failed: "] = "페이로드 암호화 래핑 실패: ",
    ["Please enter coin quantity"] = "코인 수량 입력",
    ["Please enter price"] = "가격 입력",
    ["Please enter vehicle tick"] = "차량 틱 값 입력",
    ["Please select a language"] = "언어를 선택하세요",
    ["Please select the switch option(_getFakeVipMenu)"] = "스위치 옵션 선택(_getFakeVipMenu)",
    ["Please select the switch option(_temporaryFullSkin)"] = "스위치 옵션 선택(_temporaryFullSkin)",
    ["Please select the switch option(_temporaryFullSkin)\n-- suitable for arm_v8a!"] = "스위치 옵션 선택(_temporaryFullSkin)\n-- arm_v8a 아키텍처 지원!",
    ["Pointer not found!"] = "포인터를 찾을 수 없음!",
    ["Read returned empty"] = "읽기 결과가 비어있음",
    ["Remove the ban"] = "밴 해제",
    ["Removed ban Success"] = "밴 해제 성공",
    ["Result"] = "결과",
    ["Script syntax error"] = "스크립트 구문 오류",
    ["Script syntax error: "] = "스크립트 구문 오류: ",
    ["Select language"] = "언어 선택",
    ["Select script file"] = "스크립트 파일 선택",
    ["Select script file (terminate the script to exit)"] = "스크립트 파일 선택(스크립트 종료로 나가기)",
    ["Select the compile mode"] = "컴파일 모드 선택",
    ["Select the obfuscation options"] = "난독화 옵션 선택",
    ["Select the script to be compiled"] = "컴파일할 스크립트 선택",
    ["Set vehicle tick to "] = "차량 틱 값을 다음으로 설정: ",
    ["Shop coin quantity"] = "상점 코인 수량",
    ["Source %s  ->  module bytecode %s  ->  final output %s"] = "소스 %s → 모듈 바이트코드 %s → 최종 출력 %s",
    ["String constant obfuscation"] = "문자열 상수 난독화",
    ["String missing closing quote"] = "문자열에 닫는 따옴표 누락",
    ["String to hex"] = "문자열 → 16진수",
    ["Strip debug info (experimental)"] = "디버그 정보 제거(실험 기능)",
    ["Table structure is missing closing curly braces"] = "테이블 구조에 닫는 중괄호 누락",
    ["Temporary Full Skin Unlock Succes!"] = "임시 전체 스킨 잠금 해제 성공!",
    ["Temporary full skin"] = "임시 전체 스킨",
    ["The array structure is missing a closing square bracket"] = "배열 구조에 닫는 대괄호 누락",
    ["The base address must not be greater than the address"] = "기본 주소는 대상 주소보다 클 수 없습니다",
    ["The key name is missing a closing square bracket"] = "키 이름에 닫는 대괄호 누락",
    ["The outer shell failed to compile"] = "외부 쉘 컴파일 실패",
    ["There is no record of the highest winning streak yet, so it cannot be modified"] = "최대 연승 기록이 없어 수정할 수 없습니다",
    ["Unable to read source file"] = "소스 파일을 읽을 수 없음",
    ["Unable to write to output file"] = "출력 파일에 쓸 수 없음",
    ["Unrecognized numerical content"] = "인식 불가능한 숫자 내용",
    ["VFS compile finished: %d module(s) (%s)"] = "VFS 컴파일 완료: %d개 모듈 (%s)",
    ["VFS mode (checked = compile every module inside the bundle / unchecked = basic mode, compile a single script)"] = "VFS 모드(체크=번들 내 모든 모듈 컴파일 / 체크해제=기본모드, 단일 스크립트 컴파일)",
    ["VFS mode: compile every module inside the bundle"] = "VFS 모드: 번들 내 모든 모듈 컴파일",
    ["Warning: failed to strip debug info, this file keeps its debug section"] = "경고: 디버그 정보 제거 실패, 파일이 디버그 섹션을 유지합니다",
    ["Warning: no start.lua inside the VFS, the original entry point cannot be resolved"] = "경고: VFS 내 start.lua가 없어 원래 진입점을 해석할 수 없음",
    ["[Basic mode] Source file: "] = "[기본 모드] 소스 파일: ",
    ["[Obfuscation options] "] = "[난독화 옵션] ",
    ["[Rebirth:Macro]Welcome to Rebirth:Macro🥳"] = "[Rebirth:Macro]Rebirth:Macro에 오신 것을 환영합니다🥳",
    ["[VFS mode] Bundle file: "] = "[VFS 모드] 번들 파일: ",
    ["field names"] = "필드 이름",
    ["none"] = "없음",
    ["numbers"] = "숫자",
    ["obfuscated"] = "난독화됨",
    ["obfuscated (outer shell fallback)"] = "난독화됨(외부 쉘 폴백)",
    ["outer shell: failed to strip debug info"] = "외부 쉘: 디버그 정보 제거 실패",
    ["payload encryption"] = "페이로드 암호화",
    ["requireClass error!"] = "requireClass 오류!",
    ["strings"] = "문자열",
    ["strip debug"] = "디버그 제거",
}
]=]

__vfs['src/configs/lang/ru_ru.lua'] = [=[
return {
    ["%d module(s) failed to compile:"] = "Не удалось скомпилировать %d модуль(ей):",
    ["%s: failed to strip debug info"] = "%s: не удалось удалить отладочную информацию",
    ["%s: obfuscation fallback"] = "%s: откат обфускации",
    ["Address"] = "Адрес",
    ["Are you sure you want to exit Re: Macro? \", \"Yes, I'm sure I'm quitting\", \"Back main menu"] = "Вы действительно хотите выйти из Re: Macro?\",\"Да, я уверен, что выхожу\",\"Вернуться в главное меню",
    ["Back"] = "Назад",
    ["Back Debug Menu"] = "Вернуться в меню отладки",
    ["Base address"] = "Базовый адрес",
    ["Base address offset calculation"] = "Вычисление смещения базового адреса",
    ["Base64 decode"] = "Декодировать Base64",
    ["Base64 encode"] = "Кодировать Base64",
    ["Basic mode: compile a single script"] = "Базовый режим: скомпилировать один скрипт",
    ["Bytecode self-check failed"] = "Самопроверка байт‑кода не удалась",
    ["Bytecode self-check failed: "] = "Самопроверка байт‑кода не удалась: ",
    ["Compilation completed -> "] = "Компиляция завершена -> ",
    ["Compile Script Tool"] = "Инструмент компиляции скриптов",
    ["Compile Script Tool (plus)"] = "Инструмент компиляции скриптов (plus)",
    ["Compile finished -> "] = "Компиляция завершена -> ",
    ["Compile finished -> %s  (%s -> %s)"] = "Компиляция завершена -> %s  (%s -> %s)",
    ["Compile finished: "] = "Компиляция завершена: ",
    ["Copied!"] = "Скопировано!",
    ["Copy"] = "Копировать",
    ["Copy Decimal"] = "Копировать десятичное",
    ["Copy Hexadecimal"] = "Копировать шестнадцатеричное",
    ["Cup Modification Area"] = "Область изменения трофеев",
    ["Custom vehicle tick"] = "Пользовательский тик транспорта",
    ["Debug Area"] = "Область отладки",
    ["Debugging Hook decorative_stymbol menu"] = "Меню отладочного хука decorative_stymbol",
    ["Decimal"] = "Десятичный",
    ["Disable Fake Vip"] = "Отключить фальшивый VIP",
    ["Disable Temporary Full Skin"] = "Отключить временные полные скины",
    ["Disable Temporary Full Skin (general)"] = "Отключить временные полные скины (общий)",
    ["Disable Temporary Full Skin!"] = "Отключить временные полные скины!",
    ["Enable Fake Vip"] = "Включить фальшивый VIP",
    ["Enable Temporary Full Skin"] = "Включить временные полные скины",
    ["Enable Temporary Full Skin (general)"] = "Включить временные полные скины (общий)",
    ["Enter Emoji symbol"] = "Введите символ эмодзи",
    ["Enter the Base64 text to decode"] = "Введите текст Base64 для декодирования",
    ["Enter the hex string to convert"] = "Введите шестнадцатеричную строку для преобразования",
    ["Enter the maximum winning streak to be modified:"] = "Введите максимальную серию побед для изменения:",
    ["Enter the text to convert to hex"] = "Введите текст для преобразования в шестнадцатеричный формат",
    ["Error: Decode failed, input must be string type."] = "Ошибка: сбой декодирования, вход должен быть строкой.",
    ["Error: Decode failed, invalid base64 character."] = "Ошибка: сбой декодирования, недопустимый символ Base64.",
    ["Error: Decode failed, invalid base64 length."] = "Ошибка: сбой декодирования, недопустимая длина Base64.",
    ["Error: Encode failed, input must be string type."] = "Ошибка: сбой кодирования, вход должен быть строкой.",
    ["Error: hexToStr failed, contains invalid hex character."] = "Ошибка: hexToStr не удался, содержит недопустимый шестнадцатеричный символ.",
    ["Error: hexToStr failed, hex string length invalid."] = "Ошибка: hexToStr не удался, недопустимая длина шестнадцатеричной строки.",
    ["Error: hexToStr failed, input must be string type."] = "Ошибка: hexToStr не удался, вход должен быть строкой.",
    ["Error: strToHex failed, input must be string type."] = "Ошибка: strToHex не удался, вход должен быть строкой.",
    ["Exit"] = "Выход",
    ["Failed to acquire memory address"] = "Не удалось получить адрес памяти",
    ["Failed to read the bundle file"] = "Не удалось прочитать файл‑пакет",
    ["Failed to read the bundle file: "] = "Не удалось прочитать файл‑пакет: ",
    ["Failed to read the source file"] = "Не удалось прочитать исходный файл",
    ["Failed to read the source file: "] = "Не удалось прочитать исходный файл: ",
    ["Failed to write the output file"] = "Не удалось записать выходной файл",
    ["Failed to write the output file: "] = "Не удалось записать выходной файл: ",
    ["Fake Vip Unlock Succes!"] = "Фальшивый VIP успешно разблокирован!",
    ["Falling back to unobfuscated text"] = "Откат к необфусцированному тексту",
    ["Field name obfuscation"] = "Обфускация имен полей",
    ["Final output self-check failed"] = "Самопроверка итогового вывода не удалась",
    ["Final output self-check failed: "] = "Самопроверка итогового вывода не удалась: ",
    ["GUI Alert"] = "Оповещение GUI",
    ["GUI Choice"] = "Выбор GUI",
    ["GUI MultiChoice"] = "Множественный выбор GUI",
    ["GUI Print"] = "Вывод GUI",
    ["GUI Prompt"] = "Запрос ввода GUI",
    ["GUI Toast"] = "Всплывающее уведомление GUI",
    ["Gama Data Area 3"] = "Область игровых данных 3",
    ["Game Data Area 1"] = "Область игровых данных 1",
    ["Game Data Area 1\nPlease select a function"] = "Область игровых данных 1\nВыберите функцию",
    ["Game Data Area 2"] = "Область игровых данных 2",
    ["Get Fake Vip"] = "Получить фальшивый VIP",
    ["Get all info"] = "Получить всю информацию",
    ["Github project link: "] = "Ссылка на проект Github: ",
    ["Github project repository"] = "Репозиторий проекта Github",
    ["Have you already banned it?\n\nIf you have been banned,Please read this clause :\n\n1.You were not successfully unbanned on the server\n2.Without being banned, using this feature may result in your account being banned from the leaderboard, and it may also cause the adventure mode to not be star rated\n3.After using this feature, your account may not be able to connect to the internet"] = "Ваш аккаунт уже заблокирован?\n\nЕсли вы заблокированы, прочитайте это условие:\n\n1. Сервер не снимет вашу блокировку\n2. Если аккаунт не заблокирован, использование этой функции может привести к блокировке в таблице рекордов, а также к отсутствию звёзд в приключенческом режиме\n3. После использования этой функции аккаунт может потерять подключение к интернету",
    ["Hex to string"] = "Шестнадцатеричный → строка",
    ["Hexadecimal"] = "Шестнадцатеричный",
    ["I have read this clause.And prepare to Activate it"] = "Я прочитал условие и готов активировать функцию",
    ["I haven't been banned yet.don't use this feature and exit"] = "Аккаунт не заблокирован, не использовать функцию и выйти",
    ["Invalid escape encoding"] = "Недопустимая кодировка экранирования",
    ["Invalid input"] = "Недопустимый ввод",
    ["Key name format not recognized"] = "Формат имени ключа не распознан",
    ["Lack of separator symbol between key and value"] = "Отсутствует разделитель между ключом и значением",
    ["Missing comma between array entries"] = "Отсутствует запятая между элементами массива",
    ["Missing comma between entries"] = "Отсутствует запятая между записями",
    ["Missing content after the value"] = "Отсутствует контент после значения",
    ["Modified Success"] = "Изменение выполнено успешно",
    ["Modify decorative_stymbol"] = "Изменить decorative_stymbol",
    ["Modify winning streak"] = "Изменить серию побед",
    ["Module %s is missing its closing marker %s"] = "В модуле %s отсутствует закрывающий маркер %s",
    ["Modules: %d   Form: %s   Obfuscation: %s"] = "Модули: %d   Формат: %s   Обфускация: %s",
    ["No Results"] = "Нет результатов",
    ["No __vfs entry was parsed, this does not look like a bundle produced by bundle.py"] = "Запись __vfs не разобрана, это не похоже на пакет, созданный bundle.py",
    ["No file selected"] = "Файл не выбран",
    ["No search results!"] = "Нет результатов поиска!",
    ["Note: repaired %d ]= ]= ]=] escapes"] = "Примечание: исправлено %d последовательностей экранирования ]= ]= ]=]",
    ["Note: repaired %d ]= ]=] escapes"] = "Примечание: исправлено %d последовательностей экранирования ]= ]=]",
    ["Notes:"] = "Примечания:",
    ["Number constant obfuscation"] = "Обфускация числовых констант",
    ["OK"] = "ОК",
    ["Obfuscated output failed to compile, falling back to the original source: "] = "Обфусцированный вывод не скомпилировался, откат к исходному коду: ",
    ["Offset Result"] = "Результат смещения",
    ["Outer obfuscated text failed to compile: "] = "Внешний обфусцированный текст не скомпилировался: ",
    ["Outer shell dump failed"] = "Сбой дампа внешней оболочки",
    ["Outer shell dump failed: "] = "Сбой дампа внешней оболочки: ",
    ["Own Vehicle Tick \nPlease select a function"] = "Пользовательский тик транспорта\nВыберите функцию",
    ["Own vehicle tick"] = "Пользовательский тик транспорта",
    ["Parsing failed"] = "Разбор не удался",
    ["Parsing failed: "] = "Разбор не удался: ",
    ["Payload encryption"] = "Шифрование полезной нагрузки",
    ["Payload encryption wrapping failed"] = "Сбой оборачивания шифрования полезной нагрузки",
    ["Payload encryption wrapping failed: "] = "Сбой оборачивания шифрования полезной нагрузки: ",
    ["Please enter coin quantity"] = "Введите количество монет",
    ["Please enter price"] = "Введите цену",
    ["Please enter vehicle tick"] = "Введите тик транспорта",
    ["Please select a language"] = "Выберите язык",
    ["Please select the switch option(_getFakeVipMenu)"] = "Выберите опцию переключателя(_getFakeVipMenu)",
    ["Please select the switch option(_temporaryFullSkin)"] = "Выберите опцию переключателя(_temporaryFullSkin)",
    ["Please select the switch option(_temporaryFullSkin)\n-- suitable for arm_v8a!"] = "Выберите опцию переключателя(_temporaryFullSkin)\n-- подходит для arm_v8a!",
    ["Pointer not found!"] = "Указатель не найден!",
    ["Read returned empty"] = "Чтение вернуло пустой результат",
    ["Remove the ban"] = "Снять блокировку",
    ["Removed ban Success"] = "Блокировка успешно снята",
    ["Result"] = "Результат",
    ["Script syntax error"] = "Синтаксическая ошибка скрипта",
    ["Script syntax error: "] = "Синтаксическая ошибка скрипта: ",
    ["Select language"] = "Выбрать язык",
    ["Select script file"] = "Выбрать файл скрипта",
    ["Select script file (terminate the script to exit)"] = "Выбрать файл скрипта (завершить скрипт для выхода)",
    ["Select the compile mode"] = "Выбрать режим компиляции",
    ["Select the obfuscation options"] = "Выбрать параметры обфускации",
    ["Select the script to be compiled"] = "Выбрать скрипт для компиляции",
    ["Set vehicle tick to "] = "Установить тик транспорта на ",
    ["Shop coin quantity"] = "Количество монет магазина",
    ["Source %s  ->  module bytecode %s  ->  final output %s"] = "Источник %s → байт‑код модуля %s → итоговый вывод %s",
    ["String constant obfuscation"] = "Обфускация строковых констант",
    ["String missing closing quote"] = "В строке отсутствует закрывающая кавычка",
    ["String to hex"] = "Строка → шестнадцатеричный",
    ["Strip debug info (experimental)"] = "Удалить отладочную информацию (экспериментально)",
    ["Table structure is missing closing curly braces"] = "В структуре таблицы отсутствуют закрывающие фигурные скобки",
    ["Temporary Full Skin Unlock Succes!"] = "Временные полные скины успешно разблокированы!",
    ["Temporary full skin"] = "Временные полные скины",
    ["The array structure is missing a closing square bracket"] = "В структуре массива отсутствует закрывающая квадратная скобка",
    ["The base address must not be greater than the address"] = "Базовый адрес не должен быть больше целевого адреса",
    ["The key name is missing a closing square bracket"] = "В имени ключа отсутствует закрывающая квадратная скобка",
    ["The outer shell failed to compile"] = "Внешняя оболочка не скомпилировалась",
    ["There is no record of the highest winning streak yet, so it cannot be modified"] = "Записи о максимальной серии побед ещё нет, изменение невозможно",
    ["Unable to read source file"] = "Невозможно прочитать исходный файл",
    ["Unable to write to output file"] = "Невозможно записать в выходной файл",
    ["Unrecognized numerical content"] = "Неопознанное числовое содержимое",
    ["VFS compile finished: %d module(s) (%s)"] = "Компиляция VFS завершена: %d модуль(ей) (%s)",
    ["VFS mode (checked = compile every module inside the bundle / unchecked = basic mode, compile a single script)"] = "Режим VFS (отмечено = компилировать все модули пакета / не отмечено = базовый режим, один скрипт)",
    ["VFS mode: compile every module inside the bundle"] = "Режим VFS: компилировать все модули внутри пакета",
    ["Warning: failed to strip debug info, this file keeps its debug section"] = "Предупреждение: не удалось удалить отладочную информацию, файл сохраняет отладочный раздел",
    ["Warning: no start.lua inside the VFS, the original entry point cannot be resolved"] = "Предупреждение: в VFS нет start.lua, исходная точка входа не может быть разрешена",
    ["[Basic mode] Source file: "] = "[Базовый режим] Исходный файл: ",
    ["[Obfuscation options] "] = "[Параметры обфускации] ",
    ["[Rebirth:Macro]Welcome to Rebirth:Macro🥳"] = "[Rebirth:Macro]Добро пожаловать в Rebirth:Macro🥳",
    ["[VFS mode] Bundle file: "] = "[Режим VFS] Файл‑пакет: ",
    ["field names"] = "имена полей",
    ["none"] = "нет",
    ["numbers"] = "числа",
    ["obfuscated"] = "обфусцировано",
    ["obfuscated (outer shell fallback)"] = "обфусцировано (откат внешней оболочки)",
    ["outer shell: failed to strip debug info"] = "внешняя оболочка: не удалось удалить отладочную информацию",
    ["payload encryption"] = "шифрование полезной нагрузки",
    ["requireClass error!"] = "Ошибка requireClass!",
    ["strings"] = "строки",
    ["strip debug"] = "удалить отладку",
}
]=]

__vfs['src/configs/lang/zh_cn.lua'] = [=[
return {
    ["%d module(s) failed to compile:"] = "%d 个模块编译失败：",
    ["%s: failed to strip debug info"] = "%s：去除调试信息失败",
    ["%s: obfuscation fallback"] = "%s：混淆处理回退",
    ["Address"] = "地址",
    ["Are you sure you want to exit Re: Macro? \", \"Yes, I'm sure I'm quitting\", \"Back main menu"] = "确定要退出 Re: Macro？\",\"是的，确认退出\",\"返回主菜单",
    ["Back"] = "返回",
    ["Back Debug Menu"] = "返回调试菜单",
    ["Base address"] = "基地址",
    ["Base address offset calculation"] = "基地址偏移计算",
    ["Base64 decode"] = "Base64解码",
    ["Base64 encode"] = "Base64编码",
    ["Basic mode: compile a single script"] = "基础模式：编译单个脚本",
    ["Bytecode self-check failed"] = "字节码自检失败",
    ["Bytecode self-check failed: "] = "字节码自检失败：",
    ["Compilation completed -> "] = "编译完成 -> ",
    ["Compile Script Tool"] = "脚本编译工具",
    ["Compile Script Tool (plus)"] = "脚本编译工具(增强版)",
    ["Compile finished -> "] = "编译完成 -> ",
    ["Compile finished -> %s  (%s -> %s)"] = "编译完成 -> %s  (%s -> %s)",
    ["Compile finished: "] = "编译完成：",
    ["Copied!"] = "已复制！",
    ["Copy"] = "复制",
    ["Copy Decimal"] = "复制十进制",
    ["Copy Hexadecimal"] = "复制十六进制",
    ["Cup Modification Area"] = "奖杯修改区域",
    ["Custom vehicle tick"] = "自定义载具帧率",
    ["Debug Area"] = "调试区域",
    ["Debugging Hook decorative_stymbol menu"] = "调试钩子 decorative_stymbol 菜单",
    ["Decimal"] = "十进制",
    ["Disable Fake Vip"] = "关闭虚假VIP",
    ["Disable Temporary Full Skin"] = "关闭临时全皮肤",
    ["Disable Temporary Full Skin (general)"] = "关闭临时全皮肤(通用)",
    ["Disable Temporary Full Skin!"] = "关闭临时全皮肤！",
    ["Enable Fake Vip"] = "开启虚假VIP",
    ["Enable Temporary Full Skin"] = "开启临时全皮肤",
    ["Enable Temporary Full Skin (general)"] = "开启临时全皮肤(通用)",
    ["Enter Emoji symbol"] = "输入Emoji符号",
    ["Enter the Base64 text to decode"] = "输入待解码的Base64文本",
    ["Enter the hex string to convert"] = "输入要转换的十六进制字符串",
    ["Enter the maximum winning streak to be modified:"] = "输入要修改的最大连胜：",
    ["Enter the text to convert to hex"] = "输入要转为十六进制的文本",
    ["Error: Decode failed, input must be string type."] = "错误：解码失败，输入必须为字符串类型。",
    ["Error: Decode failed, invalid base64 character."] = "错误：解码失败，存在无效Base64字符。",
    ["Error: Decode failed, invalid base64 length."] = "错误：解码失败，Base64长度无效。",
    ["Error: Encode failed, input must be string type."] = "错误：编码失败，输入必须为字符串类型。",
    ["Error: hexToStr failed, contains invalid hex character."] = "错误：十六进制转字符串失败，包含无效十六进制字符。",
    ["Error: hexToStr failed, hex string length invalid."] = "错误：十六进制转字符串失败，十六进制字符串长度无效。",
    ["Error: hexToStr failed, input must be string type."] = "错误：十六进制转字符串失败，输入必须为字符串类型。",
    ["Error: strToHex failed, input must be string type."] = "错误：字符串转十六进制失败，输入必须为字符串类型。",
    ["Exit"] = "退出",
    ["Failed to acquire memory address"] = "获取内存地址失败",
    ["Failed to read the bundle file"] = "读取捆绑包文件失败",
    ["Failed to read the bundle file: "] = "读取捆绑包文件失败：",
    ["Failed to read the source file"] = "读取源文件失败",
    ["Failed to read the source file: "] = "读取源文件失败：",
    ["Failed to write the output file"] = "写入输出文件失败",
    ["Failed to write the output file: "] = "写入输出文件失败：",
    ["Fake Vip Unlock Succes!"] = "虚假VIP解锁成功！",
    ["Falling back to unobfuscated text"] = "回退至未混淆文本",
    ["Field name obfuscation"] = "字段名混淆",
    ["Final output self-check failed"] = "最终输出自检失败",
    ["Final output self-check failed: "] = "最终输出自检失败：",
    ["GUI Alert"] = "GUI弹窗警告",
    ["GUI Choice"] = "GUI单选框",
    ["GUI MultiChoice"] = "GUI多选框",
    ["GUI Print"] = "GUI打印输出",
    ["GUI Prompt"] = "GUI输入弹窗",
    ["GUI Toast"] = "GUI悬浮提示",
    ["Gama Data Area 3"] = "游戏数据区域3",
    ["Game Data Area 1"] = "游戏数据区域1",
    ["Game Data Area 1\nPlease select a function"] = "游戏数据区域1\n请选择功能",
    ["Game Data Area 2"] = "游戏数据区域2",
    ["Get Fake Vip"] = "获取虚假VIP",
    ["Get all info"] = "获取全部信息",
    ["Github project link: "] = "Github项目链接：",
    ["Github project repository"] = "Github项目仓库",
    ["Have you already banned it?\n\nIf you have been banned,Please read this clause :\n\n1.You were not successfully unbanned on the server\n2.Without being banned, using this feature may result in your account being banned from the leaderboard, and it may also cause the adventure mode to not be star rated\n3.After using this feature, your account may not be able to connect to the internet"] = "你的账号已经被封禁了吗？\n\n如果你已被封禁，请阅读以下条款：\n\n1.服务器端不会为你解除封禁\n2.账号未封禁时使用该功能，可能会被排行榜封禁，也会导致冒险模式无法获得星级\n3.使用该功能后账号可能无法联网",
    ["Hex to string"] = "十六进制转字符串",
    ["Hexadecimal"] = "十六进制",
    ["I have read this clause.And prepare to Activate it"] = "我已阅读条款，准备启用该功能",
    ["I haven't been banned yet.don't use this feature and exit"] = "账号尚未封禁，不使用该功能并退出",
    ["Invalid escape encoding"] = "无效转义编码",
    ["Invalid input"] = "输入无效",
    ["Key name format not recognized"] = "无法识别键名格式",
    ["Lack of separator symbol between key and value"] = "键与值之间缺少分隔符号",
    ["Missing comma between array entries"] = "数组项之间缺少逗号",
    ["Missing comma between entries"] = "条目之间缺少逗号",
    ["Missing content after the value"] = "值后方缺少内容",
    ["Modified Success"] = "修改成功",
    ["Modify decorative_stymbol"] = "修改 decorative_stymbol",
    ["Modify winning streak"] = "修改连胜记录",
    ["Module %s is missing its closing marker %s"] = "模块 %s 缺少结束标记 %s",
    ["Modules: %d   Form: %s   Obfuscation: %s"] = "模块数：%d   格式：%s   混淆：%s",
    ["No Results"] = "无结果",
    ["No __vfs entry was parsed, this does not look like a bundle produced by bundle.py"] = "未解析到__vfs条目，该文件看起来不是bundle.py生成的捆绑包",
    ["No file selected"] = "未选择文件",
    ["No search results!"] = "无搜索结果！",
    ["Note: repaired %d ]= ]= ]=] escapes"] = "提示：修复 %d 个 ]= ]= ]=] 转义符",
    ["Note: repaired %d ]= ]=] escapes"] = "提示：修复 %d 个 ]= ]=] 转义符",
    ["Notes:"] = "注意事项：",
    ["Number constant obfuscation"] = "数字常量混淆",
    ["OK"] = "确定",
    ["Obfuscated output failed to compile, falling back to the original source: "] = "混淆输出编译失败，回退至原始源码：",
    ["Offset Result"] = "偏移结果",
    ["Outer obfuscated text failed to compile: "] = "外层混淆文本编译失败：",
    ["Outer shell dump failed"] = "外层外壳转储失败",
    ["Outer shell dump failed: "] = "外层外壳转储失败：",
    ["Own Vehicle Tick \nPlease select a function"] = "自定义载具帧率\n请选择功能",
    ["Own vehicle tick"] = "自定义载具帧率",
    ["Parsing failed"] = "解析失败",
    ["Parsing failed: "] = "解析失败：",
    ["Payload encryption"] = "有效载荷加密",
    ["Payload encryption wrapping failed"] = "有效载荷加密封装失败",
    ["Payload encryption wrapping failed: "] = "有效载荷加密封装失败：",
    ["Please enter coin quantity"] = "请输入金币数量",
    ["Please enter price"] = "请输入价格",
    ["Please enter vehicle tick"] = "请输入载具帧率",
    ["Please select a language"] = "请选择语言",
    ["Please select the switch option(_getFakeVipMenu)"] = "请选择开关选项(_getFakeVipMenu)",
    ["Please select the switch option(_temporaryFullSkin)"] = "请选择开关选项(_temporaryFullSkin)",
    ["Please select the switch option(_temporaryFullSkin)\n-- suitable for arm_v8a!"] = "请选择开关选项(_temporaryFullSkin)\n-- 适用于arm_v8a架构！",
    ["Pointer not found!"] = "未找到指针！",
    ["Read returned empty"] = "读取返回空数据",
    ["Remove the ban"] = "解除封禁",
    ["Removed ban Success"] = "封禁解除成功",
    ["Result"] = "结果",
    ["Script syntax error"] = "脚本语法错误",
    ["Script syntax error: "] = "脚本语法错误：",
    ["Select language"] = "选择语言",
    ["Select script file"] = "选择脚本文件",
    ["Select script file (terminate the script to exit)"] = "选择脚本文件(终止脚本以退出)",
    ["Select the compile mode"] = "选择编译模式",
    ["Select the obfuscation options"] = "选择混淆选项",
    ["Select the script to be compiled"] = "选择待编译脚本",
    ["Set vehicle tick to "] = "设置载具帧率为 ",
    ["Shop coin quantity"] = "商店金币数量",
    ["Source %s  ->  module bytecode %s  ->  final output %s"] = "源码 %s  -> 模块字节码 %s  -> 最终输出 %s",
    ["String constant obfuscation"] = "字符串常量混淆",
    ["String missing closing quote"] = "字符串缺少结束引号",
    ["String to hex"] = "字符串转十六进制",
    ["Strip debug info (experimental)"] = "去除调试信息(实验性功能)",
    ["Table structure is missing closing curly braces"] = "表结构缺少闭合大括号",
    ["Temporary Full Skin Unlock Succes!"] = "临时全皮肤解锁成功！",
    ["Temporary full skin"] = "临时全皮肤",
    ["The array structure is missing a closing square bracket"] = "数组结构缺少闭合方括号",
    ["The base address must not be greater than the address"] = "基地址不能大于目标地址",
    ["The key name is missing a closing square bracket"] = "键名缺少闭合方括号",
    ["The outer shell failed to compile"] = "外层外壳编译失败",
    ["There is no record of the highest winning streak yet, so it cannot be modified"] = "暂无最高连胜记录，无法修改",
    ["Unable to read source file"] = "无法读取源文件",
    ["Unable to write to output file"] = "无法写入输出文件",
    ["Unrecognized numerical content"] = "无法识别的数字内容",
    ["VFS compile finished: %d module(s) (%s)"] = "VFS编译完成：%d 个模块 (%s)",
    ["VFS mode (checked = compile every module inside the bundle / unchecked = basic mode, compile a single script)"] = "VFS模式(勾选=编译包内全部模块 / 不勾选=基础模式，编译单个脚本)",
    ["VFS mode: compile every module inside the bundle"] = "VFS模式：编译包内全部模块",
    ["Warning: failed to strip debug info, this file keeps its debug section"] = "警告：去除调试信息失败，文件将保留调试段",
    ["Warning: no start.lua inside the VFS, the original entry point cannot be resolved"] = "警告：VFS内未找到start.lua，无法解析原始入口点",
    ["[Basic mode] Source file: "] = "[基础模式] 源文件：",
    ["[Obfuscation options] "] = "[混淆选项] ",
    ["[Rebirth:Macro]Welcome to Rebirth:Macro🥳"] = "[Rebirth:Macro]欢迎使用 Rebirth:Macro🥳",
    ["[VFS mode] Bundle file: "] = "[VFS模式] 捆绑包文件：",
    ["field names"] = "字段名",
    ["none"] = "无",
    ["numbers"] = "数字",
    ["obfuscated"] = "已混淆",
    ["obfuscated (outer shell fallback)"] = "已混淆(外层外壳回退)",
    ["outer shell: failed to strip debug info"] = "外层外壳：去除调试信息失败",
    ["payload encryption"] = "有效载荷加密",
    ["requireClass error!"] = "requireClass 错误！",
    ["strings"] = "字符串",
    ["strip debug"] = "去除调试信息",
}
]=]

__vfs['src/configs/lang/zh_hk.lua'] = [=[
return {
    ["%d module(s) failed to compile:"] = "%d 個模組編譯失敗：",
    ["%s: failed to strip debug info"] = "%s：移除除錯資訊失敗",
    ["%s: obfuscation fallback"] = "%s：混淆處理回退",
    ["Address"] = "位址",
    ["Are you sure you want to exit Re: Macro? \", \"Yes, I'm sure I'm quitting\", \"Back main menu"] = "確定要退出 Re: Macro？\",\"是的，確認退出\",\"返回主選單",
    ["Back"] = "返回",
    ["Back Debug Menu"] = "返回除錯選單",
    ["Base address"] = "基底位址",
    ["Base address offset calculation"] = "基底位址偏移計算",
    ["Base64 decode"] = "Base64解碼",
    ["Base64 encode"] = "Base64編碼",
    ["Basic mode: compile a single script"] = "基礎模式：編譯單一指令碼",
    ["Bytecode self-check failed"] = "位元組碼自我檢查失敗",
    ["Bytecode self-check failed: "] = "位元組碼自我檢查失敗：",
    ["Compilation completed -> "] = "編譯完成 -> ",
    ["Compile Script Tool"] = "指令碼編譯工具",
    ["Compile Script Tool (plus)"] = "指令碼編譯工具(加強版)",
    ["Compile finished -> "] = "編譯完成 -> ",
    ["Compile finished -> %s  (%s -> %s)"] = "編譯完成 -> %s  (%s -> %s)",
    ["Compile finished: "] = "編譯完成：",
    ["Copied!"] = "已複製！",
    ["Copy"] = "複製",
    ["Copy Decimal"] = "複製十進位",
    ["Copy Hexadecimal"] = "複製十六進位",
    ["Cup Modification Area"] = "獎盃修改區域",
    ["Custom vehicle tick"] = "自訂載具更新率",
    ["Debug Area"] = "除錯區域",
    ["Debugging Hook decorative_stymbol menu"] = "偵錯鉤子 decorative_stymbol 選單",
    ["Decimal"] = "十進位",
    ["Disable Fake Vip"] = "關閉虛假VIP",
    ["Disable Temporary Full Skin"] = "關閉臨時全造型",
    ["Disable Temporary Full Skin (general)"] = "關閉臨時全造型(通用)",
    ["Disable Temporary Full Skin!"] = "關閉臨時全造型！",
    ["Enable Fake Vip"] = "開啟虛假VIP",
    ["Enable Temporary Full Skin"] = "開啟臨時全造型",
    ["Enable Temporary Full Skin (general)"] = "開啟臨時全造型(通用)",
    ["Enter Emoji symbol"] = "輸入Emoji符號",
    ["Enter the Base64 text to decode"] = "輸入待解碼的Base64文字",
    ["Enter the hex string to convert"] = "輸入要轉換的十六進位字串",
    ["Enter the maximum winning streak to be modified:"] = "輸入要修改的最高連勝：",
    ["Enter the text to convert to hex"] = "輸入要轉為十六進位的文字",
    ["Error: Decode failed, input must be string type."] = "錯誤：解碼失敗，輸入必須為字串類型。",
    ["Error: Decode failed, invalid base64 character."] = "錯誤：解碼失敗，存在無效Base64字元。",
    ["Error: Decode failed, invalid base64 length."] = "錯誤：解碼失敗，Base64長度無效。",
    ["Error: Encode failed, input must be string type."] = "錯誤：編碼失敗，輸入必須為字串類型。",
    ["Error: hexToStr failed, contains invalid hex character."] = "錯誤：十六進位轉字串失敗，包含無效十六進位字元。",
    ["Error: hexToStr failed, hex string length invalid."] = "錯誤：十六進位轉字串失敗，十六進位字串長度無效。",
    ["Error: hexToStr failed, input must be string type."] = "錯誤：十六進位轉字串失敗，輸入必須為字串類型。",
    ["Error: strToHex failed, input must be string type."] = "錯誤：字串轉十六進位失敗，輸入必須為字串類型。",
    ["Exit"] = "退出",
    ["Failed to acquire memory address"] = "取得記憶體位址失敗",
    ["Failed to read the bundle file"] = "讀取捆綁檔案失敗",
    ["Failed to read the bundle file: "] = "讀取捆綁檔案失敗：",
    ["Failed to read the source file"] = "讀取來源檔案失敗",
    ["Failed to read the source file: "] = "讀取來源檔案失敗：",
    ["Failed to write the output file"] = "寫入輸出檔案失敗",
    ["Failed to write the output file: "] = "寫入輸出檔案失敗：",
    ["Fake Vip Unlock Succes!"] = "虛假VIP解鎖成功！",
    ["Falling back to unobfuscated text"] = "回退至未混淆文字",
    ["Field name obfuscation"] = "欄位名稱混淆",
    ["Final output self-check failed"] = "最終輸出自我檢查失敗",
    ["Final output self-check failed: "] = "最終輸出自我檢查失敗：",
    ["GUI Alert"] = "GUI彈窗警告",
    ["GUI Choice"] = "GUI單選方塊",
    ["GUI MultiChoice"] = "GUI多選方塊",
    ["GUI Print"] = "GUI列印輸出",
    ["GUI Prompt"] = "GUI輸入彈窗",
    ["GUI Toast"] = "GUI浮動提示",
    ["Gama Data Area 3"] = "遊戲資料區域3",
    ["Game Data Area 1"] = "遊戲資料區域1",
    ["Game Data Area 1\nPlease select a function"] = "遊戲資料區域1\n請選擇功能",
    ["Game Data Area 2"] = "遊戲資料區域2",
    ["Get Fake Vip"] = "取得虛假VIP",
    ["Get all info"] = "取得全部資訊",
    ["Github project link: "] = "Github專案連結：",
    ["Github project repository"] = "Github專案倉庫",
    ["Have you already banned it?\n\nIf you have been banned,Please read this clause :\n\n1.You were not successfully unbanned on the server\n2.Without being banned, using this feature may result in your account being banned from the leaderboard, and it may also cause the adventure mode to not be star rated\n3.After using this feature, your account may not be able to connect to the internet"] = "你的帳號已經被封鎖了嗎？\n\n如果你已被封鎖，請閱讀以下條款：\n\n1.伺服器端不會為你解除封鎖\n2.帳號未封鎖時使用此功能，可能會被排行榜封鎖，亦會導致冒險模式無法取得星級\n3.使用此功能後帳號可能無法連線網路",
    ["Hex to string"] = "十六進位轉字串",
    ["Hexadecimal"] = "十六進位",
    ["I have read this clause.And prepare to Activate it"] = "我已閱讀條款，準備啟用此功能",
    ["I haven't been banned yet.don't use this feature and exit"] = "帳號尚未封鎖，不使用此功能並離開",
    ["Invalid escape encoding"] = "無效跳脫編碼",
    ["Invalid input"] = "輸入無效",
    ["Key name format not recognized"] = "無法辨識鍵名格式",
    ["Lack of separator symbol between key and value"] = "鍵與值之間缺少分隔符號",
    ["Missing comma between array entries"] = "陣列項目之間缺少逗號",
    ["Missing comma between entries"] = "項目之間缺少逗號",
    ["Missing content after the value"] = "值後方缺少內容",
    ["Modified Success"] = "修改成功",
    ["Modify decorative_stymbol"] = "修改 decorative_stymbol",
    ["Modify winning streak"] = "修改連勝紀錄",
    ["Module %s is missing its closing marker %s"] = "模組 %s 缺少結束標記 %s",
    ["Modules: %d   Form: %s   Obfuscation: %s"] = "模組數：%d   格式：%s   混淆：%s",
    ["No Results"] = "無結果",
    ["No __vfs entry was parsed, this does not look like a bundle produced by bundle.py"] = "未解析到__vfs項目，此檔案看起來不是bundle.py產生的捆綁檔",
    ["No file selected"] = "未選擇檔案",
    ["No search results!"] = "無搜尋結果！",
    ["Note: repaired %d ]= ]= ]=] escapes"] = "提示：修復 %d 個 ]= ]= ]=] 跳脫符",
    ["Note: repaired %d ]= ]=] escapes"] = "提示：修復 %d 個 ]= ]=] 跳脫符",
    ["Notes:"] = "注意事項：",
    ["Number constant obfuscation"] = "數字常數混淆",
    ["OK"] = "確定",
    ["Obfuscated output failed to compile, falling back to the original source: "] = "混淆輸出編譯失敗，回退至原始來源碼：",
    ["Offset Result"] = "偏移結果",
    ["Outer obfuscated text failed to compile: "] = "外層混淆文字編譯失敗：",
    ["Outer shell dump failed"] = "外層殼體傾印失敗",
    ["Outer shell dump failed: "] = "外層殼體傾印失敗：",
    ["Own Vehicle Tick \nPlease select a function"] = "自訂載具更新率\n請選擇功能",
    ["Own vehicle tick"] = "自訂載具更新率",
    ["Parsing failed"] = "剖析失敗",
    ["Parsing failed: "] = "剖析失敗：",
    ["Payload encryption"] = "負載加密",
    ["Payload encryption wrapping failed"] = "負載加密封裝失敗",
    ["Payload encryption wrapping failed: "] = "負載加密封裝失敗：",
    ["Please enter coin quantity"] = "請輸入金幣數量",
    ["Please enter price"] = "請輸入價格",
    ["Please enter vehicle tick"] = "請輸入載具更新率",
    ["Please select a language"] = "請選擇語言",
    ["Please select the switch option(_getFakeVipMenu)"] = "請選擇開關選項(_getFakeVipMenu)",
    ["Please select the switch option(_temporaryFullSkin)"] = "請選擇開關選項(_temporaryFullSkin)",
    ["Please select the switch option(_temporaryFullSkin)\n-- suitable for arm_v8a!"] = "請選擇開關選項(_temporaryFullSkin)\n-- 適用於arm_v8a架構！",
    ["Pointer not found!"] = "找不到指標！",
    ["Read returned empty"] = "讀取回傳空資料",
    ["Remove the ban"] = "解除封鎖",
    ["Removed ban Success"] = "解除封鎖成功",
    ["Result"] = "結果",
    ["Script syntax error"] = "指令碼語法錯誤",
    ["Script syntax error: "] = "指令碼語法錯誤：",
    ["Select language"] = "選擇語言",
    ["Select script file"] = "選擇指令碼檔案",
    ["Select script file (terminate the script to exit)"] = "選擇指令碼檔案(終止指令碼以離開)",
    ["Select the compile mode"] = "選擇編譯模式",
    ["Select the obfuscation options"] = "選擇混淆選項",
    ["Select the script to be compiled"] = "選擇待編譯指令碼",
    ["Set vehicle tick to "] = "設定載具更新率為 ",
    ["Shop coin quantity"] = "商店金幣數量",
    ["Source %s  ->  module bytecode %s  ->  final output %s"] = "來源碼 %s  -> 模組位元組碼 %s  -> 最終輸出 %s",
    ["String constant obfuscation"] = "字串常數混淆",
    ["String missing closing quote"] = "字串缺少結束引號",
    ["String to hex"] = "字串轉十六進位",
    ["Strip debug info (experimental)"] = "移除除錯資訊(實驗性功能)",
    ["Table structure is missing closing curly braces"] = "表格結構缺少閉合大括號",
    ["Temporary Full Skin Unlock Succes!"] = "臨時全造型解鎖成功！",
    ["Temporary full skin"] = "臨時全造型",
    ["The array structure is missing a closing square bracket"] = "陣列結構缺少閉合方括號",
    ["The base address must not be greater than the address"] = "基底位址不可大於目標位址",
    ["The key name is missing a closing square bracket"] = "鍵名缺少閉合方括號",
    ["The outer shell failed to compile"] = "外層殼體編譯失敗",
    ["There is no record of the highest winning streak yet, so it cannot be modified"] = "尚無最高連勝紀錄，無法修改",
    ["Unable to read source file"] = "無法讀取來源檔案",
    ["Unable to write to output file"] = "無法寫入輸出檔案",
    ["Unrecognized numerical content"] = "無法辨識的數值內容",
    ["VFS compile finished: %d module(s) (%s)"] = "VFS編譯完成：%d 個模組 (%s)",
    ["VFS mode (checked = compile every module inside the bundle / unchecked = basic mode, compile a single script)"] = "VFS模式(勾選=編譯套件內全部模組 / 取消勾選=基礎模式，編譯單一指令碼)",
    ["VFS mode: compile every module inside the bundle"] = "VFS模式：編譯套件內全部模組",
    ["Warning: failed to strip debug info, this file keeps its debug section"] = "警告：移除除錯資訊失敗，檔案將保留除錯區段",
    ["Warning: no start.lua inside the VFS, the original entry point cannot be resolved"] = "警告：VFS內找不到start.lua，無法解析原始進入點",
    ["[Basic mode] Source file: "] = "[基礎模式] 來源檔案：",
    ["[Obfuscation options] "] = "[混淆選項] ",
    ["[Rebirth:Macro]Welcome to Rebirth:Macro🥳"] = "[Rebirth:Macro]歡迎使用 Rebirth:Macro🥳",
    ["[VFS mode] Bundle file: "] = "[VFS模式] 捆綁檔案：",
    ["field names"] = "欄位名稱",
    ["none"] = "無",
    ["numbers"] = "數字",
    ["obfuscated"] = "已混淆",
    ["obfuscated (outer shell fallback)"] = "已混淆(外層殼體回退)",
    ["outer shell: failed to strip debug info"] = "外層殼體：移除除錯資訊失敗",
    ["payload encryption"] = "負載加密",
    ["requireClass error!"] = "requireClass 錯誤！",
    ["strings"] = "字串",
    ["strip debug"] = "移除除錯資訊",
}
]=]

__vfs['src/configs/lang/zh_tw.lua'] = [=[
return {
    ["%d module(s) failed to compile:"] = "%d 個模組編譯失敗：",
    ["%s: failed to strip debug info"] = "%s：移除偵錯資訊失敗",
    ["%s: obfuscation fallback"] = "%s：混淆處理回退",
    ["Address"] = "位址",
    ["Are you sure you want to exit Re: Macro? \", \"Yes, I'm sure I'm quitting\", \"Back main menu"] = "確定要退出 Re: Macro？\",\"是的，確認退出\",\"返回主選單",
    ["Back"] = "返回",
    ["Back Debug Menu"] = "返回偵錯選單",
    ["Base address"] = "基底位址",
    ["Base address offset calculation"] = "基底位址偏移計算",
    ["Base64 decode"] = "Base64解碼",
    ["Base64 encode"] = "Base64編碼",
    ["Basic mode: compile a single script"] = "基礎模式：編譯單一指令碼",
    ["Bytecode self-check failed"] = "位元組碼自我檢查失敗",
    ["Bytecode self-check failed: "] = "位元組碼自我檢查失敗：",
    ["Compilation completed -> "] = "編譯完成 -> ",
    ["Compile Script Tool"] = "指令碼編譯工具",
    ["Compile Script Tool (plus)"] = "指令碼編譯工具(增強版)",
    ["Compile finished -> "] = "編譯完成 -> ",
    ["Compile finished -> %s  (%s -> %s)"] = "編譯完成 -> %s  (%s -> %s)",
    ["Compile finished: "] = "編譯完成：",
    ["Copied!"] = "已複製！",
    ["Copy"] = "複製",
    ["Copy Decimal"] = "複製十進位",
    ["Copy Hexadecimal"] = "複製十六進位",
    ["Cup Modification Area"] = "獎盃修改區域",
    ["Custom vehicle tick"] = "自訂載具更新率",
    ["Debug Area"] = "偵錯區域",
    ["Debugging Hook decorative_stymbol menu"] = "除錯鉤子 decorative_stymbol 選單",
    ["Decimal"] = "十進位",
    ["Disable Fake Vip"] = "關閉假VIP",
    ["Disable Temporary Full Skin"] = "關閉臨時全造型",
    ["Disable Temporary Full Skin (general)"] = "關閉臨時全造型(通用)",
    ["Disable Temporary Full Skin!"] = "關閉臨時全造型！",
    ["Enable Fake Vip"] = "開啟假VIP",
    ["Enable Temporary Full Skin"] = "開啟臨時全造型",
    ["Enable Temporary Full Skin (general)"] = "開啟臨時全造型(通用)",
    ["Enter Emoji symbol"] = "輸入Emoji符號",
    ["Enter the Base64 text to decode"] = "輸入待解碼的Base64文字",
    ["Enter the hex string to convert"] = "輸入要轉換的十六進位字串",
    ["Enter the maximum winning streak to be modified:"] = "輸入要修改的最高連勝：",
    ["Enter the text to convert to hex"] = "輸入要轉為十六進位的文字",
    ["Error: Decode failed, input must be string type."] = "錯誤：解碼失敗，輸入必須為字串型別。",
    ["Error: Decode failed, invalid base64 character."] = "錯誤：解碼失敗，存在無效Base64字元。",
    ["Error: Decode failed, invalid base64 length."] = "錯誤：解碼失敗，Base64長度無效。",
    ["Error: Encode failed, input must be string type."] = "錯誤：編碼失敗，輸入必須為字串型別。",
    ["Error: hexToStr failed, contains invalid hex character."] = "錯誤：十六進位轉字串失敗，包含無效十六進位字元。",
    ["Error: hexToStr failed, hex string length invalid."] = "錯誤：十六進位轉字串失敗，十六進位字串長度無效。",
    ["Error: hexToStr failed, input must be string type."] = "錯誤：十六進位轉字串失敗，輸入必須為字串型別。",
    ["Error: strToHex failed, input must be string type."] = "錯誤：字串轉十六進位失敗，輸入必須為字串型別。",
    ["Exit"] = "退出",
    ["Failed to acquire memory address"] = "取得記憶體位址失敗",
    ["Failed to read the bundle file"] = "讀取捆綁檔案失敗",
    ["Failed to read the bundle file: "] = "讀取捆綁檔案失敗：",
    ["Failed to read the source file"] = "讀取來源檔案失敗",
    ["Failed to read the source file: "] = "讀取來源檔案失敗：",
    ["Failed to write the output file"] = "寫入輸出檔案失敗",
    ["Failed to write the output file: "] = "寫入輸出檔案失敗：",
    ["Fake Vip Unlock Succes!"] = "假VIP解鎖成功！",
    ["Falling back to unobfuscated text"] = "回退至未混淆文字",
    ["Field name obfuscation"] = "欄位名稱混淆",
    ["Final output self-check failed"] = "最終輸出自我檢查失敗",
    ["Final output self-check failed: "] = "最終輸出自我檢查失敗：",
    ["GUI Alert"] = "GUI警告彈窗",
    ["GUI Choice"] = "GUI單選",
    ["GUI MultiChoice"] = "GUI多選",
    ["GUI Print"] = "GUI列印輸出",
    ["GUI Prompt"] = "GUI輸入彈窗",
    ["GUI Toast"] = "GUI浮動提示",
    ["Gama Data Area 3"] = "遊戲資料區3",
    ["Game Data Area 1"] = "遊戲資料區1",
    ["Game Data Area 1\nPlease select a function"] = "遊戲資料區1\n請選擇功能",
    ["Game Data Area 2"] = "遊戲資料區2",
    ["Get Fake Vip"] = "取得假VIP",
    ["Get all info"] = "取得全部資訊",
    ["Github project link: "] = "Github專案連結：",
    ["Github project repository"] = "Github專案儲存庫",
    ["Have you already banned it?\n\nIf you have been banned,Please read this clause :\n\n1.You were not successfully unbanned on the server\n2.Without being banned, using this feature may result in your account being banned from the leaderboard, and it may also cause the adventure mode to not be star rated\n3.After using this feature, your account may not be able to connect to the internet"] = "你的帳號已經被封鎖了嗎？\n\n若你已遭到封鎖，請閱讀以下條款：\n\n1.伺服器不會幫你解除封鎖\n2.帳號未封鎖時使用此功能，可能會被排行榜封鎖，也會造成冒險模式無法獲得星等\n3.使用此功能後帳號可能無法連上網路",
    ["Hex to string"] = "十六進位轉字串",
    ["Hexadecimal"] = "十六進位",
    ["I have read this clause.And prepare to Activate it"] = "我已閱讀條款，準備啟用此功能",
    ["I haven't been banned yet.don't use this feature and exit"] = "帳號尚未被封鎖，不使用此功能並離開",
    ["Invalid escape encoding"] = "無效跳脫編碼",
    ["Invalid input"] = "輸入無效",
    ["Key name format not recognized"] = "無法辨識鍵名格式",
    ["Lack of separator symbol between key and value"] = "鍵與值之間缺少分隔符號",
    ["Missing comma between array entries"] = "陣列項目之間缺少逗號",
    ["Missing comma between entries"] = "項目之間缺少逗號",
    ["Missing content after the value"] = "值後缺少內容",
    ["Modified Success"] = "修改成功",
    ["Modify decorative_stymbol"] = "修改 decorative_stymbol",
    ["Modify winning streak"] = "修改連勝紀錄",
    ["Module %s is missing its closing marker %s"] = "模組 %s 缺少結束標記 %s",
    ["Modules: %d   Form: %s   Obfuscation: %s"] = "模組數：%d   格式：%s   混淆：%s",
    ["No Results"] = "無結果",
    ["No __vfs entry was parsed, this does not look like a bundle produced by bundle.py"] = "未解析__vfs條目，此檔案並非bundle.py產生的捆綁檔",
    ["No file selected"] = "未選取檔案",
    ["No search results!"] = "無搜尋結果！",
    ["Note: repaired %d ]= ]= ]=] escapes"] = "備註：修復 %d 個 ]= ]= ]=] 跳脫符",
    ["Note: repaired %d ]= ]=] escapes"] = "備註：修復 %d 個 ]= ]=] 跳脫符",
    ["Notes:"] = "備註：",
    ["Number constant obfuscation"] = "數字常數混淆",
    ["OK"] = "確定",
    ["Obfuscated output failed to compile, falling back to the original source: "] = "混淆輸出編譯失敗，回退至原始程式碼：",
    ["Offset Result"] = "偏移結果",
    ["Outer obfuscated text failed to compile: "] = "外層混淆文字編譯失敗：",
    ["Outer shell dump failed"] = "外層殼體傾印失敗",
    ["Outer shell dump failed: "] = "外層殼體傾印失敗：",
    ["Own Vehicle Tick \nPlease select a function"] = "自訂載具更新率\n請選擇功能",
    ["Own vehicle tick"] = "自訂載具更新率",
    ["Parsing failed"] = "剖析失敗",
    ["Parsing failed: "] = "剖析失敗：",
    ["Payload encryption"] = "負載加密",
    ["Payload encryption wrapping failed"] = "負載加密封裝失敗",
    ["Payload encryption wrapping failed: "] = "負載加密封裝失敗：",
    ["Please enter coin quantity"] = "請輸入金幣數量",
    ["Please enter price"] = "請輸入價格",
    ["Please enter vehicle tick"] = "請輸入載具更新率",
    ["Please select a language"] = "請選擇語言",
    ["Please select the switch option(_getFakeVipMenu)"] = "請選擇開關選項(_getFakeVipMenu)",
    ["Please select the switch option(_temporaryFullSkin)"] = "請選擇開關選項(_temporaryFullSkin)",
    ["Please select the switch option(_temporaryFullSkin)\n-- suitable for arm_v8a!"] = "請選擇開關選項(_temporaryFullSkin)\n-- 適用arm_v8a架構！",
    ["Pointer not found!"] = "找不到指標！",
    ["Read returned empty"] = "讀取回傳空值",
    ["Remove the ban"] = "解除封鎖",
    ["Removed ban Success"] = "解除封鎖成功",
    ["Result"] = "結果",
    ["Script syntax error"] = "指令碼語法錯誤",
    ["Script syntax error: "] = "指令碼語法錯誤：",
    ["Select language"] = "選擇語言",
    ["Select script file"] = "選取指令碼檔案",
    ["Select script file (terminate the script to exit)"] = "選取指令碼檔案(終止指令碼以退出)",
    ["Select the compile mode"] = "選擇編譯模式",
    ["Select the obfuscation options"] = "選擇混淆選項",
    ["Select the script to be compiled"] = "選取待編譯指令碼",
    ["Set vehicle tick to "] = "設定載具更新率為 ",
    ["Shop coin quantity"] = "商店金幣數量",
    ["Source %s  ->  module bytecode %s  ->  final output %s"] = "來源碼 %s  -> 模組位元組碼 %s  -> 最終輸出 %s",
    ["String constant obfuscation"] = "字串常數混淆",
    ["String missing closing quote"] = "字串缺少結束引號",
    ["String to hex"] = "字串轉十六進位",
    ["Strip debug info (experimental)"] = "移除偵錯資訊(實驗功能)",
    ["Table structure is missing closing curly braces"] = "表格結構缺少閉合大括號",
    ["Temporary Full Skin Unlock Succes!"] = "臨時全造型解鎖成功！",
    ["Temporary full skin"] = "臨時全造型",
    ["The array structure is missing a closing square bracket"] = "陣列結構缺少閉合方括號",
    ["The base address must not be greater than the address"] = "基底位址不得大於目標位址",
    ["The key name is missing a closing square bracket"] = "鍵名缺少閉合方括號",
    ["The outer shell failed to compile"] = "外層殼體編譯失敗",
    ["There is no record of the highest winning streak yet, so it cannot be modified"] = "尚無最高連勝紀錄，無法修改",
    ["Unable to read source file"] = "無法讀取來源檔案",
    ["Unable to write to output file"] = "無法寫入輸出檔案",
    ["Unrecognized numerical content"] = "無法辨識數值內容",
    ["VFS compile finished: %d module(s) (%s)"] = "VFS編譯完成：%d 個模組 (%s)",
    ["VFS mode (checked = compile every module inside the bundle / unchecked = basic mode, compile a single script)"] = "VFS模式(勾選=編譯套件內全部模組 / 取消勾選=基礎模式，編譯單一指令碼)",
    ["VFS mode: compile every module inside the bundle"] = "VFS模式：編譯套件內全部模組",
    ["Warning: failed to strip debug info, this file keeps its debug section"] = "警告：移除偵錯資訊失敗，檔案保留偵錯區段",
    ["Warning: no start.lua inside the VFS, the original entry point cannot be resolved"] = "警告：VFS內無start.lua，無法解析原始進入點",
    ["[Basic mode] Source file: "] = "[基礎模式] 來源檔案：",
    ["[Obfuscation options] "] = "[混淆選項] ",
    ["[Rebirth:Macro]Welcome to Rebirth:Macro🥳"] = "[Rebirth:Macro]歡迎使用 Rebirth:Macro🥳",
    ["[VFS mode] Bundle file: "] = "[VFS模式] 捆綁檔案：",
    ["field names"] = "欄位名稱",
    ["none"] = "無",
    ["numbers"] = "數字",
    ["obfuscated"] = "已混淆",
    ["obfuscated (outer shell fallback)"] = "已混淆(外層殼體回退)",
    ["outer shell: failed to strip debug info"] = "外層殼體：移除偵錯資訊失敗",
    ["payload encryption"] = "負載加密",
    ["requireClass error!"] = "requireClass 錯誤！",
    ["strings"] = "字串",
    ["strip debug"] = "移除偵錯",
}
]=]

__vfs['src/configs/link/main_link.lua'] = [=[
link = {
    main_link = {
        hcr2_download_link = "https://play.google.com/store/apps/details?id=com.fingersoft.hcr2",
        Mygithub_project_link = "https://github.com/qztion/Rebirth-Macro-HCR2",
        Mygithub_link = "https://github.com/qztion"
    }
}
]=]

__vfs['src/function/ownVehicleTickValues.lua'] = [=[
ownVehicleTickValues = {
    -1.3333332539, -1.2, -1.1, -1.0, -0.9, -0.8, -0.7, -0.6, -0.5, -0.4, -0.3, -0.2, -0.1
}
]=]

__vfs['src/function/_debugAreaTool.lua'] = [=[
function _debugAreaTool()
    local sub_menu = {
        {name = L("Debugging Hook decorative_stymbol menu"), functions = "_debuggingHook_decorative_stymbol_menu"},
        {name = L("Modify decorative_stymbol"), functions = "_modify_decorative_stymbol"},
        {name = L("Github project repository"), functions = "_Github_project_repository"},
        {name = L("Compile Script Tool"), functions = "_compile_script_tool"},
        {name = L("Compile Script Tool (plus)"), functions = "_compile_script_tool_plus"},
        {name = L("Select language"), functions = "_selectLanguage"},
        {name = L("Base64 encode"), functions = "_base64_encode"},
        {name = L("Base64 decode"), functions = "_base64_decode"},
        {name = L("String to hex"), functions = "_str_to_hex"},
        {name = L("Hex to string"), functions = "_hex_to_str"},
        {name = L("Base address offset calculation"), functions = "_base_address_offset"},
        {name = L("Get all info"), functions = "_getAll_info"},
    }
    local top = MenuRecordTable[#MenuRecordTable]
    if not (top and top[1] == "_debugAreaTool") then
        table.insert(MenuRecordTable,{"_debugAreaTool"})
    end
    local itemList = {}
    for _,v in ipairs(sub_menu) do
        table.insert(itemList,v.name)
    end
    table.insert(itemList,L("Back"))
    local sel = gg.choice(itemList,0,"")
    if sel == #itemList then
        table.remove(MenuRecordTable)
        return main()
    end
    if sel then
        local target = sub_menu[sel]
        if target and target.functions then
            local path = "src/function/_debugAreaTool/"..target.functions..".lua"
            local ok = pcall(loadModule,path)
            if ok and type(_G[target.functions]) == "function" then
                _G[target.functions]()
            end
        end
    end
end

]=]

__vfs['src/function/_Exit.lua'] = [=[
function _Exit()
    local exit_main = gg.alert(L("Are you sure you want to exit Re: Macro? "), L("Yes, I'm sure I'm quitting"), L("Back main menu")) 
    if exit_main == 1 then 
        _Exit_0()
    else
        return main()
    end
end

function _Exit_0()
    print(L([[
Re:Macro
【author infomation】
    author:]]) .. info.project.author ..
L([[   
    My QQ: 3691644708
    My Github:]] .. link.main_link.Mygithub_link ..
L([[
    My Group chat: 1085784632
    My Kwai: love6273552
    My Rtk: love6273552
by · 青浊(qzt)

]]),"8047e5a754b1dafc184ad2c48a8c1f64fa7521984e20bed9fc78fb0bb4fe437b"))
    os.exit()
end
]=]

__vfs['src/function/_gameDataArea1.lua'] = [=[
function _gameDataArea1()
    local sub_menu = {
        {name = L("Own vehicle tick"), functions = "_ownVehicleTick"},
        {name = L("Modify winning streak"), functions = "_modifyWinningStreak"},
        {name = L("Get Fake Vip"), functions = "_getFakeVipMenu"},
        {name = L("Shop coin quantity"), functions = "_shopCoinQuantity"},
        {name = L("Temporary full skin"), functions = "_temporaryFullSkin"},
        {name = L("Remove the ban"), functions = "_removeBan"},
    }
    local top = MenuRecordTable[#MenuRecordTable]
    if not (top and top[1] == "_gameDataArea1") then
        table.insert(MenuRecordTable,{"_gameDataArea1"})
    end
    local itemList = {}
    for _,v in ipairs(sub_menu) do
        table.insert(itemList,v.name)
    end
    table.insert(itemList,L("Back"))
    local sel = gg.choice(itemList,0,L("Game Data Area 1\nPlease select a function"))
    if sel == #itemList then
        table.remove(MenuRecordTable)
        return main()
    end
    if sel then
        local target = sub_menu[sel]
        if target and target.functions then
            local path = "src/function/_gameDataArea1/"..target.functions..".lua"
            local ok = pcall(loadModule,path)
            if ok and type(_G[target.functions]) == "function" then
                _G[target.functions]()
            end
        end
    end
end

]=]

__vfs['src/function/_gameDataArea2.lua'] = [=[

]=]

__vfs['src/function/_gameDataArea3.lua'] = [=[

]=]

__vfs['src/function/_debugAreaTool/_base64_decode.lua'] = [=[
loadModule("src/function/_debugAreaTool/_debugAreaToolHelper.lua")

function _base64_decode()
    local rawText, promptAccepted = _requestTextInput(L("Enter the Base64 text to decode"))
    if not promptAccepted then
        return _debugAreaTool()
    end
    if not rawText then
        gg.alert(L("Invalid input"), L("Back Debug Menu"))
        return _debugAreaTool()
    end
    local decodedText = qingzhuo.base64Decode(rawText)
    if not decodedText then
        gg.alert(L("Invalid input"), L("Back Debug Menu"))
        return _debugAreaTool()
    end
    _showCopyableResult(L("Result"), decodedText)
end

]=]

__vfs['src/function/_debugAreaTool/_base64_encode.lua'] = [=[
loadModule("src/function/_debugAreaTool/_debugAreaToolHelper.lua")

function _base64_encode()
    local rawText, promptAccepted = _requestTextInput("Enter the text to encode")
    if not promptAccepted then
        return _debugAreaTool()
    end
    if not rawText then
        gg.alert(L("Invalid input"), L("Back Debug Menu"))
        return _debugAreaTool()
    end
    local encodedText = qingzhuo.base64Encode(rawText)
    if not encodedText then
        gg.alert(L("Invalid input"), L("Back Debug Menu"))
        return _debugAreaTool()
    end
    _showCopyableResult(L("Result"), encodedText)
end

]=]

__vfs['src/function/_debugAreaTool/_base_address_offset.lua'] = [=[
loadModule("src/function/_debugAreaTool/_debugAreaToolHelper.lua")
loadModule("src/function/_debugAreaTool/_base_address_offset_helper.lua")

function _base_address_offset()
    local addressKey = L("Address")
    local baseKey = L("Base address")
    local promptResult = gg.prompt({addressKey, baseKey}, {"", ""}, {"text", "text"})
    if not promptResult then
        return _debugAreaTool()
    end
    local addressValue = parseAddressValue(promptResult[1])
    local baseValue = parseAddressValue(promptResult[2])
    if not addressValue or not baseValue then
        gg.alert(L("Invalid input"), L("Back Debug Menu"))
        return _debugAreaTool()
    end
    if baseValue > addressValue then
        gg.alert(L("The base address must not be greater than the address"), L("Back Debug Menu"))
        return _debugAreaTool()
    end
    local offsetValue = addressValue - baseValue
    local hexText = "0x" .. string.format("%X", offsetValue)
    local decimalText = string.format("%d", offsetValue)
    local dialogText = L("Offset Result") .. "\n\n" .. L("Hexadecimal") .. ": " .. hexText .. "\n" .. L("Decimal") .. ": " .. decimalText
    local selectedButton = gg.alert(dialogText, L("Copy Hexadecimal"), L("Copy Decimal"), L("Back Debug Menu"))
    if selectedButton == 1 then
        gg.copyText(hexText)
        gg.toast(L("Copied!"))
    elseif selectedButton == 2 then
        gg.copyText(decimalText)
        gg.toast(L("Copied!"))
    else
        return _debugAreaTool()
    end
end

]=]

__vfs['src/function/_debugAreaTool/_base_address_offset_helper.lua'] = [=[
function parseAddressValue(rawText)
    if type(rawText) ~= "string" then
        return nil
    end
    local text = rawText:gsub("%s+", "")
    if text == "" then
        return nil
    end
    if text:match("^0[xX][0-9A-Fa-f]+$") then
        return tonumber(text:sub(3), 16)
    end
    if text:match("^[0-9]+$") then
        return tonumber(text, 10)
    end
    if text:match("^[0-9A-Fa-f]+$") then
        return tonumber(text, 16)
    end
    return nil
end

]=]

__vfs['src/function/_debugAreaTool/_compile_script_tool.lua'] = [=[
function _compile_script_tool()
    local ret = gg.prompt({L("Select the script to be compiled")},{gg.EXT_STORAGE},{"file"})
    if not ret then return end
    local srcPath = ret[1]
    local fd = io.open(srcPath,"r")
    if not fd then print(L("Unable to read source file")) return end
    local src = fd:read("*a")
    fd:close()
    local f,err = load(src)
    if not f then print(L("Script syntax error: ")..tostring(err)) return end
    local bc = string.dump(f)
    local outPath = srcPath..".lua"
    local wfd = io.open(outPath,"wb")
    if not wfd then print(L("Unable to write to output file")) return end
    wfd:write(bc)
    wfd:close()
    print(L("Compilation completed -> ")..outPath)
end
]=]

__vfs['src/function/_debugAreaTool/_compile_script_tool_plus.lua'] = [=[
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
			local fixed, cnt = body:gsub("]= %]= ]=]", "]= ]=]")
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
		print(string.format(L("Note: repaired %d ]= ]=] escapes"), extra))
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
]=]

__vfs['src/function/_debugAreaTool/_debugAreaToolHelper.lua'] = [=[
function _requestTextInput(translationKey)
    local promptResult = gg.prompt({L(translationKey)}, {""}, {"text"})
    if not promptResult then
        return nil, false
    end
    local inputText = promptResult[1]
    if type(inputText) ~= "string" or inputText == "" then
        return nil, true
    end
    return inputText, true
end

function _showCopyableResult(dialogTitle, resultText)
    local selectedButton = gg.alert(dialogTitle .. "\n\n" .. resultText, L("Copy"), L("Back Debug Menu"))
    if selectedButton == 1 then
        gg.copyText(resultText)
        gg.toast(L("Copied!"))
    end
end

]=]

__vfs['src/function/_debugAreaTool/_debuggingHook_decorative_stymbol_menu.lua'] = [=[
function _debuggingHook_decorative_stymbol_menu()
    local sub_menu = {
        {name = L("GUI Toast") .. " : " .. tostring(ENABLE_GUI_TOAST), functions = "_ENABLE_GUI_TOAST"},
        {name = L("GUI Alert") .. " : " .. tostring(ENABLE_GUI_ALERT), functions = "_ENABLE_GUI_ALERT"},
        {name = L("GUI Choice") .. " : " .. tostring(ENABLE_GUI_CHOICE), functions = "_ENABLE_GUI_CHOICE"},
        {name = L("GUI MultiChoice") .. " : " .. tostring(ENABLE_GUI_MULTICHOICE), functions = "_ENABLE_GUI_MULTICHOICE"},
        {name = L("GUI Prompt") .. " : " .. tostring(ENABLE_GUI_PROMPT), functions = "_ENABLE_GUI_PROMPT"},
        {name = L("GUI Print") .. " : " .. tostring(ENABLE_GUI_PRINT), functions = "_ENABLE_GUI_PRINT"},
    }
    local top = MenuRecordTable[#MenuRecordTable]
    if not (top and top[1] == "_debuggingHook_decorative_stymbol_menu") then
        table.insert(MenuRecordTable,{"_debuggingHook_decorative_stymbol_menu"})
    end
    local itemList = {}
    for _,v in ipairs(sub_menu) do
        table.insert(itemList,v.name)
    end
    table.insert(itemList,L("Back"))
    local sel = gg.choice(itemList,0,"")
    if sel == #itemList then
        table.remove(MenuRecordTable)
        return _debugAreaTool()
    end
    if sel then
        local target = sub_menu[sel]
        if target and target.functions then
            local varName = target.functions:sub(2)
            _G[varName] = not _G[varName]
            local cfgPath = info.path.configs .. "gui_switch.lua"
            local f = io.open(cfgPath, "w")
            if f then
                local content = string.format(
[[ENABLE_GUI_TOAST = %s
ENABLE_GUI_ALERT = %s
ENABLE_GUI_CHOICE = %s
ENABLE_GUI_MULTICHOICE = %s
ENABLE_GUI_PROMPT = %s
ENABLE_GUI_PRINT = %s
]],
tostring(ENABLE_GUI_TOAST),
tostring(ENABLE_GUI_ALERT),
tostring(ENABLE_GUI_CHOICE),
tostring(ENABLE_GUI_MULTICHOICE),
tostring(ENABLE_GUI_PROMPT),
tostring(ENABLE_GUI_PRINT)
                )
                f:write(content)
                f:close()
            end
        end
        _debuggingHook_decorative_stymbol_menu()
    end
end

]=]

__vfs['src/function/_debugAreaTool/_getAll_info.lua'] = [=[
function _getAll_info()
local info_text = qingzhuo.getAllStringsDeep(info) .. "\n\n" .. get_info:getDump()
local info_menu = gg.alert(info_text, L("Back Debug Menu"), L("Copy"))
  if info_menu == 2 then
    gg.copyText(info_text)
    gg.toast(L("Copied!"))
  else
    return _debugAreaTool()
  end
end
]=]

__vfs['src/function/_debugAreaTool/_Github_project_repository.lua'] = [=[
function _Github_project_repository()
    local link_menu = gg.alert(L("Github project link: ") .. link.main_link.Mygithub_project_link, L("Copy"), L("Back Debug Menu"))
    if link_menu == 1 then 
        gg.copyText(link.main_link.Mygithub_project_link)
    else
        return _debugAreaTool()
    end
end
]=]

__vfs['src/function/_debugAreaTool/_hex_to_str.lua'] = [=[
loadModule("src/function/_debugAreaTool/_debugAreaToolHelper.lua")

function _hex_to_str()
    local rawText, promptAccepted = _requestTextInput(L("Enter the hex string to convert"))
    if not promptAccepted then
        return _debugAreaTool()
    end
    if not rawText then
        gg.alert(L("Invalid input"), L("Back Debug Menu"))
        return _debugAreaTool()
    end
    local convertedText = qingzhuo.hexToStr(rawText)
    if not convertedText then
        gg.alert(L("Invalid input"), L("Back Debug Menu"))
        return _debugAreaTool()
    end
    _showCopyableResult(L("Result"), convertedText)
end

]=]

__vfs['src/function/_debugAreaTool/_modify_decorative_stymbol.lua'] = [=[
function _modify_decorative_stymbol()
    local input = gg.prompt({L("Enter Emoji symbol")},{info.gui.decorative_symbol},{"text"})
    if not input then
        return _debugAreaTool()
    end
    local emojiVal = input[1]
    if not emojiVal or emojiVal == "" then
        return _debugAreaTool()
    end
    info.gui.decorative_symbol = emojiVal
    local targetSymbolSavePath = info.path.configs.."decorative_symbol.cfg"
    local fileHandle = io.open(targetSymbolSavePath,"w")
    if fileHandle then
        fileHandle:write(emojiVal)
        fileHandle:close()
    end
end



]=]

__vfs['src/function/_debugAreaTool/_selectLanguage.lua'] = [=[
function _selectLanguage()
   openLanguageSelectDialog(false)
end
]=]

__vfs['src/function/_debugAreaTool/_str_to_hex.lua'] = [=[
loadModule("src/function/_debugAreaTool/_debugAreaToolHelper.lua")

function _str_to_hex()
    local rawText, promptAccepted = _requestTextInput(L("Enter the text to convert to hex"))
    if not promptAccepted then
        return _debugAreaTool()
    end
    if not rawText then
        gg.alert(L("Invalid input"), L("Back Debug Menu"))
        return _debugAreaTool()
    end
    local hexText = qingzhuo.strToHex(rawText)
    if not hexText then
        gg.alert(L("Invalid input"), L("Back Debug Menu"))
        return _debugAreaTool()
    end
    _showCopyableResult(L("Result"), hexText)
end

]=]

__vfs['src/function/_gameDataArea1/_getFakeVipMenu.lua'] = [=[
function _getFakeVipMenu()
    local sub_menu = {
        {name = L("Enable Fake Vip"), functions = "_getFakeVip_enable"},
        {name = L("Disable Fake Vip"), functions = "_getFakeVip_disable"},
    }
    local top = MenuRecordTable[#MenuRecordTable]
    if not (top and top[1] == "_getFakeVipMenu") then
        table.insert(MenuRecordTable,{"_getFakeVipMenu"})
    end
    local itemList = {}
    for _,v in ipairs(sub_menu) do
        table.insert(itemList,v.name)
    end
    table.insert(itemList,L("Back"))
    local sel = gg.choice(itemList,0,L("Please select the switch option(_getFakeVipMenu)"))
    if sel == #itemList then
        table.remove(MenuRecordTable)
        return _gameDataArea1()
    end
    if sel then
        local target = sub_menu[sel]
        if target and target.functions then
            local path = "src/function/_gameDataArea1/_getFakeVipMenu/"..target.functions..".lua"
            local ok = pcall(loadModule,path)
            if ok and type(_G[target.functions]) == "function" then
                _G[target.functions]()
            end
        end
    end
end

]=]

__vfs['src/function/_gameDataArea1/_modifyWinningStreak.lua'] = [=[
loadModule("src/function/_gameDataArea1/_modifyWinningStreakConfig.lua")
function _modifyWinningStreak()
    local structPtr = getGameStatus
    if not structPtr or structPtr == 0 then return main() end
    local streakData = readStreakData(structPtr)
    if not streakData then return main() end
    if streakData.maxPtr == 0 then
        gg.alert(L("There is no record of the highest winning streak yet, so it cannot be modified"))
        return main()
    end
    local input = gg.prompt({L("Enter the maximum winning streak to be modified:")}, {"0"}, {"number"})
    if not input then return main() end
    modifyMaxStreak(streakData, input[1])
    gg.toast(L("Modified Success"))
end

]=]

__vfs['src/function/_gameDataArea1/_modifyWinningStreakConfig.lua'] = [=[
function readStreakData(structPtr)
    if not structPtr or structPtr == 0 then return nil end
    local streakData = {
        key = gg.getValues({{address = structPtr + 0x6AC, flags = 4}})[1].value or 0,
        curPtr = gg.getValues({{address = structPtr + 0x768, flags = 32}})[1].value or 0,
        maxPtr = gg.getValues({{address = structPtr + 0x770, flags = 32}})[1].value or 0
    }
    streakData.curVal = streakData.curPtr ~= 0 and (gg.getValues({{address = streakData.curPtr + 0x1C, flags = 4}})[1].value or 0) or 0
    streakData.maxVal = streakData.maxPtr ~= 0 and (gg.getValues({{address = streakData.maxPtr + 0x1C, flags = 4}})[1].value or 0) or 0
    return streakData
end

function modifyMaxStreak(streakData, newNum)
    if not streakData or streakData.maxPtr == 0 then return false end
    local num = math.min(2147483647, math.max(0, math.floor(newNum or 0)))
    gg.setValues({
        {address = streakData.maxPtr + 0x18, flags = 4, value = streakData.key},
        {address = streakData.maxPtr + 0x1C, flags = 4, value = num},
        {address = streakData.maxPtr + 0x20, flags = 4, value = 0},
        {address = streakData.maxPtr + 0x24, flags = 4, value = 0}
    })
    return true
end

]=]

__vfs['src/function/_gameDataArea1/_ownVehicleTick.lua'] = [=[
loadModule("src/function/_gameDataArea1/_ownVehicleTick/ownVehicleTickValues.lua")
loadModule("src/function/_gameDataArea1/_ownVehicleTick/getVehicleTickBase.lua")
function _ownVehicleTick()
    local subMenu = {}
    table.insert(subMenu, {name = L("Custom vehicle tick"), value = true})
    for _, val in ipairs(ownVehicleTickValues) do
        table.insert(subMenu, {name = L("Set vehicle tick to ") .. val, value = val})
    end

    local top = MenuRecordTable[#MenuRecordTable]
    if not (top and top[1] == "_ownVehicleTick") then
        table.insert(MenuRecordTable, {"_ownVehicleTick"})
    end

    local itemList = {}
    for _, v in ipairs(subMenu) do
        table.insert(itemList, v.name)
    end
    table.insert(itemList, L("Back"))

    local sel = gg.choice(itemList, 0, L("Own Vehicle Tick \nPlease select a function"))
    if sel == #itemList then
        table.remove(MenuRecordTable)
        return main()
    end
    if sel then
        local target = subMenu[sel]
        if target then
            local path = "src/function/_gameDataArea1/_ownVehicleTick/modifyVehicleTick.lua"
            local ok = pcall(loadModule, path)
            if ok and type(_G.modifyVehicleTick) == "function" then
                _G.modifyVehicleTick(target.value)
            end
        end
    end
end
]=]

__vfs['src/function/_gameDataArea1/_removeBan.lua'] = [=[
loadModule("src/function/_gameDataArea1/_removeBan/_removeBan_core.lua")

function _removeBan()
    local main_clause = gg.alert(L("Have you already banned it?\n\nIf you have been banned,Please read this clause :\n\n1.You were not successfully unbanned on the server\n2.Without being banned, using this feature may result in your account being banned from the leaderboard, and it may also cause the adventure mode to not be star rated\n3.After using this feature, your account may not be able to connect to the internet"), L("I have read this clause.And prepare to Activate it"), L("I haven't been banned yet.don't use this feature and exit"))
    if main_clause == 1 then
        _removeBan_core()
    else
    return _gameDataArea1()
    end
end
]=]

__vfs['src/function/_gameDataArea1/_shopCoinQuantity.lua'] = [=[
_getCoinData = loadModule("src/function/_gameDataArea1/_shopCoinQuantity/_getCoinData.lua") or _getCoinData()
function _shopCoinQuantity()
    local promptResponse = gg.prompt({L("Please enter coin quantity"), L("Please enter price")}, {"10000000", "1"}, {"number", "number"})
    if promptResponse == nil then
        return
    end
    local validCoinAddressList = _getCoinData
    if #validCoinAddressList == 0 then
        return
    end
    local floatWriteVal = promptResponse[1]
    local dwordWriteVal = promptResponse[2]
    local numFloat = tonumber(floatWriteVal)
    local numDword = tonumber(dwordWriteVal)
    local fMin, fMax = -3.402823466e38, 3.402823466e38
    local iMin, iMax = -2147483648, 2147483647
    if not numFloat or not numDword then
        return
    end
    if numFloat < fMin or numFloat > fMax or numDword < iMin or numDword > iMax then
        return
    end
    local prepareWriteEntryList = {}
    for i = 1, #validCoinAddressList do
        local baseFrom33 = validCoinAddressList[i].address
        local floatAddr = baseFrom33 - 0x4
        local dwordAddr = baseFrom33 - 0x8
        local floatEntry = {address = floatAddr, flags = gg.TYPE_FLOAT, value = floatWriteVal}
        local dwordEntry = {address = dwordAddr, flags = gg.TYPE_DWORD, value = dwordWriteVal}
        table.insert(prepareWriteEntryList, floatEntry)
        table.insert(prepareWriteEntryList, dwordEntry)
    end
    gg.setValues(prepareWriteEntryList)
end

]=]

__vfs['src/function/_gameDataArea1/_temporaryFullSkin.lua'] = [=[
function _temporaryFullSkin()
    local sub_menu = {
        {name = L("Enable Temporary Full Skin"), functions = "_temporaryFullSkin_enable"},
        {name = L("Disable Temporary Full Skin"), functions = "_temporaryFullSkin_disable"},
        {name = L("Enable Temporary Full Skin (general)"), functions = "_temporaryFullSkin_enable_general"},
        {name = L("Disable Temporary Full Skin (general)"), functions = "_temporaryFullSkin_disable_general"},
    }
    local top = MenuRecordTable[#MenuRecordTable]
    if not (top and top[1] == "_temporaryFullSkin") then
        table.insert(MenuRecordTable,{"_temporaryFullSkin"})
    end
    local itemList = {}
    for _,v in ipairs(sub_menu) do
        table.insert(itemList,v.name)
    end
    table.insert(itemList,L("Back"))
    local sel = gg.choice(itemList,0,L("Please select the switch option(_temporaryFullSkin)\n-- suitable for arm_v8a!"))
    if sel == #itemList then
        table.remove(MenuRecordTable)
        return _gameDataArea1()
    end
    if sel then
        local target = sub_menu[sel]
        if target and target.functions then
            local path = "src/function/_gameDataArea1/_temporaryFullSkin/"..target.functions..".lua"
            local ok = pcall(loadModule,path)
            if ok and type(_G[target.functions]) == "function" then
                _G[target.functions]()
            end
        end
    end
end

]=]

__vfs['src/function/_gameDataArea1/_getFakeVipMenu/_getFakeVip_disable.lua'] = [=[
function _getFakeVip_disable()
    local game_status_pointerList = gg.getValues({{ address = getGameStatus + 0x3A8, flags = 32}})
    if game_status_pointerList[1] == nill then
       gg.alert(L("Pointer not found!"))
        return _gameDataArea1()
    end
    local game_status_pointer = game_status_pointerList[1].value
    if game_status_pointer == nil or game_status_pointer == 0 then 
        return
    end
    local game_status_fakeVip = {{ address = game_status_pointer + 0x2C, flags = 4, value = 0}}
    gg.setValues(game_status_fakeVip)
    gg.addListItems(game_status_fakeVip)
    gg.toast(L("Fake Vip Unlock Succes!"))
end


]=]

__vfs['src/function/_gameDataArea1/_getFakeVipMenu/_getFakeVip_enable.lua'] = [=[
function _getFakeVip_enable()
    local game_status_pointerList = gg.getValues({{ address = getGameStatus + 0x3A8, flags = 32}})
    if game_status_pointerList[1] == nill then
       gg.alert(L("Pointer not found!"))
        return _gameDataArea1()
    end
    local game_status_pointer = game_status_pointerList[1].value
    if game_status_pointer == nil or game_status_pointer == 0 then 
        return
    end
    local game_status_fakeVip = {{ address = game_status_pointer + 0x2C, flags = 4, value = 1}}
    gg.setValues(game_status_fakeVip)
    gg.addListItems(game_status_fakeVip)
    gg.toast(L("Fake Vip Unlock Succes!"))
end


]=]

__vfs['src/function/_gameDataArea1/_ownVehicleTick/getVehicleTickBase.lua'] = [=[
function getVehicleTickBase()
    gg.clearResults()
    gg.setRanges(8)
    gg.searchNumber("42C8000041200000h", gg.TYPE_QWORD)
    local res = gg.getResults(1)
    if #res <= 0 then
        return nil
    end
    local baseAddr = res[1].address - 0x4
    return baseAddr
end

return getVehicleTickBase

]=]

__vfs['src/function/_gameDataArea1/_ownVehicleTick/modifyVehicleTick.lua'] = [=[
getVehicleTickBase = getVehicleTickBase or loadModule("src/function/_gameDataArea1/_ownVehicleTick/getVehicleTickBase.lua")

function modifyVehicleTick(passedValue)
    local targetAddr = getVehicleTickBase()
    if not targetAddr then
        gg.toast(L("Failed to acquire memory address"))
        return
    end

    local readResult = gg.getValues({{address = targetAddr, flags = gg.TYPE_FLOAT}})

    local currentValue = readResult[1].value
    local applyValue = passedValue

    if passedValue == true then
        local promptRet = gg.prompt({L("Please enter vehicle tick")}, {tostring(currentValue)}, {"number"})
        if not promptRet then
            return _ownVehicleTick()
        end
        applyValue = tonumber(promptRet[1])
        if not applyValue then
            return
        end
    end

    gg.setValues({{address = targetAddr, value = applyValue, flags = gg.TYPE_FLOAT}})
    gg.toast(L("Vehicle tick set to " .. applyValue))
end

_G.modifyVehicleTick = modifyVehicleTick
]=]

__vfs['src/function/_gameDataArea1/_ownVehicleTick/ownVehicleTickValues.lua'] = [=[
ownVehicleTickValues = {-1.13333332539, -1.12, -1.05, -1.0, -0.9, -0.8, -0.7, -0.6, -0.5, -0.4, -0.3, -0.2, -0.1}
]=]

__vfs['src/function/_gameDataArea1/_removeBan/_removeBan_core.lua'] = [=[
function _removeBan_core()
    gg.setRanges(8)
    gg.clearResults()
    gg.searchNumber("~A8 LSR W0, W8, #0x7",gg.TYPE_DWORD)
    local searchResult=gg.getResults(1)[1]
    if not searchResult then
      gg.alert(L("No search results!"))
      return _gameDataArea1()
    end
    local addr1=searchResult.address - 0xC
    local modifyTable1={{address=addr1,flags=gg.TYPE_DWORD,value="~A8 RET"}}
    gg.setValues(modifyTable1)
    local addr2=searchResult.address - 0x10
    local modifyTable2={{address=addr2,flags=gg.TYPE_DWORD,value="~A8 MOV W0, WZR"}}
    gg.setValues(modifyTable2)
    gg.alert(L("Removed ban Success"))
end
]=]

__vfs['src/function/_gameDataArea1/_shopCoinQuantity/_getCoinData.lua'] = [=[
function _getCoinData()
    gg.clearResults()
    gg.clearList()
    gg.setRanges(4)
    gg.searchNumber("h 10 63 6F 6E 76 65 72 74")
    gg.refineNumber("16",gg.TYPE_BYTE)
    local resultCount = gg.getResultsCount()
    local searchResultList = gg.getResults(resultCount)
    local prepareReadEntryList = {}
    for i = 1, #searchResultList do
        table.insert(prepareReadEntryList, {address = searchResultList[i].address + 0x20, flags = gg.TYPE_DWORD})
    end
    local readResultEntryList = gg.getValues(prepareReadEntryList)
    local filterFinalEntryList = {}
    for i = 1, #readResultEntryList do
        if type(readResultEntryList[i])=="table" and readResultEntryList[i].value == 33 then
            local addrStore33 = searchResultList[i].address + 0x20
            table.insert(filterFinalEntryList, {address = addrStore33})
        end
    end
    return filterFinalEntryList
end



]=]

__vfs['src/function/_gameDataArea1/_temporaryFullSkin/_temporaryFullSkin_disable.lua'] = [=[
function _temporaryFullSkin_disable()
    qingzhuo.baseAddressModification(info.game.lib,true,1,cd.fake_skin_offset,gg.TYPE_DWORD,"~A8 MOV W0, WZR",false)
    gg.toast(L("Disable Temporary Full Skin!"))
end
]=]

__vfs['src/function/_gameDataArea1/_temporaryFullSkin/_temporaryFullSkin_disable_general.lua'] = [=[
function _temporaryFullSkin_disable_general()
    qingzhuo.searchNumberModify(true, false, 8, 3035148935904622209, 32, nil, 32, true, 5944751646994069121, 32)
    gg.toast(L("Disable Temporary Full Skin!"))
end
]=]

__vfs['src/function/_gameDataArea1/_temporaryFullSkin/_temporaryFullSkin_enable.lua'] = [=[
function _temporaryFullSkin_enable()
    qingzhuo.baseAddressModification(info.game.lib,true,1,cd.fake_skin_offset,gg.TYPE_DWORD,"~A8 MOV W0, #0x1",false)
    gg.toast(L("Temporary Full Skin Unlock Succes!"))
end
]=]

__vfs['src/function/_gameDataArea1/_temporaryFullSkin/_temporaryFullSkin_enable_general.lua'] = [=[
function _temporaryFullSkin_enable_general()
    qingzhuo.searchNumberModify(true, false, 8, 5944751646994069121, 32, nil, 32, true, 3035148935904622209, 32)
    gg.toast(L("Temporary Full Skin Unlock Succes!"))
end
]=]

__vfs['src/getGameData/getGameStatus.lua'] = [=[
function getGameStatus()
	gg.clearResults()
	local gameStatusRange = { gg.REGION_C_ALLOC, gg.REGION_OTHER }
	local baseGameStatus = 0
	for i = 1, 2 do
		gg.setRanges(gameStatusRange[i])
		gg.searchNumber(":startup_count", 1)
		gg.refineNumber(":s", 1)
		local getResult = gg.getResults(gg.getResultsCount())
		gg.clearResults()
		if #getResult > 0 then
			local getFirstPointer = gg.getValues({ { address = (getResult[1].address - 0x1) + 0x20, flags = 32 } })[1].value
			baseGameStatus = getFirstPointer + 0x10
			break
		elseif #getResult == 0 and i == 2 then
			gg.alert(L("No Results"))
			baseGameStatus = 0
		end
	end
	if baseGameStatus == 0 then
		return 0
	end
	local getPointer = gg.getValues({ { address = baseGameStatus + 0x70, flags = 32 } })
	return getPointer[1].value
end

]=]

__vfs['src/main/main.lua'] = [=[
function main()
    local main_menu = {
        {name = L("Debug Area"), functions = "_debugAreaTool"},
        {name = L("Game Data Area 1"), functions = "_gameDataArea1"},
        --{name = L("Game Data Area 2"), functions = "_gameDataArea2"},
        --{name = L("Gama Data Area 3"), functions = "_gameDataArea3"},
        --{name = L("Cup Modification Area"), functions = "_cupModificationArea"},
        {name = L("Exit"), functions = "_Exit"},
    }
    local top = MenuRecordTable[#MenuRecordTable]
    if not (top and top[1] == "main") then
        table.insert(MenuRecordTable,{"main"})
    end
    local itemList = {}
    for _,v in ipairs(main_menu) do
        table.insert(itemList,v.name)
    end
    local sel = gg.choice(itemList,0,L("[Rebirth:Macro]Welcome to Rebirth:Macro🥳"))
    if sel then
        local target = main_menu[sel]
        if target and target.functions then
            local path = "src/function/"..target.functions..".lua"
            local ok = pcall(loadModule,path)
            if ok and type(_G[target.functions]) == "function" then
                _G[target.functions]()
            end
        end
    end
end



]=]


local _scriptDir   = gg.getFile():match("(.*/)") or ""
local _moduleCache = {}
local _moduleLoaded = {}
MenuRecordTable = {}

loadModule = function(name)
	local key = name:gsub("^%./", "")
	if not key:match("%.lua$") then key = key .. ".lua" end
	local path = key

	if _moduleLoaded[path] then
		return _moduleCache[path]
	end

	if __vfs[path] then
		local chunk, err = load(__vfs[path], "vfs:"..path)
		if not chunk then
			print("VFS load error: "..tostring(err))
			return nil
		end
		local ret = chunk()
		_moduleCache[path] = ret
		_moduleLoaded[path] = true
		return ret
	end

	local diskPath = _scriptDir .. path
	local ok, chunkRet = pcall(dofile, diskPath)
	if not ok then
		return nil
	end
	_moduleCache[path] = chunkRet
	_moduleLoaded[path] = true
	return chunkRet
end


local _ok, _err = pcall(loadModule, "core/Initialize_allocation.lua")
loadModule("src/main/main.lua")
if not _ok then
	gg.alert("Errors: Initialization module missing\n\n" .. tostring(_err))
	os.exit()
end

while true do
	gg.sleep(100)
	if gg.isVisible(true) then
		gg.setVisible(false)
		local lastFunctionMenu = MenuRecordTable[#MenuRecordTable]
		if lastFunctionMenu then
			qingzhuo.executeFunction(lastFunctionMenu[1], lastFunctionMenu[2])
		else
			main()
		end
	end
end
