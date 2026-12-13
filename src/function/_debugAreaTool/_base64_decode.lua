loadModule("src/function/_debugAreaTool/_debugAreaToolHelper.lua")

function _base64_decode()
    local rawText, promptAccepted = _requestTextInput(L("Enter the Base64 text to decode"))
    if not promptAccepted then
        return _debugAreaTool()
    end
    if not rawText then
        gg.alert(L("Invalid input"), L("Back Debug Menu"))
        return _debugAreaTool()
    end
    local decodedText = qingzhuo.base64Decode(rawText)
    if not decodedText then
        gg.alert(L("Invalid input"), L("Back Debug Menu"))
        return _debugAreaTool()
    end
    _showCopyableResult(L("Result"), decodedText)
end
