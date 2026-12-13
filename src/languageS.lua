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
