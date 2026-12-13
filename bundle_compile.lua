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
