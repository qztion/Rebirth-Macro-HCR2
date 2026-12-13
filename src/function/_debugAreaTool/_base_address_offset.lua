loadModule("src/function/_debugAreaTool/_debugAreaToolHelper.lua")
loadModule("src/function/_debugAreaTool/_base_address_offset_helper.lua")

function _base_address_offset()
    local addressKey = L("Address")
    local baseKey = L("Base address")
    local promptResult = gg.prompt({addressKey, baseKey}, {"", ""}, {"text", "text"})
    if not promptResult then
        return _debugAreaTool()
    end
    local addressValue = parseAddressValue(promptResult[1])
    local baseValue = parseAddressValue(promptResult[2])
    if not addressValue or not baseValue then
        gg.alert(L("Invalid input"), L("Back Debug Menu"))
        return _debugAreaTool()
    end
    if baseValue > addressValue then
        gg.alert(L("The base address must not be greater than the address"), L("Back Debug Menu"))
        return _debugAreaTool()
    end
    local offsetValue = addressValue - baseValue
    local hexText = "0x" .. string.format("%X", offsetValue)
    local decimalText = string.format("%d", offsetValue)
    local dialogText = L("Offset Result") .. "\n\n" .. L("Hexadecimal") .. ": " .. hexText .. "\n" .. L("Decimal") .. ": " .. decimalText
    local selectedButton = gg.alert(dialogText, L("Copy Hexadecimal"), L("Copy Decimal"), L("Back Debug Menu"))
    if selectedButton == 1 then
        gg.copyText(hexText)
        gg.toast(L("Copied!"))
    elseif selectedButton == 2 then
        gg.copyText(decimalText)
        gg.toast(L("Copied!"))
    else
        return _debugAreaTool()
    end
end
