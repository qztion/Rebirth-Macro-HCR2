loadModule("src/function/_debugAreaTool/_debugAreaToolHelper.lua")

function _hex_to_str()
    local rawText, promptAccepted = _requestTextInput(L("Enter the hex string to convert"))
    if not promptAccepted then
        return _debugAreaTool()
    end
    if not rawText then
        gg.alert(L("Invalid input"), L("Back Debug Menu"))
        return _debugAreaTool()
    end
    local convertedText = qingzhuo.hexToStr(rawText)
    if not convertedText then
        gg.alert(L("Invalid input"), L("Back Debug Menu"))
        return _debugAreaTool()
    end
    _showCopyableResult(L("Result"), convertedText)
end
