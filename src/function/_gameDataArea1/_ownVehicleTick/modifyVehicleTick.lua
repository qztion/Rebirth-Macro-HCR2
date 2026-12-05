getBaseModulePath = "src/function/_ownVehicleTick/getVehicleTickBase.lua"
getVehicleTickBase = loadModule(getBaseModulePath) or getVehicleTickBase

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