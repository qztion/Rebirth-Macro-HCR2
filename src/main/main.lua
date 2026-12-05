function main()
    local main_menu = {
        {name = L("Debug Area"), functions = "_debugAreaTool"},
        {name = L("Modify winning streak"), functions = "_modifyWinningStreak"},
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
    local sel = gg.choice(itemList,0,L("[Re:macro]Modify winning streak⏫"))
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


