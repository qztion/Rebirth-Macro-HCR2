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
