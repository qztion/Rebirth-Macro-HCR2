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
