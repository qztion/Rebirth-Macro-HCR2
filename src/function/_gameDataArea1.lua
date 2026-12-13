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
