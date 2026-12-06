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
