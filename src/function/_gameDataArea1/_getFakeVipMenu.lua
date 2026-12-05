function _getFakeVipMenu()
    local sub_menu = {
        {name = L("Enabled Fake Vip"), functions = "_getFakeVip_enabled"},
        {name = L("Disabled Fake Vip"), functions = "_getFakeVip_disabled"},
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
            local path = "src/function/_getFakeVipMenu/"..target.functions..".lua"
            local ok = pcall(loadModule,path)
            if ok and type(_G[target.functions]) == "function" then
                _G[target.functions]()
            end
        end
    end
end
