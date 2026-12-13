loadModule("src/function/_debugAreaTool/_debugAreaToolHelper.lua")

function _str_to_hex()
    local rawText, promptAccepted = _requestTextInput(L("Enter the text to convert to hex"))
    if not promptAccepted then
        return _debugAreaTool()
    end
    if not rawText then
        gg.alert(L("Invalid input"), L("Back Debug Menu"))
        return _debugAreaTool()
    end
    local hexText = qingzhuo.strToHex(rawText)
    if not hexText then
        gg.alert(L("Invalid input"), L("Back Debug Menu"))
        return _debugAreaTool()
    end
    _showCopyableResult(L("Result"), hexText)
end
