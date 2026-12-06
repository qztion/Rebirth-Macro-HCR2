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