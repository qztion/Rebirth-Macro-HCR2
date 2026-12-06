-- Packed by bundle.py  •  2026-12-06 18:13:39
-- Do not edit — regenerate with:  python bundle.py

local __vfs = {}

__vfs['start.lua'] = [=[
local _scriptDir   = gg.getFile():match("(.*/)") or ""
local _moduleCache = {}
local _moduleLoaded = {}
loadModule = function(name)
	local key = name:gsub("^%./", "")
	if not key:match("%.lua$") then key = key .. ".lua" end
	local path = _scriptDir .. key
	if _moduleLoaded[path] then return _moduleCache[path] end

	local ok, chunk = pcall(dofile, path)
	if not ok then
		print("Error: module load failed -> "..path)
		return nil
	end

	_moduleCache[path] = chunk
	_moduleLoaded[path] = true
	return chunk
end

local _ok, _err = pcall(loadModule, "core/Initialize_allocation.lua")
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
]=]

__vfs['core/Initialize_allocation.lua'] = [=[
qingzhuo = {}
loadMods = {
    _hasRunSetup = false,
    loadedVfsSet = {}
}

TagVariablesInTheBackgroundOfTheLoopMenu = 0
MenuRecordTable = {}


module_name_list = {
	"getAllStringsDeep",
	"base64Encode-base64Decode",
	"strToHex-hexToStr",
	"searchNumberModify",
	"createFolder",
	"findFunction",
	"executeFunction",
	"tableToString",
	"get_info_getDump",
	"characterToFlagConversion"
}

--[[module_name_list_boot = {
	"application_process_check",
	"memory_judgment",
	"boot_decryption",
	"boot_encryption"
	"load_mod",
}]]





loadModule("core/info/info.lua")
loadModule("core/info/get_info.lua")
loadModule("src/configs/link/main_link.lua")
loadModule("core/module/tool/master_control.lua")
loadModule("core/module/tool/boot/load_mod.lua")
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
        info.gui.decorative_symbol = "⚡"
    end
end
]=]

__vfs['core/info/info.lua'] = [=[
info = {
   project = {
       name = "Rebirth:Macro-HCR2",
       version = "1.2",
       author = "Qzt",
       abbreviated_name = "re:macro",
       internal_version = "c34a046db5a65664bb6cb27436dea64bd537122ealpha_1.2",
       internal_version_num = "12a"
   },
   game = {
       name = "Hill Climb Racing 2",
       package = "com.fingersoft.hcr2",
       lib = "libcocos2dcpp.so",
       target_version = "1.76.1",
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

__vfs['core/module/tool/master_control.lua'] = [=[
base_dir = "core/module/tool/qingzhuo/"
base_dir_boot = "core/module/tool/boot/"
for _, base_name in ipairs(module_name_list) do
	pcall(loadModule, base_dir .. base_name .. ".lua")
end

--[[for _, base_name_boot in ipairs(module_name_list_boot) do
	pcall(loadModule, base_dir2 .. base_name_boot .. ".lua")
end]]
]=]

__vfs['core/module/tool/qingzhuo/base64Encode-base64Decode.lua'] = [=[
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

__vfs['core/module/tool/qingzhuo/characterToFlagConversion.lua'] = [=[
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

__vfs['core/module/tool/qingzhuo/createFolder.lua'] = [=[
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

__vfs['core/module/tool/qingzhuo/findFunction.lua'] = [=[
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

__vfs['core/module/tool/qingzhuo/executeFunction.lua'] = [=[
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

__vfs['core/module/tool/qingzhuo/get_info_getDump.lua'] = [=[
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

__vfs['core/module/tool/qingzhuo/getAllStringsDeep.lua'] = [=[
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

__vfs['core/module/tool/qingzhuo/load_mod.lua'] = [=[

]=]

__vfs['core/module/tool/qingzhuo/searchNumberModify.lua'] = [=[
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

__vfs['core/module/tool/qingzhuo/strToHex-hexToStr.lua'] = [=[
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

__vfs['core/module/tool/qingzhuo/tableToString.lua'] = [=[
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

__vfs['core/module/tool/boot/load_mod.lua'] = [=[
--Abandoned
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

function openLanguageSelectDialog()
    local checkPath = "/sdcard/re_macro/configs/language.cfg"
    local f = io.open(checkPath, "r")
    local valid = false
    if f then
        local content = f:read("*a")
        f:close()
        local trimContent = content:match("^%s*(.*)%s*$")
        if trimContent and trimContent ~= "" then
            valid = true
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
    local selectedIdx = gg.choice(displayItems, 0, L("Please select a language"))
    if selectedIdx == nil then
        return
    end
    local targetLang = backendLangCodes[selectedIdx]
    if targetLang ~= nil then
        setLanguage(targetLang)
    end
end

]=]

__vfs['src/configs/lang/de_de.lua'] = [=[
return {
    ["Back"] = "Zurück",
    ["Back Debug Menu"] = "Zurück zum Debug-Menü",
    ["Copied!"] = "Kopiert!",
    ["Copy"] = "Kopieren",
    ["Cup Modification Area"] = "Bereich für Pokal-Änderungen",
    ["Custom vehicle tick"] = "Benutzerdefinierter Fahrzeug-Tick",
    ["Debug Area"] = "Debug-Bereich",
    ["Debugging Hook decorative_stymbol menu"] = "Hook decorative_stymbol Debug-Menü",
    ["Disable Fake Vip"] = "Falschen VIP deaktivieren",
    ["Enable Fake Vip"] = "Falschen VIP aktivieren",
    ["Enter Emoji symbol"] = "Emoji-Symbol eingeben",
    ["Enter the maximum winning streak to be modified:"] = "Maximale Siegesserie zur Änderung eingeben:",
    ["Error: Decode failed, input must be string type."] = "Fehler: Dekodierung fehlgeschlagen, Eingabe muss ein String sein.",
    ["Error: Decode failed, invalid base64 character."] = "Fehler: Dekodierung fehlgeschlagen, ungültiges Base64-Zeichen.",
    ["Error: Decode failed, invalid base64 length."] = "Fehler: Dekodierung fehlgeschlagen, ungültige Base64-Länge.",
    ["Error: Encode failed, input must be string type."] = "Fehler: Kodierung fehlgeschlagen, Eingabe muss ein String sein.",
    ["Error: hexToStr failed, contains invalid hex character."] = "Fehler: Umwandlung von Hex in String fehlgeschlagen, enthält ungültiges Hex-Zeichen.",
    ["Error: hexToStr failed, hex string length invalid."] = "Fehler: Umwandlung von Hex in String fehlgeschlagen, ungültige Hex-String-Länge.",
    ["Error: hexToStr failed, input must be string type."] = "Fehler: Umwandlung von Hex in String fehlgeschlagen, Eingabe muss ein String sein.",
    ["Error: strToHex failed, input must be string type."] = "Fehler: Umwandlung von String in Hex fehlgeschlagen, Eingabe muss ein String sein.",
    ["Exit"] = "Beenden",
    ["Failed to acquire memory address"] = "Speicheradresse konnte nicht abgerufen werden",
    ["Fake Vip Unlock Succes!"] = "Falscher VIP erfolgreich entsperrt!",
    ["GUI Alert"] = "GUI-Warnung",
    ["GUI Choice"] = "GUI-Auswahl",
    ["GUI MultiChoice"] = "GUI-Mehrfachauswahl",
    ["GUI Print"] = "GUI-Ausgabe",
    ["GUI Prompt"] = "GUI-Eingabeaufforderung",
    ["GUI Toast"] = "GUI-Benachrichtigung",
    ["Gama Data Area 3"] = "Spieldatenbereich 3",
    ["Game Data Area 1"] = "Spieldatenbereich 1",
    ["Game Data Area 1\nPlease select a function"] = "Spieldatenbereich 1\nBitte eine Funktion auswählen",
    ["Game Data Area 2"] = "Spieldatenbereich 2",
    ["Get Fake Vip"] = "Falschen VIP abrufen",
    ["Get all info"] = "Alle Informationen abrufen",
    ["Github project link: "] = "Github-Projektlink: ",
    ["Github project repository"] = "Github-Projekt-Repository",
    ["Have you already banned it?\n\nIf you have been banned,Please read this clause :\n\n1.You were not successfully unbanned on the server\n2.Without being banned, using this feature may result in your account being banned from the leaderboard, and it may also cause the adventure mode to not be star rated\n3.After using this feature, your account may not be able to connect to the internet"] = "Wurdest du bereits gesperrt?\n\nWenn du gesperrt bist, lies diesen Hinweis:\n\n1. Die Sperre kann auf dem Server nicht aufgehoben werden\n2. Wenn du nicht gesperrt bist, kann die Nutzung dieser Funktion zur Sperrung deines Accounts in der Bestenliste führen, außerdem erhältst du im Abenteuermodus möglicherweise keine Sterne\n3. Nach Nutzung dieser Funktion kann sich dein Account möglicherweise nicht mehr mit dem Internet verbinden",
    ["I have read this clause.And prepare to Activate it"] = "Ich habe diesen Hinweis gelesen und bin bereit, ihn zu aktivieren",
    ["I haven't been banned yet.don't use this feature and exit"] = "Ich bin noch nicht gesperrt, nutze diese Funktion nicht und beende",
    ["Modified Success"] = "Änderung erfolgreich",
    ["Modify decorative_stymbol"] = "decorative_stymbol ändern",
    ["Modify winning streak"] = "Siegesserie ändern",
    ["No Results"] = "Keine Ergebnisse",
    ["No search results!"] = "Keine Suchergebnisse!",
    ["Own Vehicle Tick \nPlease select a function"] = "Eigener Fahrzeug-Tick\nBitte eine Funktion auswählen",
    ["Own vehicle tick"] = "Eigener Fahrzeug-Tick",
    ["Please enter vehicle tick"] = "Fahrzeug-Tick eingeben",
    ["Please select a language"] = "Bitte eine Sprache auswählen",
    ["Please select the switch option(_getFakeVipMenu)"] = "Bitte die Umschaltoption auswählen(_getFakeVipMenu)",
    ["Pointer not found!"] = "Zeiger nicht gefunden!",
    ["Remove the ban"] = "Sperre aufheben",
    ["Removed ban Success"] = "Sperre erfolgreich aufgehoben",
    ["Set vehicle tick to "] = "Fahrzeug-Tick setzen auf ",
    ["There is no record of the highest winning streak yet, so it cannot be modified"] = "Es gibt noch keinen Eintrag für die maximale Siegesserie, daher kann sie nicht geändert werden",
    ["[Rebirth:Macro]Welcome to Rebirth:Macro🥳"] = "[Rebirth:Macro] Willkommen bei Rebirth:Macro🥳",
}

]=]

__vfs['src/configs/lang/en_us.lua'] = [=[
return {
    ["Back"] = "Back",
    ["Back Debug Menu"] = "Back Debug Menu",
    ["Copied!"] = "Copied!",
    ["Copy"] = "Copy",
    ["Cup Modification Area"] = "Cup Modification Area",
    ["Custom vehicle tick"] = "Custom vehicle tick",
    ["Debug Area"] = "Debug Area",
    ["Debugging Hook decorative_stymbol menu"] = "Debugging Hook decorative_stymbol menu",
    ["Disable Fake Vip"] = "Disable Fake Vip",
    ["Enable Fake Vip"] = "Enable Fake Vip",
    ["Enter Emoji symbol"] = "Enter Emoji symbol",
    ["Enter the maximum winning streak to be modified:"] = "Enter the maximum winning streak to be modified:",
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
    ["Fake Vip Unlock Succes!"] = "Fake Vip Unlock Succes!",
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
    ["I have read this clause.And prepare to Activate it"] = "I have read this clause.And prepare to Activate it",
    ["I haven't been banned yet.don't use this feature and exit"] = "I haven't been banned yet.don't use this feature and exit",
    ["Modified Success"] = "Modified Success",
    ["Modify decorative_stymbol"] = "Modify decorative_stymbol",
    ["Modify winning streak"] = "Modify winning streak",
    ["No Results"] = "No Results",
    ["No search results!"] = "No search results!",
    ["Own Vehicle Tick \nPlease select a function"] = "Own Vehicle Tick \nPlease select a function",
    ["Own vehicle tick"] = "Own vehicle tick",
    ["Please enter vehicle tick"] = "Please enter vehicle tick",
    ["Please select a language"] = "Please select a language",
    ["Please select the switch option(_getFakeVipMenu)"] = "Please select the switch option(_getFakeVipMenu)",
    ["Pointer not found!"] = "Pointer not found!",
    ["Remove the ban"] = "Remove the ban",
    ["Removed ban Success"] = "Removed ban Success",
    ["Set vehicle tick to "] = "Set vehicle tick to ",
    ["There is no record of the highest winning streak yet, so it cannot be modified"] = "There is no record of the highest winning streak yet, so it cannot be modified",
    ["[Rebirth:Macro]Welcome to Rebirth:Macro🥳"] = "[Rebirth:Macro]Welcome to Rebirth:Macro🥳",
}
]=]

__vfs['src/configs/lang/es_es.lua'] = [=[
return {
    ["Back"] = "Volver",
    ["Back Debug Menu"] = "Volver al menú de depuración",
    ["Copied!"] = "¡Copiado!",
    ["Copy"] = "Copiar",
    ["Cup Modification Area"] = "Zona de modificación de copas",
    ["Custom vehicle tick"] = "Tick de vehículo personalizado",
    ["Debug Area"] = "Zona de depuración",
    ["Debugging Hook decorative_stymbol menu"] = "Menú de depuración Hook decorative_stymbol",
    ["Disable Fake Vip"] = "Desactivar VIP falso",
    ["Enable Fake Vip"] = "Activar VIP falso",
    ["Enter Emoji symbol"] = "Introducir emoji",
    ["Enter the maximum winning streak to be modified:"] = "Introduce la racha máxima de victorias a modificar:",
    ["Error: Decode failed, input must be string type."] = "Error: fallo al decodificar, la entrada debe ser una cadena de texto.",
    ["Error: Decode failed, invalid base64 character."] = "Error: fallo al decodificar, carácter base64 no válido.",
    ["Error: Decode failed, invalid base64 length."] = "Error: fallo al decodificar, longitud base64 no válida.",
    ["Error: Encode failed, input must be string type."] = "Error: fallo al codificar, la entrada debe ser una cadena de texto.",
    ["Error: hexToStr failed, contains invalid hex character."] = "Error: fallo al convertir hex a texto, contiene carácter hexadecimal no válido.",
    ["Error: hexToStr failed, hex string length invalid."] = "Error: fallo al convertir hex a texto, longitud de cadena hex no válida.",
    ["Error: hexToStr failed, input must be string type."] = "Error: fallo al convertir hex a texto, la entrada debe ser una cadena de texto.",
    ["Error: strToHex failed, input must be string type."] = "Error: fallo al convertir texto a hex, la entrada debe ser una cadena de texto.",
    ["Exit"] = "Salir",
    ["Failed to acquire memory address"] = "No se pudo obtener la dirección de memoria",
    ["Fake Vip Unlock Succes!"] = "¡VIP falso desbloqueado correctamente!",
    ["GUI Alert"] = "Alerta GUI",
    ["GUI Choice"] = "Selección GUI",
    ["GUI MultiChoice"] = "Selección múltiple GUI",
    ["GUI Print"] = "Salida GUI",
    ["GUI Prompt"] = "Solicitud de entrada GUI",
    ["GUI Toast"] = "Notificación GUI",
    ["Gama Data Area 3"] = "Zona de datos del juego 3",
    ["Game Data Area 1"] = "Zona de datos del juego 1",
    ["Game Data Area 1\nPlease select a function"] = "Zona de datos del juego 1\nSelecciona una función",
    ["Game Data Area 2"] = "Zona de datos del juego 2",
    ["Get Fake Vip"] = "Obtener VIP falso",
    ["Get all info"] = "Obtener toda la información",
    ["Github project link: "] = "Enlace del proyecto Github: ",
    ["Github project repository"] = "Repositorio del proyecto Github",
    ["Have you already banned it?\n\nIf you have been banned,Please read this clause :\n\n1.You were not successfully unbanned on the server\n2.Without being banned, using this feature may result in your account being banned from the leaderboard, and it may also cause the adventure mode to not be star rated\n3.After using this feature, your account may not be able to connect to the internet"] = "¿Ya te han baneado?\n\nSi estás baneado, lee esta cláusula:\n\n1. El servidor no quitará el baneo\n2. Si no estás baneado, usar esta función puede provocar el baneo de tu cuenta en la tabla de clasificación, además de que el modo aventura podría no otorgar estrellas\n3. Después de usar esta función, tu cuenta podría no conectarse a internet",
    ["I have read this clause.And prepare to Activate it"] = "He leído esta cláusula y estoy listo para activarlo",
    ["I haven't been banned yet.don't use this feature and exit"] = "Aún no estoy baneado, no usaré esta función y saldré",
    ["Modified Success"] = "Modificación exitosa",
    ["Modify decorative_stymbol"] = "Modificar decorative_stymbol",
    ["Modify winning streak"] = "Modificar racha de victorias",
    ["No Results"] = "Sin resultados",
    ["No search results!"] = "¡Sin resultados de búsqueda!",
    ["Own Vehicle Tick \nPlease select a function"] = "Tick de vehículo propio\nSelecciona una función",
    ["Own vehicle tick"] = "Tick de vehículo propio",
    ["Please enter vehicle tick"] = "Introduce el tick del vehículo",
    ["Please select a language"] = "Selecciona un idioma",
    ["Please select the switch option(_getFakeVipMenu)"] = "Selecciona la opción de alternancia(_getFakeVipMenu)",
    ["Pointer not found!"] = "¡Puntero no encontrado!",
    ["Remove the ban"] = "Quitar el baneo",
    ["Removed ban Success"] = "Baneo eliminado correctamente",
    ["Set vehicle tick to "] = "Establecer tick del vehículo en ",
    ["There is no record of the highest winning streak yet, so it cannot be modified"] = "Todavía no existe un registro de la racha máxima de victorias, no se puede modificar",
    ["[Rebirth:Macro]Welcome to Rebirth:Macro🥳"] = "[Rebirth:Macro] Bienvenido a Rebirth:Macro🥳",
}

]=]

__vfs['src/configs/lang/fr_fr.lua'] = [=[
return {
    ["Back"] = "Retour",
    ["Back Debug Menu"] = "Retour au menu de débogage",
    ["Copied!"] = "Copié !",
    ["Copy"] = "Copier",
    ["Cup Modification Area"] = "Zone de modification des coupes",
    ["Custom vehicle tick"] = "Tick de véhicule personnalisé",
    ["Debug Area"] = "Zone de débogage",
    ["Debugging Hook decorative_stymbol menu"] = "Menu de débogage Hook decorative_stymbol",
    ["Disable Fake Vip"] = "Désactiver le faux VIP",
    ["Enable Fake Vip"] = "Activer le faux VIP",
    ["Enter Emoji symbol"] = "Saisir un emoji",
    ["Enter the maximum winning streak to be modified:"] = "Saisir la série de victoires maximale à modifier :",
    ["Error: Decode failed, input must be string type."] = "Erreur : échec du décodage, l'entrée doit être une chaîne de caractères.",
    ["Error: Decode failed, invalid base64 character."] = "Erreur : échec du décodage, caractère base64 invalide.",
    ["Error: Decode failed, invalid base64 length."] = "Erreur : échec du décodage, longueur base64 invalide.",
    ["Error: Encode failed, input must be string type."] = "Erreur : échec de l'encodage, l'entrée doit être une chaîne de caractères.",
    ["Error: hexToStr failed, contains invalid hex character."] = "Erreur : échec de la conversion hex vers chaîne, caractère hexadécimal invalide.",
    ["Error: hexToStr failed, hex string length invalid."] = "Erreur : échec de la conversion hex vers chaîne, longueur de chaîne hex invalide.",
    ["Error: hexToStr failed, input must be string type."] = "Erreur : échec de la conversion hex vers chaîne, l'entrée doit être une chaîne de caractères.",
    ["Error: strToHex failed, input must be string type."] = "Erreur : échec de la conversion chaîne vers hex, l'entrée doit être une chaîne de caractères.",
    ["Exit"] = "Quitter",
    ["Failed to acquire memory address"] = "Échec de la récupération de l'adresse mémoire",
    ["Fake Vip Unlock Succes!"] = "Faux VIP débloqué avec succès !",
    ["GUI Alert"] = "Alerte GUI",
    ["GUI Choice"] = "Choix GUI",
    ["GUI MultiChoice"] = "Choix multiple GUI",
    ["GUI Print"] = "Affichage GUI",
    ["GUI Prompt"] = "Invite de saisie GUI",
    ["GUI Toast"] = "Notification GUI",
    ["Gama Data Area 3"] = "Zone de données du jeu 3",
    ["Game Data Area 1"] = "Zone de données du jeu 1",
    ["Game Data Area 1\nPlease select a function"] = "Zone de données du jeu 1\nVeuillez choisir une fonction",
    ["Game Data Area 2"] = "Zone de données du jeu 2",
    ["Get Fake Vip"] = "Obtenir le faux VIP",
    ["Get all info"] = "Obtenir toutes les informations",
    ["Github project link: "] = "Lien du projet Github : ",
    ["Github project repository"] = "Dépôt du projet Github",
    ["Have you already banned it?\n\nIf you have been banned,Please read this clause :\n\n1.You were not successfully unbanned on the server\n2.Without being banned, using this feature may result in your account being banned from the leaderboard, and it may also cause the adventure mode to not be star rated\n3.After using this feature, your account may not be able to connect to the internet"] = "Êtes-vous déjà banni ?\n\nSi vous êtes banni, veuillez lire cette clause :\n\n1. Le serveur ne pourra pas annuler le bannissement\n2. Si vous n'êtes pas banni, l'utilisation de cette fonction peut entraîner le bannissement de votre compte du classement, et le mode aventure peut ne pas attribuer d'étoiles\n3. Après avoir utilisé cette fonction, votre compte peut ne plus se connecter à Internet",
    ["I have read this clause.And prepare to Activate it"] = "J'ai lu cette clause et je suis prêt à l'activer",
    ["I haven't been banned yet.don't use this feature and exit"] = "Je ne suis pas encore banni, je n'utilise pas cette fonction et je quitte",
    ["Modified Success"] = "Modification réussie",
    ["Modify decorative_stymbol"] = "Modifier decorative_stymbol",
    ["Modify winning streak"] = "Modifier la série de victoires",
    ["No Results"] = "Aucun résultat",
    ["No search results!"] = "Aucun résultat de recherche !",
    ["Own Vehicle Tick \nPlease select a function"] = "Tick du véhicule personnel\nVeuillez choisir une fonction",
    ["Own vehicle tick"] = "Tick du véhicule personnel",
    ["Please enter vehicle tick"] = "Veuillez saisir le tick du véhicule",
    ["Please select a language"] = "Veuillez choisir une langue",
    ["Please select the switch option(_getFakeVipMenu)"] = "Veuillez sélectionner l'option de basculement(_getFakeVipMenu)",
    ["Pointer not found!"] = "Pointeur introuvable !",
    ["Remove the ban"] = "Supprimer le bannissement",
    ["Removed ban Success"] = "Bannissement supprimé avec succès",
    ["Set vehicle tick to "] = "Définir le tick du véhicule sur ",
    ["There is no record of the highest winning streak yet, so it cannot be modified"] = "Il n'existe pas encore d'enregistrement de la plus longue série de victoires, modification impossible",
    ["[Rebirth:Macro]Welcome to Rebirth:Macro🥳"] = "[Rebirth:Macro] Bienvenue sur Rebirth:Macro🥳",
}

]=]

__vfs['src/configs/lang/ja_jp.lua'] = [=[
return {
    ["Back"] = "戻る",
    ["Back Debug Menu"] = "デバッグメニューへ戻る",
    ["Copied!"] = "コピーしました！",
    ["Copy"] = "コピー",
    ["Cup Modification Area"] = "カップ編集エリア",
    ["Custom vehicle tick"] = "カスタム車両ティック",
    ["Debug Area"] = "デバッグエリア",
    ["Debugging Hook decorative_stymbol menu"] = "Hook decorative_stymbol デバッグメニュー",
    ["Disable Fake Vip"] = "偽VIPを無効化",
    ["Enable Fake Vip"] = "偽VIPを有効化",
    ["Enter Emoji symbol"] = "絵文字を入力",
    ["Enter the maximum winning streak to be modified:"] = "編集する最大連勝数を入力してください：",
    ["Error: Decode failed, input must be string type."] = "エラー：デコード失敗、入力は文字列である必要があります。",
    ["Error: Decode failed, invalid base64 character."] = "エラー：デコード失敗、無効なBase64文字が含まれています。",
    ["Error: Decode failed, invalid base64 length."] = "エラー：デコード失敗、Base64の長さが不正です。",
    ["Error: Encode failed, input must be string type."] = "エラー：エンコード失敗、入力は文字列である必要があります。",
    ["Error: hexToStr failed, contains invalid hex character."] = "エラー：hexから文字列への変換失敗、無効な16進数文字が含まれています。",
    ["Error: hexToStr failed, hex string length invalid."] = "エラー：hexから文字列への変換失敗、16進数文字列の長さが不正です。",
    ["Error: hexToStr failed, input must be string type."] = "エラー：hexから文字列への変換失敗、入力は文字列である必要があります。",
    ["Error: strToHex failed, input must be string type."] = "エラー：文字列からhexへの変換失敗、入力は文字列である必要があります。",
    ["Exit"] = "終了",
    ["Failed to acquire memory address"] = "メモリアドレスの取得に失敗しました",
    ["Fake Vip Unlock Succes!"] = "偽VIPの解除に成功！",
    ["GUI Alert"] = "GUIアラート",
    ["GUI Choice"] = "GUI選択",
    ["GUI MultiChoice"] = "GUI複数選択",
    ["GUI Print"] = "GUI出力",
    ["GUI Prompt"] = "GUI入力ダイアログ",
    ["GUI Toast"] = "GUIトースト",
    ["Gama Data Area 3"] = "ゲームデータエリア3",
    ["Game Data Area 1"] = "ゲームデータエリア1",
    ["Game Data Area 1\nPlease select a function"] = "ゲームデータエリア1\n機能を選択してください",
    ["Game Data Area 2"] = "ゲームデータエリア2",
    ["Get Fake Vip"] = "偽VIPを取得",
    ["Get all info"] = "全情報を取得",
    ["Github project link: "] = "Githubプロジェクトリンク：",
    ["Github project repository"] = "Githubプロジェクトリポジトリ",
    ["Have you already banned it?\n\nIf you have been banned,Please read this clause :\n\n1.You were not successfully unbanned on the server\n2.Without being banned, using this feature may result in your account being banned from the leaderboard, and it may also cause the adventure mode to not be star rated\n3.After using this feature, your account may not be able to connect to the internet"] = "既にBANされていますか？\n\nBANされている場合は条項をお読みください：\n\n1.サーバー側でBAN解除は行われません\n2.BANされていない状態でこの機能を使用すると、ランキングからアカウントがBANされたり、アドベンチャーモードで星が取得できなくなったりする可能性があります\n3.この機能を使用後、アカウントがインターネットに接続できなくなる場合があります",
    ["I have read this clause.And prepare to Activate it"] = "条項を読み、有効化する準備ができました",
    ["I haven't been banned yet.don't use this feature and exit"] = "まだBANされていないので、この機能を使わず終了します",
    ["Modified Success"] = "編集成功",
    ["Modify decorative_stymbol"] = "decorative_stymbolを編集",
    ["Modify winning streak"] = "連勝数を編集",
    ["No Results"] = "結果なし",
    ["No search results!"] = "検索結果がありません！",
    ["Own Vehicle Tick \nPlease select a function"] = "自車両ティック\n機能を選択してください",
    ["Own vehicle tick"] = "自車両ティック",
    ["Please enter vehicle tick"] = "車両ティックを入力してください",
    ["Please select a language"] = "言語を選択してください",
    ["Please select the switch option(_getFakeVipMenu)"] = "切り替えオプションを選択してください(_getFakeVipMenu)",
    ["Pointer not found!"] = "ポインターが見つかりません！",
    ["Remove the ban"] = "BAN解除",
    ["Removed ban Success"] = "BAN解除成功",
    ["Set vehicle tick to "] = "車両ティックを次に設定：",
    ["There is no record of the highest winning streak yet, so it cannot be modified"] = "まだ最大連勝の記録がないため編集できません",
    ["[Rebirth:Macro]Welcome to Rebirth:Macro🥳"] = "[Rebirth:Macro] Rebirth:Macroへようこそ🥳",
}

]=]

__vfs['src/configs/lang/ko_kr.lua'] = [=[
return {
    ["Back"] = "뒤로",
    ["Back Debug Menu"] = "디버그 메뉴로 돌아가기",
    ["Copied!"] = "복사됨!",
    ["Copy"] = "복사",
    ["Cup Modification Area"] = "컵 수정 영역",
    ["Custom vehicle tick"] = "사용자 지정 차량 틱",
    ["Debug Area"] = "디버그 영역",
    ["Debugging Hook decorative_stymbol menu"] = "Hook decorative_stymbol 디버그 메뉴",
    ["Disable Fake Vip"] = "가짜 VIP 비활성화",
    ["Enable Fake Vip"] = "가짜 VIP 활성화",
    ["Enter Emoji symbol"] = "이모지 기호 입력",
    ["Enter the maximum winning streak to be modified:"] = "수정할 최대 연승을 입력하세요:",
    ["Error: Decode failed, input must be string type."] = "오류: 디코딩 실패, 입력은 문자열이어야 합니다.",
    ["Error: Decode failed, invalid base64 character."] = "오류: 디코딩 실패, 유효하지 않은 base64 문자입니다.",
    ["Error: Decode failed, invalid base64 length."] = "오류: 디코딩 실패, base64 길이가 유효하지 않습니다.",
    ["Error: Encode failed, input must be string type."] = "오류: 인코딩 실패, 입력은 문자열이어야 합니다.",
    ["Error: hexToStr failed, contains invalid hex character."] = "오류: hex를 문자열로 변환 실패, 유효하지 않은 hex 문자가 포함됨.",
    ["Error: hexToStr failed, hex string length invalid."] = "오류: hex를 문자열로 변환 실패, hex 문자열 길이가 유효하지 않음.",
    ["Error: hexToStr failed, input must be string type."] = "오류: hex를 문자열로 변환 실패, 입력은 문자열이어야 합니다.",
    ["Error: strToHex failed, input must be string type."] = "오류: 문자열을 hex로 변환 실패, 입력은 문자열이어야 합니다.",
    ["Exit"] = "종료",
    ["Failed to acquire memory address"] = "메모리 주소 획득 실패",
    ["Fake Vip Unlock Succes!"] = "가짜 VIP 해제 성공!",
    ["GUI Alert"] = "GUI 알림",
    ["GUI Choice"] = "GUI 선택",
    ["GUI MultiChoice"] = "GUI 다중 선택",
    ["GUI Print"] = "GUI 출력",
    ["GUI Prompt"] = "GUI 입력창",
    ["GUI Toast"] = "GUI 토스트",
    ["Gama Data Area 3"] = "게임 데이터 영역 3",
    ["Game Data Area 1"] = "게임 데이터 영역 1",
    ["Game Data Area 1\nPlease select a function"] = "게임 데이터 영역 1\n기능을 선택하세요",
    ["Game Data Area 2"] = "게임 데이터 영역 2",
    ["Get Fake Vip"] = "가짜 VIP 가져오기",
    ["Get all info"] = "모든 정보 가져오기",
    ["Github project link: "] = "Github 프로젝트 링크: ",
    ["Github project repository"] = "Github 프로젝트 저장소",
    ["Have you already banned it?\n\nIf you have been banned,Please read this clause :\n\n1.You were not successfully unbanned on the server\n2.Without being banned, using this feature may result in your account being banned from the leaderboard, and it may also cause the adventure mode to not be star rated\n3.After using this feature, your account may not be able to connect to the internet"] = "이미 차단당하셨나요?\n\n차단당했다면 다음 조항을 읽어주세요:\n\n1. 서버에서 차단 해제가 정상적으로 이루어지지 않습니다\n2. 차단되지 않은 상태에서 이 기능을 사용하면 순위표에서 계정이 차단될 수 있으며, 모험 모드에서 별을 받지 못할 수 있습니다\n3. 이 기능 사용 후 계정이 인터넷에 연결되지 않을 수 있습니다",
    ["I have read this clause.And prepare to Activate it"] = "조항을 읽었으며 활성화할 준비가 되었습니다",
    ["I haven't been banned yet.don't use this feature and exit"] = "아직 차단되지 않았으니 이 기능을 사용하지 않고 종료합니다",
    ["Modified Success"] = "수정 성공",
    ["Modify decorative_stymbol"] = "decorative_stymbol 수정",
    ["Modify winning streak"] = "연승 수정",
    ["No Results"] = "결과 없음",
    ["No search results!"] = "검색 결과가 없습니다!",
    ["Own Vehicle Tick \nPlease select a function"] = "자차량 틱\n기능을 선택하세요",
    ["Own vehicle tick"] = "자차량 틱",
    ["Please enter vehicle tick"] = "차량 틱을 입력하세요",
    ["Please select a language"] = "언어를 선택하세요",
    ["Please select the switch option(_getFakeVipMenu)"] = "전환 옵션을 선택하세요(_getFakeVipMenu)",
    ["Pointer not found!"] = "포인터를 찾을 수 없습니다!",
    ["Remove the ban"] = "차단 해제",
    ["Removed ban Success"] = "차단 해제 성공",
    ["Set vehicle tick to "] = "차량 틱을 다음으로 설정: ",
    ["There is no record of the highest winning streak yet, so it cannot be modified"] = "아직 최대 연승 기록이 없어 수정할 수 없습니다",
    ["[Rebirth:Macro]Welcome to Rebirth:Macro🥳"] = "[Rebirth:Macro] Rebirth:Macro에 오신 것을 환영합니다🥳",
}

]=]

__vfs['src/configs/lang/zh_butmeow.lua'] = [=[
return {
    ["Back"] = "返回喵",
    ["Back Debug Menu"] = "返回调试菜单喵",
    ["Copied!"] = "已经复制好啦喵！",
    ["Copy"] = "复制喵",
    ["Cup Modification Area"] = "奖杯修改区域喵",
    ["Custom vehicle tick"] = "自定义车辆刻度喵",
    ["Debug Area"] = "调试区域喵",
    ["Debugging Hook decorative_stymbol menu"] = "调试Hook装饰符号菜单喵",
    ["Disable Fake Vip"] = "关掉假VIP喵",
    ["Enable Fake Vip"] = "开启假VIP喵",
    ["Enter Emoji symbol"] = "输入Emoji符号喵",
    ["Enter the maximum winning streak to be modified:"] = "输入要修改的最高连胜喵：",
    ["Error: Decode failed, input must be string type."] = "出错喵：解码失败，输入必须是字符串喵。",
    ["Error: Decode failed, invalid base64 character."] = "出错喵：解码失败，有无效的Base64字符喵。",
    ["Error: Decode failed, invalid base64 length."] = "出错喵：解码失败，Base64长度不对喵。",
    ["Error: Encode failed, input must be string type."] = "出错喵：编码失败，输入必须是字符串喵。",
    ["Error: hexToStr failed, contains invalid hex character."] = "出错喵：十六进制转字符串失败，有无效十六进制字符喵。",
    ["Error: hexToStr failed, hex string length invalid."] = "出错喵：十六进制转字符串失败，串的长度不对喵。",
    ["Error: hexToStr failed, input must be string type."] = "出错喵：十六进制转字符串失败，输入必须是字符串喵。",
    ["Error: strToHex failed, input must be string type."] = "出错喵：字符串转十六进制失败，输入必须是字符串喵。",
    ["Exit"] = "退出喵",
    ["Failed to acquire memory address"] = "获取内存地址失败喵",
    ["Fake Vip Unlock Succes!"] = "假VIP解锁成功喵！",
    ["GUI Alert"] = "弹窗提示喵",
    ["GUI Choice"] = "单选菜单喵",
    ["GUI MultiChoice"] = "多选菜单喵",
    ["GUI Print"] = "打印输出喵",
    ["GUI Prompt"] = "输入弹窗喵",
    ["GUI Toast"] = "浮动提示喵",
    ["Gama Data Area 3"] = "游戏数据区域3喵",
    ["Game Data Area 1"] = "游戏数据区域1喵",
    ["Game Data Area 1\nPlease select a function"] = "游戏数据区域1喵\n请选择功能喵",
    ["Game Data Area 2"] = "游戏数据区域2喵",
    ["Get Fake Vip"] = "获取假VIP喵",
    ["Get all info"] = "获取全部信息喵",
    ["Github project link: "] = "Github项目链接喵：",
    ["Github project repository"] = "Github项目仓库喵",
    ["Have you already banned it?\n\nIf you have been banned,Please read this clause :\n\n1.You were not successfully unbanned on the server\n2.Without being banned, using this feature may result in your account being banned from the leaderboard, and it may also cause the adventure mode to not be star rated\n3.After using this feature, your account may not be able to connect to the internet"] = "你已经被封禁了吗喵？\n\n如果已经被封禁，要看好条款喵：\n\n1.服务器不会帮你解除封禁喵\n2.还没被封的时候用这个功能，账号可能会被排行榜封禁，冒险模式也拿不到星星喵\n3.用完这个功能，账号说不定连不上网喵",
    ["I have read this clause.And prepare to Activate it"] = "人家看完条款啦，准备启用喵",
    ["I haven't been banned yet.don't use this feature and exit"] = "我还没有被封禁哦，不使用这个功能，退出喵",
    ["Modified Success"] = "修改成功喵",
    ["Modify decorative_stymbol"] = "修改装饰符号喵",
    ["Modify winning streak"] = "修改连胜喵",
    ["No Results"] = "没有结果喵",
    ["No search results!"] = "没有搜到结果喵！",
    ["Own Vehicle Tick \nPlease select a function"] = "自有车辆刻度喵\n请选择功能喵",
    ["Own vehicle tick"] = "自有车辆刻度喵",
    ["Please enter vehicle tick"] = "请输入车辆刻度喵",
    ["Please select a language"] = "请选择语言喵",
    ["Please select the switch option(_getFakeVipMenu)"] = "请选择开关选项喵(_getFakeVipMenu)",
    ["Pointer not found!"] = "没有找到指针喵！",
    ["Remove the ban"] = "解除封禁喵",
    ["Removed ban Success"] = "封禁解除成功喵",
    ["Set vehicle tick to "] = "把车辆刻度设置成喵 ",
    ["There is no record of the highest winning streak yet, so it cannot be modified"] = "还没有最高连胜记录，不能修改喵",
    ["[Rebirth:Macro]Welcome to Rebirth:Macro🥳"] = "[Rebirth:Macro]欢迎使用 Rebirth:Macro🥳喵",
}

]=]

__vfs['src/configs/lang/ru_ru.lua'] = [=[
return {
    ["Back"] = "Назад",
    ["Back Debug Menu"] = "Назад в меню отладки",
    ["Copied!"] = "Скопировано!",
    ["Copy"] = "Копировать",
    ["Cup Modification Area"] = "Область изменения кубков",
    ["Custom vehicle tick"] = "Пользовательский такт транспорта",
    ["Debug Area"] = "Область отладки",
    ["Debugging Hook decorative_stymbol menu"] = "Меню отладки Hook decorative_stymbol",
    ["Disable Fake Vip"] = "Отключить фейковый VIP",
    ["Enable Fake Vip"] = "Включить фейковый VIP",
    ["Enter Emoji symbol"] = "Введите символ Emoji",
    ["Enter the maximum winning streak to be modified:"] = "Введите максимальную серию побед для изменения:",
    ["Error: Decode failed, input must be string type."] = "Ошибка: не удалось декодировать, входные данные должны быть строкой.",
    ["Error: Decode failed, invalid base64 character."] = "Ошибка: не удалось декодировать, недопустимый символ base64.",
    ["Error: Decode failed, invalid base64 length."] = "Ошибка: не удалось декодировать, недопустимая длина base64.",
    ["Error: Encode failed, input must be string type."] = "Ошибка: не удалось закодировать, входные данные должны быть строкой.",
    ["Error: hexToStr failed, contains invalid hex character."] = "Ошибка: не удалось преобразовать hex в строку, содержится недопустимый hex-символ.",
    ["Error: hexToStr failed, hex string length invalid."] = "Ошибка: не удалось преобразовать hex в строку, недопустимая длина hex-строки.",
    ["Error: hexToStr failed, input must be string type."] = "Ошибка: не удалось преобразовать hex в строку, входные данные должны быть строкой.",
    ["Error: strToHex failed, input must be string type."] = "Ошибка: не удалось преобразовать строку в hex, входные данные должны быть строкой.",
    ["Exit"] = "Выход",
    ["Failed to acquire memory address"] = "Не удалось получить адрес памяти",
    ["Fake Vip Unlock Succes!"] = "Фейковый VIP успешно разблокирован!",
    ["GUI Alert"] = "GUI уведомление",
    ["GUI Choice"] = "GUI выбор",
    ["GUI MultiChoice"] = "GUI множественный выбор",
    ["GUI Print"] = "GUI вывод",
    ["GUI Prompt"] = "GUI запрос ввода",
    ["GUI Toast"] = "GUI всплывающая подсказка",
    ["Gama Data Area 3"] = "Область данных игры 3",
    ["Game Data Area 1"] = "Область данных игры 1",
    ["Game Data Area 1\nPlease select a function"] = "Область данных игры 1\nВыберите функцию",
    ["Game Data Area 2"] = "Область данных игры 2",
    ["Get Fake Vip"] = "Получить фейковый VIP",
    ["Get all info"] = "Получить всю информацию",
    ["Github project link: "] = "Ссылка на проект Github: ",
    ["Github project repository"] = "Репозиторий проекта Github",
    ["Have you already banned it?\n\nIf you have been banned,Please read this clause :\n\n1.You were not successfully unbanned on the server\n2.Without being banned, using this feature may result in your account being banned from the leaderboard, and it may also cause the adventure mode to not be star rated\n3.After using this feature, your account may not be able to connect to the internet"] = "Вас уже заблокировали?\n\nЕсли вы заблокированы, прочитайте условие:\n\n1. На сервере не получится снять блокировку\n2. Если вы не заблокированы, использование этой функции может привести к блокировке аккаунта в таблице лидеров, а также режим приключений может не получать звёзды\n3. После использования этой функции аккаунт может не подключаться к интернету",
    ["I have read this clause.And prepare to Activate it"] = "Я прочитал условие и готов активировать",
    ["I haven't been banned yet.don't use this feature and exit"] = "Я ещё не заблокирован, не использую эту функцию и выхожу",
    ["Modified Success"] = "Изменение выполнено успешно",
    ["Modify decorative_stymbol"] = "Изменить decorative_stymbol",
    ["Modify winning streak"] = "Изменить серию побед",
    ["No Results"] = "Нет результатов",
    ["No search results!"] = "Ничего не найдено!",
    ["Own Vehicle Tick \nPlease select a function"] = "Такт собственного транспорта\nВыберите функцию",
    ["Own vehicle tick"] = "Такт собственного транспорта",
    ["Please enter vehicle tick"] = "Введите такт транспорта",
    ["Please select a language"] = "Выберите язык",
    ["Please select the switch option(_getFakeVipMenu)"] = "Выберите опцию переключения(_getFakeVipMenu)",
    ["Pointer not found!"] = "Указатель не найден!",
    ["Remove the ban"] = "Снять блокировку",
    ["Removed ban Success"] = "Блокировка снята успешно",
    ["Set vehicle tick to "] = "Установить такт транспорта: ",
    ["There is no record of the highest winning streak yet, so it cannot be modified"] = "Запись максимальной серии побед ещё отсутствует, изменение невозможно",
    ["[Rebirth:Macro]Welcome to Rebirth:Macro🥳"] = "[Rebirth:Macro] Добро пожаловать в Rebirth:Macro🥳",
}

]=]

__vfs['src/configs/lang/zh_cn.lua'] = [=[
return {
    ["Back"] = "返回",
    ["Back Debug Menu"] = "返回调试菜单",
    ["Copied!"] = "已复制！",
    ["Copy"] = "复制",
    ["Cup Modification Area"] = "奖杯修改区域",
    ["Custom vehicle tick"] = "自定义车辆刻度",
    ["Debug Area"] = "调试区域",
    ["Debugging Hook decorative_stymbol menu"] = "调试 Hook 装饰符号菜单",
    ["Disable Fake Vip"] = "关闭假VIP",
    ["Enable Fake Vip"] = "开启假VIP",
    ["Enter Emoji symbol"] = "输入Emoji符号",
    ["Enter the maximum winning streak to be modified:"] = "输入要修改的最高连胜：",
    ["Error: Decode failed, input must be string type."] = "错误：解码失败，输入必须为字符串。",
    ["Error: Decode failed, invalid base64 character."] = "错误：解码失败，包含无效Base64字符。",
    ["Error: Decode failed, invalid base64 length."] = "错误：解码失败，Base64长度无效。",
    ["Error: Encode failed, input must be string type."] = "错误：编码失败，输入必须为字符串。",
    ["Error: hexToStr failed, contains invalid hex character."] = "错误：十六进制转字符串失败，包含无效十六进制字符。",
    ["Error: hexToStr failed, hex string length invalid."] = "错误：十六进制转字符串失败，十六进制串长度无效。",
    ["Error: hexToStr failed, input must be string type."] = "错误：十六进制转字符串失败，输入必须为字符串。",
    ["Error: strToHex failed, input must be string type."] = "错误：字符串转十六进制失败，输入必须为字符串。",
    ["Exit"] = "退出",
    ["Failed to acquire memory address"] = "获取内存地址失败",
    ["Fake Vip Unlock Succes!"] = "假VIP解锁成功！",
    ["GUI Alert"] = "弹窗提示",
    ["GUI Choice"] = "单选菜单",
    ["GUI MultiChoice"] = "多选菜单",
    ["GUI Print"] = "打印输出",
    ["GUI Prompt"] = "输入弹窗",
    ["GUI Toast"] = "浮动提示",
    ["Gama Data Area 3"] = "游戏数据区域3",
    ["Game Data Area 1"] = "游戏数据区域1",
    ["Game Data Area 1\nPlease select a function"] = "游戏数据区域1\n请选择功能",
    ["Game Data Area 2"] = "游戏数据区域2",
    ["Get Fake Vip"] = "获取假VIP",
    ["Get all info"] = "获取全部信息",
    ["Github project link: "] = "Github项目链接：",
    ["Github project repository"] = "Github项目仓库",
    ["Have you already banned it?\n\nIf you have been banned,Please read this clause :\n\n1.You were not successfully unbanned on the server\n2.Without being banned, using this feature may result in your account being banned from the leaderboard, and it may also cause the adventure mode to not be star rated\n3.After using this feature, your account may not be able to connect to the internet"] = "你是否已经被封禁？\n\n如已被封禁，请阅读以下条款：\n\n1.服务器端不会为你解除封禁\n2.未被封禁时使用该功能，可能会被排行榜封禁账号，也可能导致冒险模式无法获取星星\n3.使用该功能后账号可能无法联网",
    ["I have read this clause.And prepare to Activate it"] = "我已阅读条款，准备启用",
    ["I haven't been banned yet.don't use this feature and exit"] = "我还没有被封禁，不使用该功能并退出",
    ["Modified Success"] = "修改成功",
    ["Modify decorative_stymbol"] = "修改装饰符号",
    ["Modify winning streak"] = "修改连胜",
    ["No Results"] = "无结果",
    ["No search results!"] = "没有搜索结果！",
    ["Own Vehicle Tick \nPlease select a function"] = "自有车辆刻度\n请选择功能",
    ["Own vehicle tick"] = "自有车辆刻度",
    ["Please enter vehicle tick"] = "请输入车辆刻度",
    ["Please select a language"] = "请选择语言",
    ["Please select the switch option(_getFakeVipMenu)"] = "请选择开关选项(_getFakeVipMenu)",
    ["Pointer not found!"] = "未找到指针！",
    ["Remove the ban"] = "解除封禁",
    ["Removed ban Success"] = "封禁解除成功",
    ["Set vehicle tick to "] = "将车辆刻度设置为 ",
    ["There is no record of the highest winning streak yet, so it cannot be modified"] = "暂无最高连胜记录，无法修改",
    ["[Rebirth:Macro]Welcome to Rebirth:Macro🥳"] = "[Rebirth:Macro]欢迎使用 Rebirth:Macro🥳",
}

]=]

__vfs['src/configs/lang/zh_hk.lua'] = [=[
return {
    ["Back"] = "返回",
    ["Back Debug Menu"] = "返回除錯選單",
    ["Copied!"] = "已複製！",
    ["Copy"] = "複製",
    ["Cup Modification Area"] = "獎盃修改區",
    ["Custom vehicle tick"] = "自訂車輛時標",
    ["Debug Area"] = "除錯區",
    ["Debugging Hook decorative_stymbol menu"] = "偵錯 Hook 裝飾符號選單",
    ["Disable Fake Vip"] = "關閉假 VIP",
    ["Enable Fake Vip"] = "開啟假 VIP",
    ["Enter Emoji symbol"] = "輸入 Emoji 符號",
    ["Enter the maximum winning streak to be modified:"] = "輸入要修改的最高連勝：",
    ["Error: Decode failed, input must be string type."] = "錯誤：解碼失敗，輸入必須是字串。",
    ["Error: Decode failed, invalid base64 character."] = "錯誤：解碼失敗，包含無效 Base64 字元。",
    ["Error: Decode failed, invalid base64 length."] = "錯誤：解碼失敗，Base64 長度無效。",
    ["Error: Encode failed, input must be string type."] = "錯誤：編碼失敗，輸入必須是字串。",
    ["Error: hexToStr failed, contains invalid hex character."] = "錯誤：十六進制轉字串失敗，包含無效十六進制字元。",
    ["Error: hexToStr failed, hex string length invalid."] = "錯誤：十六進制轉字串失敗，十六進制字串長度無效。",
    ["Error: hexToStr failed, input must be string type."] = "錯誤：十六進制轉字串失敗，輸入必須是字串。",
    ["Error: strToHex failed, input must be string type."] = "錯誤：字串轉十六進制失敗，輸入必須是字串。",
    ["Exit"] = "離開",
    ["Failed to acquire memory address"] = "取得記憶體位址失敗",
    ["Fake Vip Unlock Succes!"] = "假 VIP 解鎖成功！",
    ["GUI Alert"] = "彈窗提示",
    ["GUI Choice"] = "單選選單",
    ["GUI MultiChoice"] = "多選選單",
    ["GUI Print"] = "列印輸出",
    ["GUI Prompt"] = "輸入彈窗",
    ["GUI Toast"] = "浮動提示",
    ["Gama Data Area 3"] = "遊戲資料區 3",
    ["Game Data Area 1"] = "遊戲資料區 1",
    ["Game Data Area 1\nPlease select a function"] = "遊戲資料區 1\n請選擇功能",
    ["Game Data Area 2"] = "遊戲資料區 2",
    ["Get Fake Vip"] = "取得假 VIP",
    ["Get all info"] = "取得全部資訊",
    ["Github project link: "] = "Github 專案連結：",
    ["Github project repository"] = "Github 專案倉庫",
    ["Have you already banned it?\n\nIf you have been banned,Please read this clause :\n\n1.You were not successfully unbanned on the server\n2.Without being banned, using this feature may result in your account being banned from the leaderboard, and it may also cause the adventure mode to not be star rated\n3.After using this feature, your account may not be able to connect to the internet"] = "你是否已經被封鎖？\n\n如已被封鎖，請閱讀以下條款：\n\n1.伺服器不會為你解除封鎖\n2.未被封鎖時使用此功能，帳號有可能在排行榜被封鎖，亦可能令冒險模式無法取得星星\n3.使用此功能後帳號可能無法連線",
    ["I have read this clause.And prepare to Activate it"] = "我已閱讀條款，準備啟用",
    ["I haven't been banned yet.don't use this feature and exit"] = "我尚未被封鎖，不使用此功能並離開",
    ["Modified Success"] = "修改成功",
    ["Modify decorative_stymbol"] = "修改裝飾符號",
    ["Modify winning streak"] = "修改連勝",
    ["No Results"] = "沒有結果",
    ["No search results!"] = "沒有搜尋結果！",
    ["Own Vehicle Tick \nPlease select a function"] = "自屬車輛時標\n請選擇功能",
    ["Own vehicle tick"] = "自屬車輛時標",
    ["Please enter vehicle tick"] = "請輸入車輛時標",
    ["Please select a language"] = "請選擇語言",
    ["Please select the switch option(_getFakeVipMenu)"] = "請選擇開關選項(_getFakeVipMenu)",
    ["Pointer not found!"] = "找不到指標！",
    ["Remove the ban"] = "解除封鎖",
    ["Removed ban Success"] = "封鎖解除成功",
    ["Set vehicle tick to "] = "將車輛時標設定為 ",
    ["There is no record of the highest winning streak yet, so it cannot be modified"] = "暫未有最高連勝紀錄，無法修改",
    ["[Rebirth:Macro]Welcome to Rebirth:Macro🥳"] = "[Rebirth:Macro]歡迎使用 Rebirth:Macro🥳",
}

]=]

__vfs['src/configs/lang/zh_tw.lua'] = [=[
return {
    ["Back"] = "返回",
    ["Back Debug Menu"] = "返回除錯選單",
    ["Copied!"] = "已複製！",
    ["Copy"] = "複製",
    ["Cup Modification Area"] = "獎盃修改區",
    ["Custom vehicle tick"] = "自訂車輛刻度",
    ["Debug Area"] = "除錯區",
    ["Debugging Hook decorative_stymbol menu"] = "偵錯 Hook 裝飾符號選單",
    ["Disable Fake Vip"] = "關閉假 VIP",
    ["Enable Fake Vip"] = "開啟假 VIP",
    ["Enter Emoji symbol"] = "輸入 Emoji 符號",
    ["Enter the maximum winning streak to be modified:"] = "輸入要修改的最高連勝：",
    ["Error: Decode failed, input must be string type."] = "錯誤：解碼失敗，輸入必須為字串。",
    ["Error: Decode failed, invalid base64 character."] = "錯誤：解碼失敗，包含無效 Base64 字元。",
    ["Error: Decode failed, invalid base64 length."] = "錯誤：解碼失敗，Base64 長度無效。",
    ["Error: Encode failed, input must be string type."] = "錯誤：編碼失敗，輸入必須為字串。",
    ["Error: hexToStr failed, contains invalid hex character."] = "錯誤：十六進位轉字串失敗，包含無效十六進位字元。",
    ["Error: hexToStr failed, hex string length invalid."] = "錯誤：十六進位轉字串失敗，十六進位字串長度無效。",
    ["Error: hexToStr failed, input must be string type."] = "錯誤：十六進位轉字串失敗，輸入必須為字串。",
    ["Error: strToHex failed, input must be string type."] = "錯誤：字串轉十六進位失敗，輸入必須為字串。",
    ["Exit"] = "離開",
    ["Failed to acquire memory address"] = "取得記憶體位址失敗",
    ["Fake Vip Unlock Succes!"] = "假 VIP 解鎖成功！",
    ["GUI Alert"] = "彈窗提示",
    ["GUI Choice"] = "單選選單",
    ["GUI MultiChoice"] = "多選選單",
    ["GUI Print"] = "列印輸出",
    ["GUI Prompt"] = "輸入彈窗",
    ["GUI Toast"] = "浮動提示",
    ["Gama Data Area 3"] = "遊戲資料區 3",
    ["Game Data Area 1"] = "遊戲資料區 1",
    ["Game Data Area 1\nPlease select a function"] = "遊戲資料區 1\n請選擇功能",
    ["Game Data Area 2"] = "遊戲資料區 2",
    ["Get Fake Vip"] = "取得假 VIP",
    ["Get all info"] = "取得全部資訊",
    ["Github project link: "] = "Github 專案連結：",
    ["Github project repository"] = "Github 專案倉庫",
    ["Have you already banned it?\n\nIf you have been banned,Please read this clause :\n\n1.You were not successfully unbanned on the server\n2.Without being banned, using this feature may result in your account being banned from the leaderboard, and it may also cause the adventure mode to not be star rated\n3.After using this feature, your account may not be able to connect to the internet"] = "你是否已經被封鎖？\n\n若已被封鎖，請閱讀以下條款：\n\n1.伺服器端不會為你解除封鎖\n2.未被封鎖時使用此功能，可能會被排行榜封鎖帳號，也可能導致冒險模式無法取得星星\n3.使用此功能後帳號可能無法連線",
    ["I have read this clause.And prepare to Activate it"] = "我已閱讀條款，準備啟用",
    ["I haven't been banned yet.don't use this feature and exit"] = "我尚未被封鎖，不使用此功能並離開",
    ["Modified Success"] = "修改成功",
    ["Modify decorative_stymbol"] = "修改裝飾符號",
    ["Modify winning streak"] = "修改連勝",
    ["No Results"] = "無結果",
    ["No search results!"] = "沒有搜尋結果！",
    ["Own Vehicle Tick \nPlease select a function"] = "自有車輛刻度\n請選擇功能",
    ["Own vehicle tick"] = "自有車輛刻度",
    ["Please enter vehicle tick"] = "請輸入車輛刻度",
    ["Please select a language"] = "請選擇語言",
    ["Please select the switch option(_getFakeVipMenu)"] = "請選擇開關選項(_getFakeVipMenu)",
    ["Pointer not found!"] = "找不到指標！",
    ["Remove the ban"] = "解除封鎖",
    ["Removed ban Success"] = "封鎖解除成功",
    ["Set vehicle tick to "] = "將車輛刻度設定為 ",
    ["There is no record of the highest winning streak yet, so it cannot be modified"] = "尚無最高連勝紀錄，無法修改",
    ["[Rebirth:Macro]Welcome to Rebirth:Macro🥳"] = "[Rebirth:Macro]歡迎使用 Rebirth:Macro🥳",
}

]=]

__vfs['src/configs/link/main_link.lua'] = [=[
link = {
    main_link = {
        hcr2_download_link = "https://play.google.com/store/apps/details?id=com.fingersoft.hcr2",
        Mygithub_project_link = "https://github.com/qztion/Rebirth-Macro-HCR2"
    }
}
]=]

__vfs['src/function/_Exit.lua'] = [=[
function _Exit()
    print(L([[
Re:Macro
🤯author:]]) .. info.project.author..
L([[   
🐧Q:3691644708
]]),"8047e5a754b1dafc184ad2c48a8c1f64fa7521984e20bed9fc78fb0bb4fe437b")
    os.exit()
end
]=]

__vfs['src/function/_debugAreaTool.lua'] = [=[
function _debugAreaTool()
    local sub_menu = {
        {name = L("Debugging Hook decorative_stymbol menu"), functions = "_debuggingHook_decorative_stymbol_menu"},
        {name = L("Modify decorative_stymbol"), functions = "_modify_decorative_stymbol"},
        {name = L("Github project repository"), functions = "_Github_project_repository"},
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

__vfs['src/function/_gameDataArea1.lua'] = [=[
function _gameDataArea1()
    local sub_menu = {
        {name = L("Own vehicle tick"), functions = "_ownVehicleTick"},
        {name = L("Modify winning streak"), functions = "_modifyWinningStreak"},
        {name = L("Get Fake Vip"), functions = "_getFakeVipMenu"},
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

__vfs['src/function/gameDataArea3.lua'] = [=[

]=]

__vfs['src/function/ownVehicleTickValues.lua'] = [=[
ownVehicleTickValues = {
    -1.3333332539, -1.2, -1.1, -1.0, -0.9, -0.8, -0.7, -0.6, -0.5, -0.4, -0.3, -0.2, -0.1
}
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
loadModule("src/function/_gameDataArea1/_removeBan/clause.lua")
function _removeBan()
    local main_clause = gg.alert(_removeTheBanClause)
    if main_clause == 1 then
        _removeBan_core()
    else
    return _gameDataArea1()
    end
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

__vfs['src/function/_gameDataArea1/_removeBan/clause.lua'] = [=[
_removeTheBanClause = ("Have you already banned it?\n\nIf you have been banned,Please read this clause :\n\n1.You were not successfully unbanned on the server\n2.Without being banned, using this feature may result in your account being banned from the leaderboard, and it may also cause the adventure mode to not be star rated\n3.After using this feature, your account may not be able to connect to the internet"), L("I have read this clause.And prepare to Activate it"), L("I haven't been banned yet.don't use this feature and exit")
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


local entry = __vfs["start.lua"]
local main_chunk = load(entry, "vfs:start.lua")
if main_chunk then
    main_chunk()
end
