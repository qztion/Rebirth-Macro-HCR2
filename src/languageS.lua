local FullLocaleText = gg.getLocale()
local rawLocale = FullLocaleText or ""
local sysLang = string.lower(rawLocale)

ActiveLanguageCode = sysLang
--ActiveLanguageCode = "en_us"
local LANG_CONFIG_PATH = "/sdcard/re_macro/configs/language.cfg"

LanguageResourceSet = {}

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

function setLanguage(langCode)
    local code = string.lower(langCode)
    local ok = loadSingleLanguageModule(code)
    if ok then
        ActiveLanguageCode = code
        saveLangConfig(code)
    end
end

local function initLanguage()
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

function L(TranslationKey)
    local TargetLanguageCode = ActiveLanguageCode
    local MatchedTranslationTable = LanguageResourceSet[TargetLanguageCode]
    if type(MatchedTranslationTable)=="table" and MatchedTranslationTable[TranslationKey]~=nil then
        return MatchedTranslationTable[TranslationKey]
    end
    return TranslationKey
end

initLanguage()
