loadModule("src/function/_debugAreaTool/_debugAreaToolHelper.lua")

function _base64_encode()
    local rawText, promptAccepted = _requestTextInput("Enter the text to encode")
    if not promptAccepted then
        return _debugAreaTool()
    end
    if not rawText then
        gg.alert(L("Invalid input"), L("Back Debug Menu"))
        return _debugAreaTool()
    end
    local encodedText = qingzhuo.base64Encode(rawText)
    if not encodedText then
        gg.alert(L("Invalid input"), L("Back Debug Menu"))
        return _debugAreaTool()
    end
    _showCopyableResult(L("Result"), encodedText)
end
